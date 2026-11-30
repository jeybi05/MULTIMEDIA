begin;

create table ecosort_private.operations (
  singleton boolean primary key default true check (singleton),
  revision integer not null default 0,
  maintenance boolean not null default false,
  maintenance_message text not null default 'EcoSort is temporarily undergoing maintenance.',
  minimum_android_version text,
  updated_at timestamptz
);
insert into ecosort_private.operations default values;
create table ecosort_private.admin_owners (
  user_id uuid primary key references ecosort_private.admins(user_id) on delete cascade
);
create table ecosort_private.operations_audit (
  id bigint generated always as identity primary key,
  actor uuid not null,
  action text not null,
  entity text not null,
  reason text,
  before_state jsonb,
  after_state jsonb,
  recorded_at timestamptz not null default clock_timestamp(),
  session_fingerprint text unique
);
create index operations_audit_recent on ecosort_private.operations_audit(recorded_at desc,id desc);
alter table ecosort_private.operations enable row level security;
alter table ecosort_private.operations_audit enable row level security;
alter table ecosort_private.admin_owners enable row level security;

create or replace function ecosort_private.active_player_session(account_id uuid)
returns boolean language sql stable set search_path = '' as $$
  select exists (
    select 1 from auth.users u join auth.sessions s on s.user_id=u.id
    where u.id=account_id
      and s.id=case when auth.jwt()->>'session_id' ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'
        then (auth.jwt()->>'session_id')::uuid end
      and u.is_anonymous is not true and u.email_confirmed_at is not null
      and (u.banned_until is null or u.banned_until<=now())
      and coalesce((to_jsonb(s)->>'not_after')::timestamptz>now(),true)
  );
$$;

create or replace function public.ecosort_campaign_config(level_key text)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('schema',1,'levelId',b.level_id,'mode',b.mode,
    'version',r.version,'rules',r.rules,'xp',r.xp,'quizVersion',q.version,
    'plan',q.plans->b.level_id,'questions',case when q.version is null then null else coalesce((
      select jsonb_object_agg(question.key,question.value)
      from jsonb_each(q.questions) question where q.plans->b.level_id ? question.key
    ),'{}'::jsonb) end)
  from ecosort_private.campaign_levels b
  left join ecosort_private.level_settings s on s.level_id=b.level_id
  left join ecosort_private.level_releases r on r.level_id=b.level_id and r.version=s.version
  left join lateral (select * from ecosort_private.campaign_quiz_releases order by version desc limit 1) q
    on b.mode='quiz' and ecosort_private.active_player_session(auth.uid())
  where b.level_id=level_key;
$$;

create or replace function ecosort_private.require_quiz_admin()
returns void language plpgsql stable security invoker set search_path = '' as $$
begin
  if not exists (select 1 from ecosort_private.admins where user_id=auth.uid()) then
    raise exception 'Administrator access required' using errcode='42501';
  end if;
  if not ecosort_private.active_player_session(auth.uid()) then
    raise exception 'Active administrator session required' using errcode='42501';
  end if;
end;
$$;

create or replace function ecosort_private.require_player_admin()
returns void language plpgsql stable security invoker set search_path = '' as $$
begin
  perform ecosort_private.require_quiz_admin();
end;
$$;

create function public.ecosort_operations_status()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('maintenance',o.maintenance,
    'message',case when o.maintenance then o.maintenance_message end,
    'minimumVersion',o.minimum_android_version,
    'releaseVersion',(select published->'version' from ecosort_private.content_entries where kind='download'))
  from ecosort_private.operations o;
$$;

create function ecosort_private.require_operations_open()
returns void language plpgsql set search_path = '' as $$
begin
  perform pg_advisory_xact_lock_shared(1818010);
  if (select maintenance from ecosort_private.operations) then
    raise exception 'EcoSort is undergoing maintenance. Please try again later.' using errcode='55000';
  end if;
end;
$$;

create function public.ecosort_operations_admin()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'settings',(select to_jsonb(o)-'singleton' from ecosort_private.operations o),
    'release',(select published from ecosort_private.content_entries where kind='download'));
end;
$$;

create function public.ecosort_operations_save(expected_revision integer, enabled boolean, notice text,
  minimum_version text, change_reason text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  old_row ecosort_private.operations;
  next_row ecosort_private.operations;
  clean_reason text;
  clean_notice text;
  minimum text;
begin
  perform ecosort_private.require_player_admin();
  clean_reason := ecosort_private.content_text(change_reason,500,true);
  clean_notice := ecosort_private.content_text(notice,500,true);
  minimum := ecosort_private.content_text(minimum_version,32);
  if enabled is null or (minimum is not null and minimum !~ '^[0-9]{1,6}[.][0-9]{1,6}[.][0-9]{1,6}$') then
    raise exception 'Enter an Android version such as 0.1.0' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(1818010);
  select * into strict old_row from ecosort_private.operations for update;
  if old_row.revision is distinct from expected_revision then
    raise exception 'Refresh settings before saving' using errcode='40001';
  end if;
  update ecosort_private.operations
    set revision=revision+1,maintenance=enabled,maintenance_message=clean_notice,
      minimum_android_version=minimum,updated_at=clock_timestamp()
    where singleton returning * into next_row;
  insert into ecosort_private.operations_audit(actor,action,entity,reason,before_state,after_state)
  values(auth.uid(),case when enabled<>old_row.maintenance then 'maintenance.changed' else 'settings.updated' end,
    'global',clean_reason,to_jsonb(old_row)-'singleton',to_jsonb(next_row)-'singleton');
  return to_jsonb(next_row)-'singleton';
end;
$$;

create function public.ecosort_admin_accounts()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'canManage',exists(select 1 from ecosort_private.admin_owners where user_id=auth.uid()),
    'accounts',coalesce((select jsonb_agg(jsonb_build_object(
      'id',a.user_id,'email',u.email,'owner',o.user_id is not null) order by u.email)
      from ecosort_private.admins a join auth.users u on u.id=a.user_id
      left join ecosort_private.admin_owners o on o.user_id=a.user_id),'[]'::jsonb));
end;
$$;

create function public.ecosort_admin_role(target uuid, enabled boolean, change_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  clean_reason text;
begin
  perform ecosort_private.require_player_admin();
  if not exists(select 1 from ecosort_private.admin_owners where user_id=auth.uid()) then
    raise exception 'Administrator owner access required' using errcode='42501';
  end if;
  clean_reason := ecosort_private.content_text(change_reason,500,true);
  if target is null or enabled is null or target=auth.uid() then
    raise exception 'Select a different account' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(1818011);
  perform 1 from auth.users where id=target and email is not null and is_anonymous is not true
    and email_confirmed_at is not null and (not enabled or banned_until is null or banned_until<=now())
    for update;
  if not found or exists(select 1 from ecosort_private.admin_owners where user_id=target) then
    raise exception 'Account is unavailable for permission changes' using errcode='42501';
  end if;
  if enabled then
    insert into ecosort_private.admins(user_id) values(target) on conflict do nothing;
  else
    delete from ecosort_private.admins where user_id=target;
  end if;
  if not found then return; end if;
  delete from auth.sessions where user_id=target;
  insert into ecosort_private.operations_audit(actor,action,entity,reason,before_state,after_state)
    values(auth.uid(),'admin.permission',target::text,clean_reason,
      jsonb_build_object('admin',not enabled),jsonb_build_object('admin',enabled));
end;
$$;

create function public.ecosort_admin_session()
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  insert into ecosort_private.operations_audit(actor,action,entity,session_fingerprint)
    values(auth.uid(),'admin.sign_in','Web Admin',md5(auth.jwt()->>'session_id'))
    on conflict(session_fingerprint) do nothing;
  return true;
end;
$$;

create or replace function public.ecosort_quiz_start(question_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_campaign_player(auth.uid());
  perform ecosort_private.require_operations_open();
  return ecosort_private.ecosort_quiz_start(question_id);
end;
$$;

alter function public.ecosort_campaign_submit(uuid,jsonb) set schema ecosort_private;
create function public.ecosort_campaign_submit(expected_player uuid, submission jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_campaign_player(expected_player);
  perform ecosort_private.require_operations_open();
  return ecosort_private.ecosort_campaign_submit(expected_player, submission);
end;
$$;
revoke all on function public.ecosort_campaign_submit(uuid,jsonb) from public,anon,authenticated;
grant execute on function public.ecosort_campaign_submit(uuid,jsonb) to authenticated;

alter function public.ecosort_eco_buy(uuid,text,integer) set schema ecosort_private;
create function public.ecosort_eco_buy(expected_player uuid, cosmetic_id text, expected_price integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_eco_player(expected_player);
  perform ecosort_private.require_operations_open();
  return ecosort_private.ecosort_eco_buy(expected_player, cosmetic_id, expected_price);
end;
$$;
revoke all on function public.ecosort_eco_buy(uuid,text,integer) from public,anon,authenticated;
grant execute on function public.ecosort_eco_buy(uuid,text,integer) to authenticated;

alter function public.ecosort_progress_claim(uuid,text,text,integer,date) set schema ecosort_private;
create function public.ecosort_progress_claim(expected_player uuid, reward_kind text, source_id text, expected_revision integer, challenge_day date default null)
returns text language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_eco_player(expected_player);
  perform ecosort_private.require_operations_open();
  return ecosort_private.ecosort_progress_claim(expected_player, reward_kind, source_id, expected_revision, challenge_day);
end;
$$;
revoke all on function public.ecosort_progress_claim(uuid,text,text,integer,date) from public,anon,authenticated;
grant execute on function public.ecosort_progress_claim(uuid,text,text,integer,date) to authenticated;

create function ecosort_private.audit_operational_change()
returns trigger language plpgsql set search_path = '' as $$
declare
  prior jsonb := case when tg_op='UPDATE' then to_jsonb(old) end;
  next jsonb := to_jsonb(new);
  fields text[] := string_to_array(tg_argv[2],',');
  before_summary jsonb;
  after_summary jsonb;
begin
  if auth.uid() is null then return new; end if;
  select jsonb_object_agg(key,value) into before_summary from jsonb_each(prior) where key=any(fields);
  select jsonb_object_agg(key,value) into after_summary from jsonb_each(next) where key=any(fields);
  if tg_op='INSERT' or before_summary is distinct from after_summary then
    insert into ecosort_private.operations_audit(actor,action,entity,before_state,after_state)
      values(auth.uid(),tg_argv[0],coalesce(next->>tg_argv[1],tg_table_name),before_summary,after_summary);
  end if;
  return new;
end;
$$;

create trigger audit_shop after insert or update on ecosort_private.eco_catalog
for each row execute function ecosort_private.audit_operational_change('shop.updated','id','price,revision,status,available,min_level');
create trigger audit_levels after insert on ecosort_private.level_releases
for each row execute function ecosort_private.audit_operational_change('configuration.level_published','level_id','version,xp');
create trigger audit_quiz_release after insert on ecosort_private.campaign_quiz_releases
for each row execute function ecosort_private.audit_operational_change('configuration.quiz_published','version','version');
create trigger audit_waste_release after insert on ecosort_private.waste_catalog_releases
for each row execute function ecosort_private.audit_operational_change('configuration.waste_published','version','version');
create trigger audit_archive_release after insert or update on ecosort_private.archive_content
for each row execute function ecosort_private.audit_operational_change('content.archive_published','id','kind,revision');
create trigger audit_archive_guidance after insert or update on ecosort_private.archive_guidance
for each row execute function ecosort_private.audit_operational_change('content.specimen_published','specimen_id','revision');
create trigger audit_daily_template after insert or update on ecosort_private.daily_templates
for each row execute function ecosort_private.audit_operational_change('configuration.daily_template','id','version,revision,published,status');
create trigger audit_honor_definition after insert or update on ecosort_private.honor_definitions
for each row execute function ecosort_private.audit_operational_change('configuration.honor','id','version,revision,published,status');

create view ecosort_private.security_activity as
select 'op:'||id as event_id,actor,action,entity,reason,before_state,after_state,recorded_at
from ecosort_private.operations_audit
union all select 'content:'||id,actor,'content.'||action,coalesce(entry_id::text,media_path),null,
  case when before_state is not null then jsonb_build_object('revision',before_state->'revision','published',before_state->>'published' is not null,'archived',before_state->'archived') end,
  jsonb_build_object('revision',after_state->'revision','published',after_state->>'published' is not null,'archived',after_state->'archived'),
  recorded_at from ecosort_private.content_audit
union all select 'player:'||id,actor_id,'player.'||action,player_id::text,reason,before_state,after_state,recorded_at
from ecosort_private.player_admin_actions
union all select 'ranking:'||id,actor_id,'ranking.'||action,session_cursor::text,reason,null,null,reviewed_at
from ecosort_private.ranking_reviews
union all select 'wallet:'||id,actor_id,'wallet.adjustment',player_id::text,description,
  jsonb_build_object('balance',before_balance),jsonb_build_object('balance',after_balance),recorded_at
from ecosort_private.eco_ledger where kind='adjustment' and actor_id is not null
union all select 'ownership:'||player_id||':'||item_id,actor_id,'wallet.restore_ownership',player_id::text,
  evidence,null,jsonb_build_object('item',item_id),acquired_at
from ecosort_private.eco_ownership where actor_id is not null;

create function public.ecosort_level_rollback(level_key text, expected_version integer,
  source_version integer, change_reason text)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  current_version integer;
  previous ecosort_private.level_releases;
  clean_reason text;
begin
  perform ecosort_private.require_player_admin();
  clean_reason := ecosort_private.content_text(change_reason,500,true);
  perform pg_advisory_xact_lock(1818005);
  select version into current_version from ecosort_private.level_settings where level_id=level_key for update;
  if not found or current_version is distinct from expected_version then
    raise exception 'Refresh the level before restoring a version' using errcode='40001';
  end if;
  select * into previous from ecosort_private.level_releases
  where level_id=level_key and version=source_version and version<current_version;
  if not found then
    raise exception 'Select a previous published version' using errcode='22023';
  end if;
  insert into ecosort_private.level_releases(level_id,version,campaign,rules,xp)
    values(level_key,current_version+1,previous.campaign,previous.rules,previous.xp);
  update ecosort_private.level_settings set version=current_version+1 where level_id=level_key;
  insert into ecosort_private.operations_audit(actor,action,entity,reason,before_state,after_state)
    values(auth.uid(),'configuration.level_rollback',level_key,clean_reason,
      jsonb_build_object('version',current_version),
      jsonb_build_object('version',current_version+1,'restoredFrom',source_version));
  return current_version+1;
end;
$$;

create function public.ecosort_security_audit(action_group text default null, search_term text default null,
  page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare result jsonb;
begin
  perform ecosort_private.require_player_admin();
  if page_offset is null or page_offset not between 0 and 100000
      or length(coalesce(search_term,''))>100
      or (action_group is not null and action_group not in (
        'admin','maintenance','settings','content','configuration','player','ranking','wallet','shop')) then
    raise exception 'Invalid audit filters' using errcode='22023';
  end if;
  with results as (
    select a.*, 'success'::text as outcome from ecosort_private.security_activity a
    where (action_group is null or split_part(a.action,'.',1)=action_group)
      and (nullif(btrim(search_term),'') is null or
        strpos(lower(concat_ws(' ',a.action,a.entity,a.actor::text,a.reason)),lower(btrim(search_term)))>0)
    order by recorded_at desc,event_id desc offset page_offset limit 26
  )
  select jsonb_build_object('events',coalesce((select jsonb_agg(to_jsonb(visible) order by recorded_at desc,event_id desc)
    from (select * from results order by recorded_at desc,event_id desc limit 25) visible),'[]'::jsonb),
    'hasMore',(select count(*)>25 from results)) into result;
  return result;
end;
$$;

revoke all on all tables in schema ecosort_private from public,anon,authenticated;
revoke all on all sequences in schema ecosort_private from public,anon,authenticated;
revoke all on all functions in schema ecosort_private from public,anon,authenticated;
revoke all on function public.ecosort_operations_status(),public.ecosort_operations_admin(),
  public.ecosort_operations_save(integer,boolean,text,text,text),public.ecosort_admin_accounts(),
  public.ecosort_admin_role(uuid,boolean,text),public.ecosort_admin_session(),public.ecosort_security_audit(text,text,integer),
  public.ecosort_level_rollback(text,integer,integer,text)
  from public,anon,authenticated;
grant execute on function public.ecosort_operations_status() to anon,authenticated;
grant execute on function public.ecosort_operations_admin(),public.ecosort_operations_save(integer,boolean,text,text,text),
  public.ecosort_admin_accounts(),public.ecosort_admin_role(uuid,boolean,text),public.ecosort_admin_session(),
  public.ecosort_security_audit(text,text,integer),public.ecosort_level_rollback(text,integer,integer,text) to authenticated;

commit;

