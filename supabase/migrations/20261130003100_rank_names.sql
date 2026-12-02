begin;

create table ecosort_private.eco_rank_names (
  starting_level integer primary key check (starting_level in (1,3,6,9,13,17,21)),
  default_name text not null unique,
  name text not null check (
    name = btrim(name) and char_length(name) between 2 and 32
    and name !~ '[[:cntrl:]<>]'
  ),
  revision integer not null default 0
);
insert into ecosort_private.eco_rank_names(starting_level,default_name,name)
select starting_level,name,name from (values
  (1,'Eco Rookie'),(3,'Eco Explorer'),(6,'Waste Specialist'),
  (9,'Nature Guardian'),(13,'Earth Protector'),(17,'Eco Champion'),(21,'Eco Legend')
) seeded(starting_level,name);
create unique index eco_rank_names_distinct on ecosort_private.eco_rank_names(lower(name));
alter table ecosort_private.eco_rank_names enable row level security;
revoke all on ecosort_private.eco_rank_names from public,anon,authenticated;

create function ecosort_private.eco_rank_name(player_level bigint)
returns text language sql stable set search_path = '' as $$
  select name from ecosort_private.eco_rank_names
  where starting_level <= greatest(1,player_level)
  order by starting_level desc limit 1;
$$;

create or replace function public.ecosort_eco_admin_rules()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'rewards',(select to_jsonb(r)-'singleton' from ecosort_private.eco_reward_rules r where singleton),
    'xpPerLevel',ecosort_private.eco_xp_per_level(),
    'ranks',(
      select jsonb_agg(jsonb_build_object('level',starting_level,'name',name,'revision',revision)
        order by starting_level)
      from ecosort_private.eco_rank_names
    ),
    'milestones',(
      select coalesce(jsonb_agg(jsonb_build_object('level',reward_level,'name',name)
        order by reward_level,id),'[]'::jsonb)
      from ecosort_private.eco_catalog where reward_level is not null
    )
  );
end;
$$;

create function public.ecosort_eco_admin_rank_name_save(
  rank_level integer, expected_revision integer, rank_name text, change_reason text
) returns integer language plpgsql security definer set search_path = '' as $$
declare
  previous ecosort_private.eco_rank_names;
  saved ecosort_private.eco_rank_names;
  clean_name text;
  reason text;
begin
  perform ecosort_private.require_player_admin();
  clean_name := ecosort_private.content_text(rank_name,32,true);
  reason := ecosort_private.content_text(change_reason,500,true);
  if char_length(clean_name) < 2 or char_length(reason) < 5 or clean_name ~ '[[:cntrl:]<>]' then
    raise exception 'Enter a rank name from 2 to 32 characters and a reason of at least 5 characters' using errcode='22023';
  end if;
  select * into previous from ecosort_private.eco_rank_names where starting_level=rank_level for update;
  if not found or previous.revision is distinct from expected_revision then
    raise exception 'Refresh the rank before saving' using errcode='40001';
  end if;
  if previous.name = clean_name then return previous.revision; end if;
  update ecosort_private.eco_rank_names set name=clean_name,revision=revision+1
    where starting_level=rank_level returning * into saved;
  insert into ecosort_private.operations_audit(actor,action,entity,reason,before_state,after_state)
    values(auth.uid(),'economy.rank_name',rank_level::text,reason,to_jsonb(previous),to_jsonb(saved));
  return saved.revision;
exception when unique_violation then
  raise exception 'That rank name is already in use' using errcode='23505';
end;
$$;
revoke all on function public.ecosort_eco_admin_rank_name_save(integer,integer,text,text)
  from public,anon,authenticated;
grant execute on function public.ecosort_eco_admin_rank_name_save(integer,integer,text,text)
  to authenticated;

-- Both wallet versions already pass through this shared projection.
create or replace function ecosort_private.eco_catalog_for_client(snapshot jsonb, capabilities text[])
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_set(snapshot, '{catalog}', coalesce((
    select jsonb_agg(row order by row->>'id') from jsonb_array_elements(snapshot->'catalog') r(row)
    where row->>'asset_manifest' is null or row#>>'{asset_manifest,required_capability}' = any(capabilities)
      or (snapshot->'owned') ? (row->>'id')
  ), '[]'::jsonb)) || jsonb_build_object('rankNames',(
    select jsonb_object_agg(starting_level::text,name) from ecosort_private.eco_rank_names
  ));
$$;

create or replace function ecosort_private.campaign_player_record(actor uuid, base jsonb)
returns jsonb language sql stable set search_path = '' as $$
  select base || jsonb_build_object(
    'registeredAt', to_char(u.created_at at time zone 'UTC', 'YYYY-MM-DD'),
    'emailVerified', u.email_confirmed_at is not null,
    'gamesPlayed', metrics.attempts,
    'xp', metrics.xp,
    'level', metrics.xp / ecosort_private.eco_xp_per_level() + 1,
    'rank', ecosort_private.eco_rank_name(metrics.xp / ecosort_private.eco_xp_per_level() + 1),
    'stars', metrics.stars,
    'bestScore', metrics.best_score,
    'lastActiveAt', greatest(u.last_sign_in_at, (base->>'lastActiveAt')::timestamptz, (
      select s.ended_at from ecosort_private.campaign_sessions s
      where s.player_id = actor order by s.ended_at desc limit 1
    )),
    'permissions', jsonb_build_array(
      case when u.banned_until > now() then 'reactivate' else 'suspend' end,
      'requestCorrection', 'reviewCorrection'
    )
  )
  from auth.users u
  cross join lateral (
    select coalesce(sum(p.attempts), 0) attempts, coalesce(sum(p.xp), 0) xp,
      coalesce(sum(p.best_stars), 0) stars, max(p.best_score) best_score
    from ecosort_private.campaign_progress p where p.player_id = actor
  ) metrics
  where u.id = actor;
$$;

-- Keep the existing report filters, grouping, order and totals.
alter function public.ecosort_admin_report(text,jsonb,integer) set schema ecosort_private;
revoke all on function ecosort_private.ecosort_admin_report(text,jsonb,integer)
  from public,anon,authenticated;

create function public.ecosort_admin_report(dataset text, filters jsonb default '{}', page_offset integer default 0)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare result jsonb := ecosort_private.ecosort_admin_report(dataset,filters,page_offset);
begin
  if dataset <> 'ranks' then return result; end if;
  return jsonb_set(result,'{rows}',coalesce((
    select jsonb_agg(
      case when n.name is null then r.cells else jsonb_set(r.cells,'{0}',to_jsonb(n.name)) end
      order by r.position
    )
    from jsonb_array_elements(result->'rows') with ordinality r(cells,position)
    left join ecosort_private.eco_rank_names n on n.default_name=r.cells->>0
  ),'[]'::jsonb));
end;
$$;
revoke all on function ecosort_private.eco_rank_name(bigint),
  public.ecosort_admin_report(text,jsonb,integer) from public,anon,authenticated;
grant execute on function public.ecosort_admin_report(text,jsonb,integer) to authenticated;

commit;
