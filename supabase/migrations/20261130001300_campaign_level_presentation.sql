begin;

create or replace function public.ecosort_level_rollback(level_key text, expected_version integer,
  source_version integer, change_reason text)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  current_version integer;
  previous ecosort_private.level_releases;
  level ecosort_private.campaign_levels;
  live_catalog jsonb;
  pool jsonb;
  clean_reason text;
begin
  perform ecosort_private.require_player_admin();
  clean_reason := ecosort_private.content_text(change_reason,500,true);
  perform pg_advisory_xact_lock(1818005);
  perform pg_advisory_xact_lock(1818004);
  select version into current_version from ecosort_private.level_settings where level_id=level_key for update;
  if not found or current_version is distinct from expected_version then
    raise exception 'Refresh the level before restoring a version' using errcode='40001';
  end if;
  select * into previous from ecosort_private.level_releases
  where level_id=level_key and version=source_version and version<current_version;
  if not found then
    raise exception 'Select a previous published version' using errcode='22023';
  end if;

  select * into strict level from ecosort_private.campaign_levels where level_id=level_key;
  if level.mode in ('catcher','maze') then
    live_catalog := public.ecosort_waste_catalog();
    pool := live_catalog->'levels'->level_key;
    if previous.rules->'configuredItems' is distinct from 'null'::jsonb
        and previous.rules ? 'configuredItems' then
      if not coalesce(pool @> (previous.rules->'configuredItems'), false) then
        raise exception 'The previous level version requires items missing from the published Waste Catalog'
          using errcode='22023';
      end if;
      pool := previous.rules->'configuredItems';
    end if;
    if jsonb_typeof(pool) is distinct from 'array' or pool = '[]'::jsonb then
      raise exception 'The level needs a compatible published item pool' using errcode='22023';
    end if;
    if level.mode='maze' and exists (
      select 1 from ecosort_private.campaign_items c
      where level.rules->'items' ? c.item_id and c.maze_bin is not null
        and not exists (
          select 1 from jsonb_array_elements_text(pool) as item(id)
          where live_catalog->'items'->item.id->>'mazeBin' = c.maze_bin
        )
    ) then
      raise exception 'The previous level version no longer covers every Maze destination'
        using errcode='22023';
    end if;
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

create function ecosort_private.level_presentation(campaign jsonb)
returns jsonb language sql immutable set search_path = '' as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'title', nullif(btrim(campaign->>'title'),''),
    'difficulty', nullif(btrim(campaign #>> '{settings,difficulty}'),''),
    'available', campaign->'mobileAvailable'
  ));
$$;

create function ecosort_private.check_level_presentation()
returns trigger language plpgsql set search_path = '' as $$
declare meta jsonb := ecosort_private.level_presentation(new.campaign);
begin
  if (new.campaign ? 'title' and jsonb_typeof(new.campaign->'title') <> 'string')
      or (new.campaign #> '{settings,difficulty}' is not null
          and jsonb_typeof(new.campaign #> '{settings,difficulty}') <> 'string')
      or char_length(meta->>'title') > 120 or char_length(meta->>'difficulty') > 40
      or concat(meta->>'title',meta->>'difficulty') ~ '[[:cntrl:]]'
      or (meta ? 'available' and jsonb_typeof(meta->'available') <> 'boolean') then
    raise exception 'Invalid mobile title, difficulty or availability' using errcode = '22023';
  end if;
  return new;
end;
$$;
create trigger check_level_presentation before insert on ecosort_private.level_releases
for each row execute function ecosort_private.check_level_presentation();

create function public.ecosort_campaign_presentation()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('schema',1,'levels',coalesce(jsonb_object_agg(
    r.level_id,ecosort_private.level_presentation(r.campaign)), '{}'::jsonb))
  from ecosort_private.level_settings s
  join ecosort_private.level_releases r on r.level_id=s.level_id and r.version=s.version;
$$;

create or replace function public.ecosort_campaign_config(level_key text)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('schema',1,'levelId',b.level_id,'mode',b.mode,
    'version',r.version,'rules',r.rules,'xp',r.xp,
    'presentation',ecosort_private.level_presentation(r.campaign),'quizVersion',q.version,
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

revoke all on function ecosort_private.level_presentation(jsonb),
  ecosort_private.check_level_presentation(), public.ecosort_campaign_presentation()
  from public, anon, authenticated;
grant execute on function public.ecosort_campaign_presentation() to anon, authenticated;

commit;
