begin;

alter table ecosort_private.waste_items add column created_at timestamptz;
alter table ecosort_private.waste_items alter column created_at set default clock_timestamp();
alter table ecosort_private.waste_items add column updated_at timestamptz;
alter table ecosort_private.waste_items alter column updated_at set default clock_timestamp();

create function ecosort_private.waste_item_touch()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := clock_timestamp();
  return new;
end;
$$;
create trigger waste_item_touch before update on ecosort_private.waste_items
for each row execute function ecosort_private.waste_item_touch();
revoke all on function ecosort_private.waste_item_touch() from public, anon, authenticated;

create or replace function public.ecosort_waste_admin_library()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare live_catalog jsonb;
begin
  perform ecosort_private.require_player_admin();
  live_catalog := public.ecosort_waste_catalog();
  return jsonb_build_object(
    'canEdit', true,
    'items', coalesce((
      select jsonb_object_agg(w.id, w.draft || jsonb_build_object(
        'revision', w.revision, 'publishedLevelIds', w.assigned_levels,
        'live', w.published is not null,
        'createdAt', w.created_at, 'updatedAt', w.updated_at
      )) from ecosort_private.waste_items w
    ), '{}'::jsonb),
    'catalogVersion', live_catalog->'version',
    'publishedItems', live_catalog->'items',
    'levels', live_catalog->'levels'
  );
end;
$$;

create function public.ecosort_waste_admin_history(before_version integer default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'version', r.version, 'publishedAt', r.published_at,
      'itemCount', (select count(*) from jsonb_object_keys(r.snapshot->'items'))
    ) order by r.version desc)
    from (
      select version, published_at, snapshot from ecosort_private.waste_catalog_releases
      where before_version is null or version < before_version
      order by version desc limit 20
    ) r
  ), '[]'::jsonb);
end;
$$;

create function public.ecosort_waste_admin_restore(expected_version integer,
  source_version integer, change_reason text)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  current_version integer;
  next_version integer;
  restore_snapshot jsonb;
  clean_reason text;
begin
  perform ecosort_private.require_player_admin();
  clean_reason := ecosort_private.content_text(change_reason, 500, true);
  perform pg_advisory_xact_lock(1818005);
  perform pg_advisory_xact_lock(1818004);
  select max(version) into current_version from ecosort_private.waste_catalog_releases;
  if current_version is distinct from expected_version then
    raise exception 'Refresh the library before restoring a version' using errcode = '40001';
  end if;
  select snapshot into restore_snapshot from ecosort_private.waste_catalog_releases
  where version = source_version and version < current_version;
  if not found then
    raise exception 'Select a previous published catalog' using errcode = '22023';
  end if;

  if jsonb_typeof(restore_snapshot->'items') is distinct from 'object'
      or jsonb_typeof(restore_snapshot->'levels') is distinct from 'object'
      or exists (
        select 1 from jsonb_object_keys(restore_snapshot->'items') as item(id)
        left join ecosort_private.waste_items w on w.id = item.id where w.id is null
      ) or exists (
        select 1 from ecosort_private.campaign_levels l
        left join ecosort_private.level_settings s on s.level_id = l.level_id
        left join ecosort_private.level_releases v on v.level_id = s.level_id and v.version = s.version
        cross join lateral (select restore_snapshot->'levels'->l.level_id pool) p
        where l.mode in ('catcher','maze') and (
          jsonb_typeof(p.pool) is distinct from 'array' or p.pool = '[]'::jsonb
          or (v.rules->'configuredItems' is not null
              and not coalesce(p.pool @> (v.rules->'configuredItems'), false))
          or (l.mode = 'maze' and exists (
            select 1 from ecosort_private.campaign_items c
            where l.rules->'items' ? c.item_id and c.maze_bin is not null and not exists (
              select 1 from jsonb_array_elements_text(p.pool) as saved(id)
              where restore_snapshot->'items'->saved.id->>'mazeBin' = c.maze_bin
            )
          ))
        )
      ) then
    raise exception 'This catalog is incompatible with the current campaign pools' using errcode = '22023';
  end if;

  with restored as (
    select w.id, restore_snapshot->'items'->w.id item_record,
      array(
        select levels.key from jsonb_each(restore_snapshot->'levels') levels
        where levels.value ? w.id order by levels.key
      ) level_ids
    from ecosort_private.waste_items w
  )
  update ecosort_private.waste_items w
  set published = r.item_record, assigned_levels = r.level_ids, revision = w.revision + 1
  from restored r where w.id = r.id and
    (w.published is distinct from r.item_record or w.assigned_levels is distinct from r.level_ids);

  if ecosort_private.waste_release_snapshot() is distinct from restore_snapshot then
    raise exception 'The restored assignments do not match the saved catalog' using errcode = '22023';
  end if;
  insert into ecosort_private.waste_catalog_releases (snapshot, published_by)
    values (restore_snapshot, auth.uid()) returning version into next_version;
  insert into ecosort_private.operations_audit(actor, action, entity, reason, before_state, after_state)
    values (auth.uid(), 'configuration.waste_rollback', 'Waste Catalog', clean_reason,
      jsonb_build_object('version', current_version),
      jsonb_build_object('version', next_version, 'restoredFrom', source_version));
  return next_version;
end;
$$;

revoke all on function public.ecosort_waste_admin_history(integer),
  public.ecosort_waste_admin_restore(integer, integer, text) from public, anon, authenticated;
grant execute on function public.ecosort_waste_admin_history(integer),
  public.ecosort_waste_admin_restore(integer, integer, text) to authenticated;

commit;
