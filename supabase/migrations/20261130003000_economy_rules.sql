begin;

create table ecosort_private.eco_reward_rules (
  singleton boolean primary key default true check (singleton),
  revision integer not null default 0,
  first_clear integer not null default 50 check (first_clear between 1 and 10000),
  star integer not null default 20 check (star between 1 and 10000),
  flawless integer not null default 30 check (flawless between 1 and 10000),
  stage integer not null default 250 check (stage between 1 and 10000),
  replay integer not null default 10 check (replay between 1 and 10000),
  replays_per_day integer not null default 5 check (replays_per_day between 0 and 100),
  level_up integer not null default 100 check (level_up between 1 and 10000),
  updated_at timestamptz,
  updated_by uuid
);
insert into ecosort_private.eco_reward_rules default values;
alter table ecosort_private.eco_reward_rules enable row level security;
revoke all on ecosort_private.eco_reward_rules from public,anon,authenticated;

create function ecosort_private.eco_xp_per_level()
returns integer language sql immutable set search_path = '' as $$ select 500; $$;
revoke all on function ecosort_private.eco_xp_per_level() from public,anon,authenticated;

create or replace function ecosort_private.eco_player_level(player uuid) returns integer
language sql stable set search_path = '' as $$
  select (coalesce(sum(xp),0) / ecosort_private.eco_xp_per_level() + 1)::integer
  from ecosort_private.campaign_sessions where player_id = player and completed
    and not (submission #> '{result,practice}' is not distinct from 'true'::jsonb
      or submission #> '{result,tutorial}' is not distinct from 'true'::jsonb);
$$;

create or replace function ecosort_private.eco_reward_session(s ecosort_private.campaign_sessions)
returns void language plpgsql set search_path = '' as $$
declare
  policy ecosort_private.eco_reward_rules;
  stage text;
  star integer;
  player_level integer;
  reached integer;
begin
  if not s.completed or not ecosort_private.eco_eligible(s.player_id)
      or s.submission #> '{result,practice}' = 'true'::jsonb
      or s.submission #> '{result,tutorial}' = 'true'::jsonb then return; end if;
  perform ecosort_private.eco_lock(s.player_id);
  select * into strict policy from ecosort_private.eco_reward_rules where singleton;
  perform ecosort_private.eco_post(s.player_id,'clear:'||s.level_id,'firstClear',policy.first_clear,s.level_id,'First campaign clear',s.session_id);
  for star in 1..least(s.stars,3) loop
    perform ecosort_private.eco_post(s.player_id,'star:'||s.level_id||':'||star,'star',policy.star,s.level_id,'Campaign star '||star,s.session_id);
  end loop;
  if s.correct > 0 and s.incorrect = 0 and s.unanswered = 0 then
    perform ecosort_private.eco_post(s.player_id,'perfect:'||s.level_id,'perfect',policy.flawless,s.level_id,'First flawless mission',s.session_id);
  end if;
  select stage_id into strict stage from ecosort_private.campaign_levels where level_id = s.level_id;
  if not exists (
    select 1 from ecosort_private.campaign_levels l where l.stage_id = stage
      and not exists (select 1 from ecosort_private.campaign_sessions c
        where c.player_id = s.player_id and c.level_id = l.level_id and c.completed
          and not (c.submission #> '{result,practice}' is not distinct from 'true'::jsonb
            or c.submission #> '{result,tutorial}' is not distinct from 'true'::jsonb)
          and c.cursor_id <= s.cursor_id)
  ) then
    perform ecosort_private.eco_post(s.player_id,'stage:'||stage,'stage',policy.stage,stage,'Campaign stage completed',s.session_id);
  end if;
  -- Cap replays by server receipt date in Manila. Client timestamps cannot reset the cap.
  if exists(select 1 from ecosort_private.campaign_sessions c where c.player_id = s.player_id
      and c.level_id = s.level_id and c.completed and c.cursor_id < s.cursor_id
      and not (c.submission #> '{result,practice}' is not distinct from 'true'::jsonb
        or c.submission #> '{result,tutorial}' is not distinct from 'true'::jsonb))
     and (select count(*) from ecosort_private.eco_ledger e
       join ecosort_private.campaign_sessions c on c.player_id = e.player_id and c.session_id = e.related_id
       where e.player_id = s.player_id and e.kind = 'replay'
         and (c.received_at at time zone 'Asia/Manila')::date = (s.received_at at time zone 'Asia/Manila')::date) < policy.replays_per_day then
    perform ecosort_private.eco_post(s.player_id,'replay:'||s.session_id,'replay',policy.replay,s.level_id,'Successful campaign replay',s.session_id);
  end if;
  select (coalesce(sum(xp),0) / ecosort_private.eco_xp_per_level() + 1)::integer into player_level
    from ecosort_private.campaign_sessions where player_id = s.player_id and cursor_id <= s.cursor_id and completed
      and not (submission #> '{result,practice}' is not distinct from 'true'::jsonb
        or submission #> '{result,tutorial}' is not distinct from 'true'::jsonb);
  for reached in 2..player_level loop
    perform ecosort_private.eco_post(s.player_id,'level:'||reached,'level',policy.level_up,'level:'||reached,'Campaign player level '||reached,s.session_id);
  end loop;
  insert into ecosort_private.eco_ownership(player_id,item_id,source,evidence)
    select s.player_id,id,'Verified campaign progression',s.session_id
    from ecosort_private.eco_catalog where reward_level <= player_level
    on conflict do nothing;
end;
$$;

create function public.ecosort_eco_admin_rules()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'rewards',(select to_jsonb(r)-'singleton' from ecosort_private.eco_reward_rules r where singleton),
    'xpPerLevel',ecosort_private.eco_xp_per_level(),
    'ranks',(
      select jsonb_agg(jsonb_build_object('level',starting_level,'name',rank_name) order by starting_level)
      from (values (1,'Eco Rookie'),(3,'Eco Explorer'),(6,'Waste Specialist'),
        (9,'Nature Guardian'),(13,'Earth Protector'),(17,'Eco Champion'),(21,'Eco Legend'))
        ranks(starting_level,rank_name)
    ),
    'milestones',(
      select coalesce(jsonb_agg(jsonb_build_object('level',reward_level,'name',name)
        order by reward_level,id),'[]'::jsonb)
      from ecosort_private.eco_catalog where reward_level is not null
    )
  );
end;
$$;

create function public.ecosort_eco_admin_reward_rules_save(expected_revision integer, rules jsonb, change_reason text)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  prior ecosort_private.eco_reward_rules;
  saved ecosort_private.eco_reward_rules;
  reason text := nullif(btrim(change_reason),'');
begin
  perform ecosort_private.require_player_admin();
  if reason is null or char_length(reason) not between 5 and 500 then
    raise exception 'Enter a reason from 5 to 500 characters' using errcode='22023';
  end if;
  if jsonb_typeof(rules) is distinct from 'object' then
    raise exception 'Supply valid reward values' using errcode='22023';
  end if;
  select * into strict prior from ecosort_private.eco_reward_rules where singleton for update;
  if prior.revision is distinct from expected_revision then
    raise exception 'Refresh reward rules before saving' using errcode='40001';
  end if;
  update ecosort_private.eco_reward_rules set
    revision=revision+1, first_clear=(rules->>'first_clear')::integer,
    star=(rules->>'star')::integer, flawless=(rules->>'flawless')::integer,
    stage=(rules->>'stage')::integer, replay=(rules->>'replay')::integer,
    replays_per_day=(rules->>'replays_per_day')::integer, level_up=(rules->>'level_up')::integer,
    updated_at=clock_timestamp(),updated_by=auth.uid()
    where singleton returning * into saved;
  insert into ecosort_private.operations_audit(actor,action,entity,reason,before_state,after_state)
    values(auth.uid(),'economy.reward_rules','campaign',reason,to_jsonb(prior),to_jsonb(saved));
  return saved.revision;
end;
$$;

revoke all on function public.ecosort_eco_admin_rules(),
  public.ecosort_eco_admin_reward_rules_save(integer,jsonb,text) from public,anon,authenticated;
grant execute on function public.ecosort_eco_admin_rules(),
  public.ecosort_eco_admin_reward_rules_save(integer,jsonb,text) to authenticated;

commit;
