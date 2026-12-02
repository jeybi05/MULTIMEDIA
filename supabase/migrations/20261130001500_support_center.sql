begin;

create table ecosort_private.support_reports (
  id uuid primary key default gen_random_uuid(),
  player_id uuid references auth.users(id) on delete set null,
  request_id uuid not null,
  kind text not null check (kind in ('feedback', 'bug')),
  title text not null check (char_length(title) between 5 and 100),
  details text not null check (char_length(details) between 15 and 2000),
  game text check (game in ('catcher', 'maze', 'quiz')),
  app_version text check (char_length(app_version) <= 40),
  status text not null default 'new' check (status in ('new', 'reviewing', 'resolved', 'closed')),
  revision integer not null default 1,
  submitted_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (player_id, request_id)
);
create index support_report_queue on ecosort_private.support_reports (kind, submitted_at desc, id desc);
create index support_report_player_time on ecosort_private.support_reports (player_id, submitted_at desc);

create table ecosort_private.support_reviews (
  report_id uuid not null references ecosort_private.support_reports(id),
  revision integer not null,
  actor uuid references auth.users(id) on delete set null,
  from_status text not null,
  to_status text not null,
  note text not null check (char_length(note) between 5 and 500),
  recorded_at timestamptz not null default now(),
  primary key (report_id, revision)
);

alter table ecosort_private.support_reports enable row level security;
alter table ecosort_private.support_reviews enable row level security;
revoke all on ecosort_private.support_reports, ecosort_private.support_reviews from public, anon, authenticated;

create function public.ecosort_support_submit(expected_player uuid, request_key uuid, report_kind text,
  subject text, description text, game_mode text default null, version_label text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  previous ecosort_private.support_reports;
  saved uuid;
begin
  if actor is null or actor is distinct from expected_player
    or not ecosort_private.active_player_session(actor)
    or not exists(select 1 from ecosort_private.analytics_players where id=actor) then
    raise exception 'Active player session required' using errcode='42501';
  end if;

  subject := btrim(subject);
  description := btrim(description);
  version_label := nullif(btrim(version_label), '');
  if request_key is null or report_kind is null or report_kind not in ('feedback','bug')
    or subject is null or char_length(subject) not between 5 and 100
    or description is null or char_length(description) not between 15 and 2000
    or (game_mode is not null and game_mode not in ('catcher','maze','quiz'))
    or char_length(version_label) > 40 then
    raise exception 'Invalid support report' using errcode='22023';
  end if;

  perform pg_advisory_xact_lock(hashtextextended('ecosort-support:' || actor, 0));
  select * into previous from ecosort_private.support_reports where player_id=actor and request_id=request_key;
  if found then
    if (previous.player_id,previous.kind,previous.title,previous.details,previous.game,previous.app_version)
        is distinct from (actor,report_kind,subject,description,game_mode,version_label) then
      raise exception 'Report reference already used' using errcode='23505';
    end if;
    return previous.id;
  end if;
  if (select count(*) from ecosort_private.support_reports
      where player_id=actor and submitted_at >= now()-interval '1 hour') >= 5 then
    raise exception 'Support submission limit reached' using errcode='54000';
  end if;

  insert into ecosort_private.support_reports
    (request_id,player_id,kind,title,details,game,app_version)
    values(request_key,actor,report_kind,subject,description,game_mode,version_label) returning id into saved;
  return saved;
end;
$$;

create function public.ecosort_support_admin_queue(queue_kind text, filter_status text default null,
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
      case when s.player_id is null then 'Deleted account'
        else coalesce(nullif(u.raw_user_meta_data->>'username',''),'Player') end as reporter
    from ecosort_private.support_reports s left join auth.users u on u.id=s.player_id
    where s.kind=queue_kind and (filter_status is null or s.status=filter_status)
      and (needle is null or strpos(lower(s.title),needle)>0
        or strpos(lower(u.raw_user_meta_data->>'username'),needle)>0 or s.id::text=needle)
    order by s.submitted_at desc,s.id desc limit 26 offset page_offset
  ), visible as (
    select * from matching order by submitted_at desc,id desc limit 25
  )
  select jsonb_build_object('rows',coalesce((select jsonb_agg(to_jsonb(visible) order by submitted_at desc,id desc) from visible),'[]'),
    'hasMore',(select count(*)>25 from matching)) into result;
  return result;
end;
$$;

create function public.ecosort_support_admin_detail(report_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare result jsonb;
begin
  perform ecosort_private.require_player_admin();
  select jsonb_build_object('report',(to_jsonb(s)-'request_id') || jsonb_build_object('reporter',
      case when s.player_id is null then 'Deleted account'
        else coalesce(nullif(u.raw_user_meta_data->>'username',''),'Player') end),
    'history',coalesce((
      select jsonb_agg(jsonb_build_object('revision',r.revision,'actor',r.actor,'from_status',r.from_status,
        'to_status',r.to_status,'note',r.note,'recorded_at',r.recorded_at) order by r.revision desc)
      from ecosort_private.support_reviews r where r.report_id=s.id
    ),'[]'))
    into result
    from ecosort_private.support_reports s left join auth.users u on u.id=s.player_id where s.id=report_id;
  if result is null then
    raise exception 'Support report is unavailable' using errcode='22023';
  end if;
  return result;
end;
$$;

create function public.ecosort_support_admin_review(report_id uuid, expected_revision integer,
  next_status text, review_note text)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  current_report ecosort_private.support_reports;
begin
  perform ecosort_private.require_player_admin();
  review_note := btrim(review_note);
  if review_note is null or char_length(review_note) not between 5 and 500
    or next_status is null or next_status not in ('new','reviewing','resolved','closed') then
    raise exception 'Provide a valid review status and note' using errcode='22023';
  end if;

  select * into current_report from ecosort_private.support_reports where id=report_id for update;
  if not found then
    raise exception 'Support report is unavailable' using errcode='22023';
  end if;
  if expected_revision is distinct from current_report.revision then
    raise exception 'Refresh this report before saving a review' using errcode='40001';
  end if;
  if not (next_status = case current_report.status when 'reviewing' then 'resolved' else 'reviewing' end
    or (next_status='closed' and current_report.status in ('new','reviewing','resolved'))) then
    raise exception 'Invalid support status transition' using errcode='22023';
  end if;

  update ecosort_private.support_reports
    set status=next_status,revision=current_report.revision+1,updated_at=now() where id=report_id;
  insert into ecosort_private.support_reviews (report_id,revision,actor,from_status,to_status,note)
    values(report_id,current_report.revision+1,auth.uid(),current_report.status,next_status,review_note);
  return current_report.revision+1;
end;
$$;

revoke all on function public.ecosort_support_submit(uuid,uuid,text,text,text,text,text),
  public.ecosort_support_admin_queue(text,text,text,integer),public.ecosort_support_admin_detail(uuid),
  public.ecosort_support_admin_review(uuid,integer,text,text) from public, anon, authenticated;
grant execute on function public.ecosort_support_submit(uuid,uuid,text,text,text,text,text),
  public.ecosort_support_admin_queue(text,text,text,integer),public.ecosort_support_admin_detail(uuid),
  public.ecosort_support_admin_review(uuid,integer,text,text) to authenticated;

commit;
