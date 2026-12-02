begin;

create table ecosort_private.support_messages (
  id bigint generated always as identity primary key,
  report_id uuid not null references ecosort_private.support_reports(id) on delete cascade,
  author uuid references auth.users(id) on delete set null,
  sender text not null check (sender in ('player', 'support')),
  request_key uuid not null,
  body text not null check (char_length(body) between 1 and 2000),
  created_at timestamptz not null default clock_timestamp(),
  unique (report_id, author, request_key)
);
create index support_messages_thread on ecosort_private.support_messages(report_id, id desc);
create index support_messages_author_time on ecosort_private.support_messages(author, created_at desc);
alter table ecosort_private.support_messages enable row level security;
revoke all on ecosort_private.support_messages from public, anon, authenticated;

create function ecosort_private.support_thread_access(report_id uuid)
returns text language plpgsql stable set search_path = '' as $$
declare
  actor uuid := auth.uid();
begin
  if actor is not null and ecosort_private.active_player_session(actor) then
    if exists(select 1 from ecosort_private.admins where user_id=actor) then
      perform ecosort_private.require_player_admin();
      if exists(select 1 from ecosort_private.support_reports r where r.id=report_id) then
        return 'support';
      end if;
    elsif exists(select 1 from ecosort_private.analytics_players where id=actor)
      and exists(select 1 from ecosort_private.support_reports r where r.id=report_id and r.player_id=actor) then
      return 'player';
    end if;
  end if;
  raise exception 'Support conversation unavailable' using errcode='42501';
end;
$$;
revoke all on function ecosort_private.support_thread_access(uuid) from public, anon, authenticated;

create function public.ecosort_support_my_reports(page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  result jsonb;
begin
  if actor is null or not ecosort_private.active_player_session(actor)
    or not exists(select 1 from ecosort_private.analytics_players where id=actor) then
    raise exception 'Active player session required' using errcode='42501';
  end if;
  if page_offset is null or page_offset < 0 then
    raise exception 'Invalid page' using errcode='22023';
  end if;
  with matching as materialized (
    select r.id,r.kind,r.title,r.status,r.submitted_at,
      greatest(r.updated_at,(
        select m.created_at from ecosort_private.support_messages m
        where m.report_id=r.id order by m.id desc limit 1
      )) as last_activity
    from ecosort_private.support_reports r where r.player_id=actor
    order by last_activity desc,r.id desc limit 26 offset page_offset
  ), visible as (
    select * from matching order by last_activity desc,id desc limit 25
  )
  select jsonb_build_object(
    'rows',coalesce((select jsonb_agg(to_jsonb(v) order by last_activity desc,id desc) from visible v),'[]'),
    'hasMore',(select count(*)>25 from matching)
  ) into result;
  return result;
end;
$$;

create function public.ecosort_support_thread(report_id uuid, before_message bigint default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare result jsonb;
begin
  perform ecosort_private.support_thread_access(report_id);
  with matching as materialized (
    select m.id,m.sender,m.body,m.created_at from ecosort_private.support_messages m
    where m.report_id=ecosort_support_thread.report_id and (before_message is null or m.id<before_message)
    order by m.id desc limit 51
  ), visible as (
    select * from matching order by id desc limit 50
  )
  select jsonb_build_object(
    'report',jsonb_build_object('id',r.id,'title',r.title,'details',r.details,'status',r.status,'submitted_at',r.submitted_at),
    'messages',coalesce((select jsonb_agg(to_jsonb(v) order by id) from visible v),'[]'),
    'olderThan',case when (select count(*) from matching)>50 then (select min(id) from visible) end
  ) into result
  from ecosort_private.support_reports r where r.id=report_id;
  return result;
end;
$$;

create function public.ecosort_support_reply(report_id uuid, request_key uuid, message text)
returns bigint language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  sender_role text := ecosort_private.support_thread_access(report_id);
  report_state text;
  previous ecosort_private.support_messages;
  saved bigint;
begin
  message := btrim(message);
  if request_key is null or message is null or char_length(message) not between 1 and 2000 then
    raise exception 'Enter 1 to 2000 characters' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('ecosort-support-reply:' || actor, 0));
  select r.status into report_state from ecosort_private.support_reports r where r.id=report_id for update;
  select m.* into previous from ecosort_private.support_messages m
    where m.report_id=ecosort_support_reply.report_id and m.author=actor
      and m.request_key=ecosort_support_reply.request_key;
  if found then
    if previous.body is distinct from message then
      raise exception 'Reply reference already used' using errcode='23505';
    end if;
    return previous.id;
  end if;
  if report_state='closed' then
    raise exception 'This conversation is closed' using errcode='55000';
  end if;
  if (select count(*) from ecosort_private.support_messages
      where author=actor and created_at>=now()-interval '1 minute')>=20 then
    raise exception 'Reply limit reached' using errcode='54000';
  end if;
  insert into ecosort_private.support_messages(report_id,author,sender,request_key,body)
    values(report_id,actor,sender_role,request_key,message) returning id into saved;
  return saved;
end;
$$;

revoke all on function public.ecosort_support_my_reports(integer),
  public.ecosort_support_thread(uuid,bigint), public.ecosort_support_reply(uuid,uuid,text)
  from public, anon, authenticated;
grant execute on function public.ecosort_support_my_reports(integer),
  public.ecosort_support_thread(uuid,bigint), public.ecosort_support_reply(uuid,uuid,text)
  to authenticated;

create or replace function public.ecosort_support_admin_queue(queue_kind text, filter_status text default null,
  search_term text default null, page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  needle text := lower(nullif(btrim(search_term),''));
  result jsonb;
begin
  perform ecosort_private.require_player_admin();
  if queue_kind is null or queue_kind not in ('feedback','bug')
    or filter_status not in ('new','reviewing','resolved','closed')
    or char_length(needle)>100 or page_offset is null or page_offset < 0 then
    raise exception 'Invalid support filters' using errcode='22023';
  end if;

  with matching as (
    select s.id,s.title,s.game,s.status,s.revision,s.submitted_at,
      latest.sender as last_sender, latest.created_at as last_reply_at,
      greatest(s.submitted_at,latest.created_at) as last_activity,
      case when s.player_id is null then 'Deleted account'
        else coalesce(nullif(u.raw_user_meta_data->>'username',''),'Player') end as reporter
    from ecosort_private.support_reports s left join auth.users u on u.id=s.player_id
    left join lateral (
      select m.sender,m.created_at from ecosort_private.support_messages m
      where m.report_id=s.id order by m.id desc limit 1
    ) latest on true
    where s.kind=queue_kind and (filter_status is null or s.status=filter_status)
      and (needle is null or strpos(lower(s.title),needle)>0
        or strpos(lower(u.raw_user_meta_data->>'username'),needle)>0 or s.id::text=needle)
    order by last_activity desc,s.id desc limit 26 offset page_offset
  ), visible as (
    select * from matching order by last_activity desc,id desc limit 25
  )
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(visible) order by last_activity desc,id desc) from visible),'[]'),
    'hasMore',(select count(*)>25 from matching)) into result;
  return result;
end;
$$;

commit;
