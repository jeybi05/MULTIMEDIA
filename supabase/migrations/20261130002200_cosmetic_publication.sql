begin;

create table ecosort_private.eco_asset_attestation (
  item_id text primary key references ecosort_private.eco_catalog(id),
  draft_revision integer not null,
  manifest jsonb not null,
  reviewed_by uuid not null,
  validated_at timestamptz not null default now()
);
alter table ecosort_private.eco_asset_attestation enable row level security;
revoke all on ecosort_private.eco_asset_attestation from public, anon, authenticated;

create or replace function ecosort_private.check_cosmetic_asset_manifest()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  manifest jsonb := new.asset_manifest;
  previous jsonb;
  mode text;
  slots jsonb;
  settings jsonb;
  expected_slot text;
  item_asset jsonb;
  is_runtime boolean;
  old_paths text[] := array[]::text[];
  object_path text;
  object_metadata jsonb;
  needs_client_negotiation boolean;
  unchanged_live_offer boolean := false;
begin
  if tg_op = 'UPDATE' then
    previous := old.asset_manifest;
    unchanged_live_offer := old.status = 'published' and old.available and old.price is not null
      and new.art is not distinct from old.art
      and (new.equipment_art - 'reviewed') is not distinct from (old.equipment_art - 'reviewed');
  end if;
  needs_client_negotiation := case new.category
    when 'mascotOutfit' then new.equipment_art->>'mascot_mode' = 'overlay'
    when 'catcherBinSkin' then case when jsonb_typeof(new.equipment_art) = 'object'
      then (select count(*) from jsonb_object_keys(new.equipment_art - 'reviewed')) = 1
      else false end
    else false
  end;
  if new.id like 'custom-%' and new.status = 'published' and new.available and new.price is not null
     and needs_client_negotiation and not unchanged_live_offer
  then raise exception 'This mode needs client compatibility negotiation before sale' using errcode = '22023'; end if;

  if manifest is null and previous is null then return new; end if;

  if previous is not null and old.status in ('published', 'retired') then
    if manifest is distinct from previous or new.id is distinct from old.id
       or new.category is distinct from old.category or new.art is distinct from old.art
       or new.equipment_art is distinct from old.equipment_art or new.included
       or new.status not in ('published', 'retired')
       or (old.category = 'playerTitle' and new.name is distinct from old.name)
    then raise exception 'Published cosmetic artwork and title text are immutable' using errcode = '22023'; end if;
    return new;
  end if;

  if manifest is null or new.included or
     new.id !~ '^custom-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' or
     exists (select 1 from ecosort_private.eco_ownership where item_id = new.id)
  then raise exception 'Versioned cosmetic artwork requires a custom draft' using errcode = '22023'; end if;

  if new.status <> 'draft' then
    if tg_op <> 'UPDATE' or new.status <> 'published' or not new.available or
       new.price is null or manifest is distinct from previous or
       new.name is distinct from old.name or new.price is distinct from old.price or
       new.min_level is distinct from old.min_level or
       new.description is distinct from old.description or
       not exists (select 1 from ecosort_private.eco_asset_attestation a
         where a.item_id = old.id and a.draft_revision = old.revision
           and a.manifest = new.asset_manifest and a.reviewed_by = auth.uid())
    then raise exception 'Validate and review the exact saved draft before publishing' using errcode = '22023'; end if;
    return new;
  end if;

  if jsonb_typeof(manifest) is distinct from 'object' or
     jsonb_typeof(manifest->'schema_version') is distinct from 'number' or
     manifest->>'schema_version' is distinct from '1' or
     manifest->>'cosmetic_id' is distinct from new.id or
     manifest->>'category' is distinct from new.category or
     jsonb_typeof(manifest->'asset_revision') is distinct from 'number' or
     coalesce(manifest->>'asset_revision','') !~ '^[1-9][0-9]{0,8}$' or
     (manifest ? 'review_revision' and manifest->'review_revision' is distinct from manifest->'asset_revision') or
     coalesce(manifest->>'validation','unverified') not in ('unverified','browserChecked')
  then raise exception 'Invalid cosmetic manifest header' using errcode = '22023'; end if;

  mode := manifest->>'mode';
  slots := manifest->'runtime';
  settings := coalesce(manifest->'config','{}'::jsonb);
  if not coalesce(case new.category
      when 'catcherBinSkin' then mode in ('binsFull','binsSingle')
      when 'catcherBackground' then mode = 'catcherScenery'
      when 'mazeTheme' then mode = 'mazeScenery'
      when 'mascotOutfit' then mode in ('mascotSprite','mascotOverlay')
      when 'playerAvatar' then mode = 'portrait'
      when 'avatarBorder' then mode = 'frame'
      when 'profileBanner' then mode = 'banner'
      when 'playerTitle' then mode = 'titleText'
    end, false) or manifest->>'required_capability' is distinct from ('cosmetic.' || mode || '.v1')
    or jsonb_typeof(slots) is distinct from 'object' or jsonb_typeof(settings) is distinct from 'object'
  then raise exception 'Unsupported cosmetic renderer' using errcode = '22023'; end if;

  if settings - array['accent','fallback_id'] <> '{}'::jsonb or
     (mode = 'mazeScenery' and not coalesce(settings->>'accent' ~ '^#[0-9a-fA-F]{6}$',false)) or
     (mode <> 'mazeScenery' and settings ? 'accent') or
     (settings ? 'fallback_id' and
       (mode <> 'binsSingle' or settings->>'fallback_id' is distinct from 'bins-classic'))
  then raise exception 'Unsupported cosmetic renderer settings' using errcode = '22023'; end if;

  expected_slot := case mode
    when 'catcherScenery' then 'scenery' when 'mazeScenery' then 'scenery'
    when 'mascotSprite' then 'sprite' when 'mascotOverlay' then 'overlay'
    when 'portrait' then 'portrait' when 'frame' then 'frame' when 'banner' then 'banner'
  end;
  if mode in ('binsSingle','binsFull') then
    if slots - array['green','blue','amber','red'] <> '{}'::jsonb or
       (select count(*) from jsonb_object_keys(slots)) <> (case when mode = 'binsSingle' then 1 else 4 end)
    then raise exception 'Unsupported bin asset slots' using errcode = '22023'; end if;
  elsif mode = 'titleText' then
    if slots <> '{}'::jsonb then raise exception 'Player titles use text at runtime' using errcode = '22023'; end if;
  elsif not (slots ? expected_slot) or slots - expected_slot <> '{}'::jsonb then
    raise exception 'Unsupported cosmetic asset slots' using errcode = '22023';
  end if;

  if previous is not null then
    if (previous - array['asset_revision','review_revision','validation'])
        is distinct from (manifest - array['asset_revision','review_revision','validation'])
    then
      if (manifest->>'asset_revision')::integer <= (previous->>'asset_revision')::integer or manifest ? 'review_revision'
      then raise exception 'Artwork changes require a new asset revision and review' using errcode = '22023'; end if;
    elsif (manifest->>'asset_revision')::integer < (previous->>'asset_revision')::integer then
      raise exception 'Asset revisions cannot go backwards' using errcode = '22023';
    end if;
    select coalesce(array_agg(value->>'path'),array[]::text[]) into old_paths
      from jsonb_each(previous->'runtime')
      where value->>'path' is not null;
    if previous#>>'{thumbnail,path}' is not null then
      old_paths := array_append(old_paths, previous#>>'{thumbnail,path}');
    end if;
  end if;

  for item_asset, is_runtime in
    select value, true from jsonb_each(slots)
    union all select manifest->'thumbnail', false where manifest ? 'thumbnail'
  loop
    object_path := item_asset->>'path';
    select o.metadata into object_metadata from storage.objects o
      where o.bucket_id = 'eco-shop-art' and o.name = object_path
        and (split_part(o.name,'/',1) = auth.uid()::text or o.name = any(old_paths));
    if jsonb_typeof(item_asset) is distinct from 'object' or
       not coalesce(object_path ~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}[.](png|jpg|webp)$',false) or
       coalesce(object_metadata->>'size','') !~ '^[0-9]{1,7}$' or
       object_metadata->>'mimetype' is distinct from (case
         when object_path like '%.png' then 'image/png'
         when object_path like '%.jpg' then 'image/jpeg'
         else 'image/webp' end) or
       (item_asset ? 'mime_type' and item_asset->>'mime_type' is distinct from object_metadata->>'mimetype') or
       (item_asset ? 'byte_size' and item_asset->>'byte_size' is distinct from object_metadata->>'size') or
       (is_runtime and mode in ('binsSingle','binsFull','mascotSprite','mascotOverlay','frame') and object_path like '%.jpg')
    then raise exception 'Upload each referenced asset to Shop Storage' using errcode = '22023'; end if;
    if (object_metadata->>'size')::integer not between 1 and 3145728 then
      raise exception 'Cosmetic assets must be up to 3 MiB' using errcode = '22023';
    end if;
    if is_runtime and mode = 'mascotOverlay'
       and (item_asset#>'{processed,width}' is distinct from '980'::jsonb
         or item_asset#>'{processed,height}' is distinct from '1220'::jsonb)
    then raise exception 'Mascot overlays require the 980 by 1220 canvas' using errcode = '22023'; end if;
  end loop;

  return new;
end;
$$;

create function public.ecosort_eco_admin_validation_candidate(cosmetic_id text, expected_revision integer)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare candidate ecosort_private.eco_catalog%rowtype;
begin
  perform ecosort_private.require_player_admin();
  select * into candidate from ecosort_private.eco_catalog
    where id = cosmetic_id and revision = expected_revision and status = 'draft' and asset_manifest is not null;
  if not found then raise exception 'The saved draft changed. Reopen it and retry.' using errcode = '40001'; end if;
  if candidate.category = 'playerTitle' and
     (char_length(candidate.name) > 36 or candidate.name ~ '[[:cntrl:]]') then
    raise exception 'Use a single-line player title of up to 36 characters' using errcode = '22023';
  end if;
  return jsonb_build_object('manifest', candidate.asset_manifest, 'reviewer', auth.uid());
end;
$$;

create function public.ecosort_eco_record_asset_validation(
  cosmetic_id text, expected_revision integer, checked_manifest jsonb, reviewer uuid
) returns void language plpgsql security definer set search_path = '' as $$
begin
  perform 1 from ecosort_private.eco_catalog c
    where id = cosmetic_id and revision = expected_revision and status = 'draft' and asset_manifest = checked_manifest
    for update;
  if not found then raise exception 'The saved artwork changed during validation' using errcode = '40001'; end if;
  insert into ecosort_private.eco_asset_attestation (item_id, draft_revision, manifest, reviewed_by)
  values (cosmetic_id, expected_revision, checked_manifest, reviewer)
  on conflict (item_id) do update set draft_revision = excluded.draft_revision,
    manifest = excluded.manifest, reviewed_by = excluded.reviewed_by, validated_at = now();
end;
$$;

create function public.ecosort_eco_admin_publish_manifest(cosmetic_id text, expected_revision integer)
returns integer language plpgsql security definer set search_path = '' as $$
declare saved integer;
begin
  perform ecosort_private.require_player_admin();
  update ecosort_private.eco_catalog
    set status = 'published', available = true, revision = revision + 1
    where id = cosmetic_id and revision = expected_revision and status = 'draft' and asset_manifest is not null
    returning revision into saved;
  if not found then raise exception 'The saved draft changed. Reopen it and retry.' using errcode = '40001'; end if;
  return saved;
end;
$$;

revoke all on function public.ecosort_eco_admin_validation_candidate(text,integer),
  public.ecosort_eco_record_asset_validation(text,integer,jsonb,uuid),
  public.ecosort_eco_admin_publish_manifest(text,integer) from public, anon, authenticated;
grant execute on function public.ecosort_eco_record_asset_validation(text,integer,jsonb,uuid) to service_role;
grant execute on function public.ecosort_eco_admin_validation_candidate(text,integer),
  public.ecosort_eco_admin_publish_manifest(text,integer) to authenticated;

create function public.ecosort_eco_admin_manage_manifest(cosmetic_id text, expected_revision integer, offer jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare saved integer;
begin
  perform ecosort_private.require_player_admin();
  if coalesce(offer->>'status','') not in ('published','retired') then
    raise exception 'Choose Published or Retired' using errcode = '22023';
  end if;
  update ecosort_private.eco_catalog
    set name = btrim(offer->>'name'), description = coalesce(offer->>'description',''),
      price = (offer->>'price')::integer, min_level = (offer->>'min_level')::integer,
      status = offer->>'status', available = offer->>'status' = 'published' and
        coalesce((offer->>'available')::boolean,false), revision = revision + 1
    where id = cosmetic_id and revision = expected_revision
      and status in ('published','retired') and asset_manifest is not null
    returning revision into saved;
  if not found then raise exception 'The offer changed. Reopen it and retry.' using errcode = '40001'; end if;
  return saved;
end;
$$;
revoke all on function public.ecosort_eco_admin_manage_manifest(text,integer,jsonb) from public, anon;
grant execute on function public.ecosort_eco_admin_manage_manifest(text,integer,jsonb) to authenticated;

-- Move the existing atomic wallet implementation behind both API versions.
alter function public.ecosort_eco_state(uuid) set schema ecosort_private;
revoke all on function ecosort_private.ecosort_eco_state(uuid),
  ecosort_private.ecosort_eco_buy(uuid,text,integer) from public, anon, authenticated;

create function ecosort_private.eco_catalog_for_client(snapshot jsonb, capabilities text[])
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_set(snapshot, '{catalog}', coalesce((
    select jsonb_agg(row order by row->>'id') from jsonb_array_elements(snapshot->'catalog') r(row)
    where row->>'asset_manifest' is null or row#>>'{asset_manifest,required_capability}' = any(capabilities)
      or (snapshot->'owned') ? (row->>'id')
  ), '[]'::jsonb));
$$;
revoke all on function ecosort_private.eco_catalog_for_client(jsonb,text[]) from public, anon, authenticated;

create function public.ecosort_eco_state(expected_player uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select ecosort_private.eco_catalog_for_client(
    ecosort_private.ecosort_eco_state(expected_player), array[]::text[]);
$$;

create function public.ecosort_eco_state_v2(expected_player uuid, capabilities text[])
returns jsonb language sql stable security definer set search_path = '' as $$
  select ecosort_private.eco_catalog_for_client(
    ecosort_private.ecosort_eco_state(expected_player), capabilities);
$$;

create function public.ecosort_eco_buy_v2(
  expected_player uuid, cosmetic_id text, expected_price integer, capabilities text[]
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare manifest jsonb;
begin
  perform ecosort_private.require_eco_player(expected_player);
  perform ecosort_private.require_operations_open();
  -- Use the wallet then offer lock order of the original purchase RPC.
  perform ecosort_private.eco_lock(expected_player);
  select c.asset_manifest into manifest from ecosort_private.eco_catalog c where c.id = cosmetic_id for share;
  if manifest is not null and not coalesce((manifest->>'required_capability') = any(capabilities),false) then
    return jsonb_build_object('status','unavailable');
  end if;
  return ecosort_private.ecosort_eco_buy(expected_player,cosmetic_id,expected_price);
end;
$$;

create or replace function public.ecosort_eco_buy(expected_player uuid, cosmetic_id text, expected_price integer)
returns jsonb language sql security definer set search_path = '' as $$
  select public.ecosort_eco_buy_v2(expected_player, cosmetic_id, expected_price, array[]::text[]);
$$;

revoke all on function public.ecosort_eco_state(uuid), public.ecosort_eco_state_v2(uuid,text[]),
  public.ecosort_eco_buy(uuid,text,integer), public.ecosort_eco_buy_v2(uuid,text,integer,text[]) from public, anon;
grant execute on function public.ecosort_eco_state(uuid), public.ecosort_eco_state_v2(uuid,text[]),
  public.ecosort_eco_buy(uuid,text,integer), public.ecosort_eco_buy_v2(uuid,text,integer,text[]) to authenticated;

commit;
