begin;

alter table ecosort_private.eco_catalog
  add column equipment_art jsonb not null default '{}'::jsonb;

create function ecosort_private.check_custom_shop_item()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  asset_key text;
  asset_path text;
  upload_metadata jsonb;
begin
  if new.id !~ '^custom-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' or
     new.category not in ('playerAvatar','avatarBorder','profileBanner','playerTitle',
       'catcherBinSkin','catcherBackground','mazeTheme','mascotOutfit') or
     new.included or new.reward_level is not null or new.price is null or new.art is null
  then
    raise exception 'Invalid custom Shop item' using errcode = '22023';
  end if;

  if new.category = 'mazeTheme' then
    if not coalesce(new.equipment_art->>'accent' ~ '^#[0-9A-Fa-f]{6}$', false)
       or new.equipment_art - 'accent' <> '{}'::jsonb
    then raise exception 'Choose a maze accent color' using errcode = '22023'; end if;
  elsif new.category = 'catcherBinSkin' then
    if jsonb_typeof(new.equipment_art) <> 'object' or
       new.equipment_art - array['green','blue','amber','red'] <> '{}'::jsonb
    then raise exception 'Upload the four category bin images' using errcode = '22023'; end if;
    foreach asset_key in array array['green','blue','amber','red'] loop
      asset_path := new.equipment_art->>asset_key;
      if not coalesce(asset_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](png|jpg|webp)$', false) then
        raise exception 'Upload a Shop image for each bin' using errcode = '22023';
      end if;
      if tg_op = 'UPDATE' and asset_path is not distinct from old.equipment_art->>asset_key then
        continue;
      end if;
      select o.metadata into upload_metadata from storage.objects o
        where o.bucket_id = 'eco-shop-art' and o.name = asset_path
          and split_part(o.name, '/', 1) = auth.uid()::text;
      if coalesce(upload_metadata->>'size', '') !~ '^[0-9]{1,7}$' or
         (upload_metadata->>'mimetype') is distinct from (case
           when asset_path like '%.png' then 'image/png'
           when asset_path like '%.jpg' then 'image/jpeg'
           else 'image/webp' end)
      then raise exception 'Upload a supported Shop image for each bin' using errcode = '22023'; end if;
      if (upload_metadata->>'size')::integer not between 1 and 3145728 then
        raise exception 'Bin images must be up to 3 MB' using errcode = '22023';
      end if;
    end loop;
  elsif new.equipment_art <> '{}'::jsonb then
    raise exception 'Invalid equipment artwork' using errcode = '22023';
  end if;
  return new;
end;
$$;

revoke all on function ecosort_private.check_custom_shop_item() from public, anon, authenticated;

create trigger eco_catalog_custom_item
before insert or update on ecosort_private.eco_catalog
for each row when (new.id like 'custom-%')
execute function ecosort_private.check_custom_shop_item();

create function public.ecosort_eco_admin_custom_item(
  item_key uuid, expected_revision integer, offer jsonb
) returns integer language plpgsql security definer set search_path = '' as $$
declare
  item_id text := 'custom-' || item_key::text;
  saved integer;
  existing ecosort_private.eco_catalog%rowtype;
begin
  perform ecosort_private.require_player_admin();
  if item_key is null or expected_revision is null or expected_revision < 0
     or offer is null or jsonb_typeof(offer) <> 'object' then
    raise exception 'Invalid custom Shop item' using errcode = '22023';
  end if;

  if expected_revision = 0 then
    insert into ecosort_private.eco_catalog
      (id, category, name, description, art, equipment_art, price, available, status, min_level)
    values (item_id, offer->>'category', btrim(offer->>'name'),
      coalesce(offer->>'description',''), offer->>'art', coalesce(offer->'equipment_art','{}'),
      (offer->>'price')::integer, (offer->>'available')::boolean,
      offer->>'status', (offer->>'min_level')::integer)
    on conflict (id) do nothing returning revision into saved;
  else
    update ecosort_private.eco_catalog
    set name = btrim(offer->>'name'), description = coalesce(offer->>'description',''),
      art = offer->>'art', equipment_art = coalesce(offer->'equipment_art','{}'),
      price = (offer->>'price')::integer, available = (offer->>'available')::boolean,
      status = offer->>'status', min_level = (offer->>'min_level')::integer,
      revision = revision + 1
    where id = item_id and revision = expected_revision and category = offer->>'category'
    returning revision into saved;
  end if;
  if saved is not null then return saved; end if;

  -- A retry can arrive after the server committed but before the client received the response.
  select * into existing from ecosort_private.eco_catalog where id = item_id;
  if existing.revision = expected_revision + 1 and
     (existing.category, existing.name, existing.description, existing.art,
      existing.equipment_art, existing.price, existing.available, existing.status, existing.min_level)
     is not distinct from
     (offer->>'category', btrim(offer->>'name'), coalesce(offer->>'description',''), offer->>'art',
      coalesce(offer->'equipment_art','{}'), (offer->>'price')::integer,
      (offer->>'available')::boolean, offer->>'status', (offer->>'min_level')::integer)
  then return existing.revision; end if;
  raise exception 'Refresh the Shop item before saving' using errcode = '40001';
end;
$$;

revoke all on function public.ecosort_eco_admin_custom_item(uuid,integer,jsonb) from public, anon;
grant execute on function public.ecosort_eco_admin_custom_item(uuid,integer,jsonb) to authenticated;

commit;
