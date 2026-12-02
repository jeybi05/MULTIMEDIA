begin;

alter table ecosort_private.eco_catalog add column asset_manifest jsonb;

create function ecosort_private.check_cosmetic_asset_manifest()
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

  -- The legacy read/buy RPCs do not negotiate client capabilities.
  -- Keep versioned candidates off sale until an atomic publishing gate exists.
  if manifest is null or new.status <> 'draft' or new.included or
     new.id !~ '^custom-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' or
     exists (select 1 from ecosort_private.eco_ownership where item_id = new.id)
  then raise exception 'Versioned cosmetic assets are restricted to unowned custom drafts' using errcode = '22023'; end if;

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

revoke all on function ecosort_private.check_cosmetic_asset_manifest() from public, anon, authenticated;
create trigger eco_catalog_asset_manifest before insert or update on ecosort_private.eco_catalog
for each row execute function ecosort_private.check_cosmetic_asset_manifest();

-- Complete versioned drafts use their own renderer slots. Existing legacy
-- rows keep the original artwork and equipment validation.
drop trigger eco_catalog_custom_item on ecosort_private.eco_catalog;
create trigger eco_catalog_custom_item before insert or update on ecosort_private.eco_catalog
for each row when (new.asset_manifest is null and new.id like 'custom-%')
execute function ecosort_private.check_custom_shop_item();

drop trigger eco_catalog_shop_artwork on ecosort_private.eco_catalog;
create trigger eco_catalog_shop_artwork before insert or update on ecosort_private.eco_catalog
for each row when (new.asset_manifest is null)
execute function ecosort_private.check_eco_shop_artwork();

create function public.ecosort_eco_admin_save_asset_manifest(
  cosmetic_id text, expected_revision integer, manifest jsonb
) returns integer language plpgsql security definer set search_path = '' as $$
declare saved integer;
begin
  perform ecosort_private.require_player_admin();
  if manifest is null or jsonb_typeof(manifest) <> 'object' then
    raise exception 'A cosmetic asset manifest is required' using errcode = '22023';
  end if;
  update ecosort_private.eco_catalog
    set asset_manifest = manifest, revision = revision + 1
    where id = cosmetic_id and revision = expected_revision and status = 'draft'
    returning revision into saved;
  if saved is null then
    raise exception 'Refresh the custom draft before saving' using errcode = '40001';
  end if;
  return saved;
end;
$$;

revoke all on function public.ecosort_eco_admin_save_asset_manifest(text,integer,jsonb) from public, anon;
grant execute on function public.ecosort_eco_admin_save_asset_manifest(text,integer,jsonb) to authenticated;

create function public.ecosort_eco_admin_save_asset_manifest(
  cosmetic_id text, expected_revision integer, manifest jsonb, draft jsonb
) returns integer language plpgsql security definer set search_path = '' as $$
declare
  saved integer;
  stored ecosort_private.eco_catalog%rowtype;
  draft_name text := btrim(draft->>'name');
  draft_description text := coalesce(draft->>'description','');
  draft_price integer;
  draft_level integer;
begin
  perform ecosort_private.require_player_admin();
  if cosmetic_id is null or expected_revision is null or expected_revision < 0 or
     jsonb_typeof(manifest) is distinct from 'object' or jsonb_typeof(draft) is distinct from 'object' or
     draft - array['name','description','price','min_level'] <> '{}'::jsonb or
     not coalesce(char_length(draft_name) between 1 and 120, false) or char_length(draft_description) > 1500 or
     (draft->>'price' is not null and not coalesce(draft->>'price' ~ '^[1-9][0-9]{0,5}$',false)) or
     not coalesce(draft->>'min_level' ~ '^[1-9][0-9]{0,2}$',false)
  then raise exception 'Invalid cosmetic draft' using errcode = '22023'; end if;
  draft_price := (draft->>'price')::integer;
  draft_level := (draft->>'min_level')::integer;
  if draft_price > 100000 or draft_level > 100 then
    raise exception 'Draft price or level is out of range' using errcode = '22023';
  end if;

  if expected_revision = 0 then
    insert into ecosort_private.eco_catalog
      (id, category, name, description, price, min_level, status, available, asset_manifest)
    values (cosmetic_id, manifest->>'category', draft_name, draft_description,
      draft_price, draft_level, 'draft', false, manifest)
    on conflict (id) do nothing returning revision into saved;
  else
    update ecosort_private.eco_catalog
      set name = draft_name, description = draft_description, price = draft_price, min_level = draft_level,
          available = false, asset_manifest = manifest, revision = revision + 1
      where id = cosmetic_id and revision = expected_revision and status = 'draft'
        and category = manifest->>'category'
      returning revision into saved;
  end if;
  if saved is not null then return saved; end if;

  select * into stored from ecosort_private.eco_catalog where id = cosmetic_id;
  if stored.revision = expected_revision + 1 and stored.status = 'draft' and not stored.available and
     stored.asset_manifest = manifest and
     (stored.name, stored.description, stored.price, stored.min_level)
       is not distinct from (draft_name, draft_description, draft_price, draft_level)
  then return stored.revision; end if;
  raise exception 'Refresh the custom draft before saving' using errcode = '40001';
end;
$$;

revoke all on function public.ecosort_eco_admin_save_asset_manifest(text,integer,jsonb,jsonb) from public, anon;
grant execute on function public.ecosort_eco_admin_save_asset_manifest(text,integer,jsonb,jsonb) to authenticated;

commit;
