begin;

create function public.ecosort_player_access_event(event_name text, app_source text)
returns void language plpgsql security definer set search_path='' as $$
declare
  player uuid := auth.uid();
begin
  if not ecosort_private.active_player_session(player)
    or not exists(select 1 from ecosort_private.analytics_players where id=player) then
    raise exception 'Active player session required' using errcode='42501';
  end if;
  if event_name is null or app_source is null
    or event_name not in ('sign_in','sign_out') or app_source not in ('Android','Website') then
    raise exception 'Invalid player access event' using errcode='22023';
  end if;
  insert into ecosort_private.operations_audit(actor,action,entity,session_fingerprint)
  values(player,'access.'||event_name, app_source,
    'player:'||event_name||':'||(auth.jwt()->>'session_id'))
  on conflict(session_fingerprint) do nothing;
end;
$$;

create function ecosort_private.audit_player_change() returns trigger
language plpgsql security definer set search_path='' as $$
declare
  current_row jsonb := case when tg_op='DELETE' then '{}'::jsonb else to_jsonb(new) end;
  previous_row jsonb := case when tg_op='INSERT' then '{}'::jsonb else to_jsonb(old) end;
  old_value jsonb;
  new_value jsonb;
  field text;
  player uuid := coalesce(new.player_id,old.player_id);
begin
  -- Cascading deletion is account maintenance, not player activity.
  if auth.uid() is distinct from player then return null; end if;
  foreach field in array string_to_array(tg_argv[2],',') loop
    if previous_row ? field then old_value := coalesce(old_value,'{}') || jsonb_build_object(field,previous_row->field); end if;
    if current_row ? field then new_value := coalesce(new_value,'{}') || jsonb_build_object(field,current_row->field); end if;
  end loop;
  if old_value is distinct from new_value then
    insert into ecosort_private.operations_audit(actor,action,entity,before_state,after_state)
    values(player,tg_argv[0],coalesce(current_row->>tg_argv[1],previous_row->>tg_argv[1],player::text),old_value,new_value);
  end if;
  return null;
end;
$$;

create trigger audit_player_equipment after insert or update or delete on ecosort_private.eco_equipment
for each row execute function ecosort_private.audit_player_change('shop.equipment','category','item_id');
create trigger audit_player_honor after insert or update or delete on ecosort_private.honor_featured
for each row execute function ecosort_private.audit_player_change('rewards.featured_honor','honor_id','honor_id');
create trigger audit_player_identity after insert or update on ecosort_private.player_identity
for each row execute function ecosort_private.audit_player_change('player.profile_updated','player_id','revision,avatar_id');

create view ecosort_private.player_record_activity as
select 'game:'||s.cursor_id as event_id,s.player_id as actor,
  case when s.completed then 'game.level_cleared' else 'game.level_attempted' end as action,
  l.title as entity,null::text as reason,null::jsonb as before_state,
  jsonb_build_object('mode',l.mode,'level',s.level_id,'score',s.score,'accuracy',s.accuracy,
    'stars',s.stars,'xp',s.xp,'attempt',s.attempt_number,'played_at',s.ended_at) as after_state,
  s.received_at as recorded_at
from ecosort_private.analytics_sessions s join ecosort_private.campaign_levels l on l.level_id=s.level_id
union all select 'account:'||p.id,p.id,'player.account_created','EcoSort account',null,null,null,p.created_at
from ecosort_private.analytics_players p where p.created_at is not null
union all select 'quiz:'||q.id,q.player_id,'game.quiz_submitted',q.question_id,null,null,
  jsonb_build_object('correct',q.correct),q.submitted_at
from ecosort_private.quiz_attempts q where q.submitted_at is not null
union all select 'eco:'||l.id,l.player_id,
  case l.kind when 'purchase' then 'shop.purchase' when 'level' then 'game.player_level_up'
    when 'daily' then 'rewards.daily_claimed' when 'bonus' then 'rewards.bonus_claimed'
    when 'achievement' then 'rewards.achievement_claimed' else 'wallet.coins_earned' end,
  case when l.kind='purchase' then l.source else l.description end,null,null,
  jsonb_build_object('amount',l.amount,'balance',l.after_balance,'source',l.source),l.recorded_at
from ecosort_private.eco_ledger l where l.kind<>'adjustment'
union all select 'honor:'||h.player_id||':'||h.honor_id,h.player_id,'rewards.achievement_unlocked',h.honor_id,null,null,null,h.unlocked_at
from ecosort_private.honor_unlocks h
union all select 'support-report:'||r.id,r.player_id,'support.report_submitted',r.id::text,null,null,
  jsonb_build_object('kind',r.kind,'game',r.game),r.submitted_at from ecosort_private.support_reports r
union all select 'support-reply:'||m.id,m.author,'support.'||m.sender||'_replied',m.report_id::text,null,null,null,m.created_at
from ecosort_private.support_messages m
union all select 'support-review:'||r.report_id||':'||r.revision,r.actor,'support.status_changed',r.report_id::text,null,
  jsonb_build_object('status',r.from_status),jsonb_build_object('status',r.to_status),r.recorded_at
from ecosort_private.support_reviews r;

create view ecosort_private.full_audit_activity as
select * from ecosort_private.security_activity
union all select * from ecosort_private.player_record_activity;

create or replace function public.ecosort_security_audit(action_group text default null, search_term text default null,
  page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
  perform ecosort_private.require_player_admin();
  if page_offset is null or page_offset not between 0 and 100000
    or length(coalesce(search_term,''))>100
    or (action_group is not null and action_group not in (
      'access','game','rewards','support','admin','maintenance','settings','content','configuration','player','ranking','wallet','shop')) then
    raise exception 'Invalid audit filters' using errcode='22023';
  end if;
  with results as materialized (
    select a.*, nullif(btrim(u.raw_user_meta_data->>'username'),'') as actor_name, 'success'::text as outcome
    from ecosort_private.full_audit_activity a left join auth.users u on u.id=a.actor
    where (action_group is null or split_part(a.action,'.',1)=action_group)
      and (nullif(btrim(search_term),'') is null or
        strpos(lower(concat_ws(' ',a.action,a.entity,a.actor::text,a.reason,u.raw_user_meta_data->>'username')),lower(btrim(search_term)))>0)
    order by recorded_at desc,event_id desc offset page_offset limit 26
  )
  select jsonb_build_object('events',coalesce((select jsonb_agg(to_jsonb(v) order by recorded_at desc,event_id desc)
    from (select * from results order by recorded_at desc,event_id desc limit 25) v),'[]'::jsonb),
    'hasMore',(select count(*)>25 from results)) into result;
  return result;
end;
$$;

create table ecosort_private.player_notifications (
  id bigint generated always as identity primary key,
  actor uuid not null,
  player_id uuid references auth.users(id) on delete cascade,
  request_key uuid not null,
  title text not null check (char_length(title) between 4 and 100),
  body text not null check (char_length(body) between 4 and 600),
  created_at timestamptz not null default clock_timestamp(),
  constraint player_notification_request unique(actor,request_key)
);
create index player_notifications_recent on ecosort_private.player_notifications(player_id,created_at desc);
create table ecosort_private.notification_reads (
  account_id uuid not null references auth.users(id) on delete cascade,
  inbox text not null check (inbox in ('admin','player')),
  notification_id text not null,
  read_at timestamptz not null default now(),
  primary key(account_id,inbox,notification_id)
);
alter table ecosort_private.player_notifications enable row level security;
alter table ecosort_private.notification_reads enable row level security;
revoke all on ecosort_private.player_record_activity,ecosort_private.full_audit_activity,
  ecosort_private.player_notifications,ecosort_private.notification_reads from public,anon,authenticated;

create function public.ecosort_notify_players(target_player uuid, request_key uuid, title text, body text)
returns bigint language plpgsql security definer set search_path='' as $$
declare saved bigint;
begin
  perform ecosort_private.require_player_admin();
  title := btrim(title);
  body := btrim(body);
  if request_key is null or title is null or body is null
    or char_length(title) not between 4 and 100 or char_length(body) not between 4 and 600
    or (target_player is not null and not exists(
      select 1 from ecosort_private.analytics_players where id=target_player
    )) then raise exception 'Invalid notification or player account' using errcode='22023';
  end if;
  insert into ecosort_private.player_notifications as n(actor,player_id,request_key,title,body)
  values(auth.uid(),target_player,request_key,title,body)
  on conflict on constraint player_notification_request do nothing returning id into saved;
  if saved is null then
    select n.id into saved from ecosort_private.player_notifications n
    where n.actor=auth.uid() and n.request_key=ecosort_notify_players.request_key
      and n.player_id is not distinct from target_player
      and n.title=ecosort_notify_players.title and n.body=ecosort_notify_players.body;
    if saved is null then raise exception 'Notification reference already used' using errcode='23505'; end if;
  else
    insert into ecosort_private.operations_audit(actor,action,entity,after_state)
    values(auth.uid(),'content.notification_sent',coalesce(target_player::text,'All players'),jsonb_build_object('notification',saved));
  end if;
  return saved;
end;
$$;

create function ecosort_private.inbox_rows(inbox text, account uuid)
returns table(id text,title text,body text,created_at timestamptz,report_id uuid)
language sql stable set search_path='' as $$
  select a.event_id,
    case a.action when 'support.report_submitted' then 'New support report'
      when 'support.player_replied' then 'Player replied'
      when 'shop.purchase' then 'Player purchase'
      when 'game.level_cleared' then 'Level cleared' end,
    case when a.action in ('support.report_submitted','support.player_replied')
      then 'Open the report in the Support Center.' else a.entity end,
    a.recorded_at,
    case when a.action in ('support.report_submitted','support.player_replied') then a.entity::uuid end
  from ecosort_private.player_record_activity a
  where inbox='admin' and a.action in ('support.report_submitted','support.player_replied','shop.purchase','game.level_cleared')
    and a.recorded_at >= now()-interval '30 days'
  union all
  select 'notice:'||n.id,n.title,n.body,n.created_at,null
  from ecosort_private.player_notifications n
  where inbox='player' and (n.player_id=account or n.player_id is null) and n.created_at >= now()-interval '30 days'
  union all
  select 'reply:'||m.id,'EcoSort Support replied',r.title,m.created_at,r.id
  from ecosort_private.support_messages m join ecosort_private.support_reports r on r.id=m.report_id
  where inbox='player' and r.player_id=account and m.sender='support' and m.created_at >= now()-interval '30 days';
$$;

create function ecosort_private.require_inbox(inbox text) returns uuid
language plpgsql stable set search_path='' as $$
declare account uuid := auth.uid();
begin
  if inbox='admin' then perform ecosort_private.require_player_admin();
  elsif inbox is distinct from 'player' or not ecosort_private.active_player_session(account)
    or not exists(select 1 from ecosort_private.analytics_players where id=account) then
    raise exception 'Active inbox session required' using errcode='42501';
  end if;
  return account;
end;
$$;

create function public.ecosort_notifications(inbox text)
returns jsonb language plpgsql stable security definer set search_path='' as $$
declare account uuid := ecosort_private.require_inbox(inbox);
begin
  return (
    select coalesce(jsonb_agg(to_jsonb(v) order by v.created_at desc,v.id desc),'[]')
    from (
      select n.*, r.notification_id is not null as is_read
      from (select * from ecosort_private.inbox_rows(inbox,account) order by created_at desc,id desc limit 50) n
      left join ecosort_private.notification_reads r on r.account_id=account
        and r.inbox=ecosort_notifications.inbox and r.notification_id=n.id
    ) v
  );
end;
$$;

create function public.ecosort_notification_read(inbox text, notice_id text)
returns void language plpgsql security definer set search_path='' as $$
declare account uuid := ecosort_private.require_inbox(inbox);
begin
  if not exists(select 1 from ecosort_private.inbox_rows(inbox,account) where id=notice_id) then
    raise exception 'Notification unavailable' using errcode='42501';
  end if;
  insert into ecosort_private.notification_reads(account_id,inbox,notification_id) values(account,inbox,notice_id)
  on conflict do nothing;
end;
$$;

revoke all on function ecosort_private.audit_player_change(),
  ecosort_private.require_inbox(text),ecosort_private.inbox_rows(text,uuid),
  public.ecosort_player_access_event(text,text),public.ecosort_notify_players(uuid,uuid,text,text),
  public.ecosort_notifications(text),public.ecosort_notification_read(text,text) from public,anon,authenticated;
grant execute on function public.ecosort_player_access_event(text,text),public.ecosort_notify_players(uuid,uuid,text,text),
  public.ecosort_notifications(text),public.ecosort_notification_read(text,text) to authenticated;

commit;
