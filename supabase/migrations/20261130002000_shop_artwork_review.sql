begin;

create or replace function ecosort_private.check_custom_shop_item()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  assets jsonb;
  asset_key text;
  asset_path text;
  upload_metadata jsonb;
  changes_artwork boolean;
begin
  if new.id !~ '^custom-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' or
     new.category not in ('playerAvatar','avatarBorder','profileBanner','playerTitle',
       'catcherBinSkin','catcherBackground','mazeTheme','mascotOutfit') or
     new.included or new.reward_level is not null or new.price is null or new.art is null
     or jsonb_typeof(new.equipment_art) is distinct from 'object'
  then raise exception 'Invalid custom Shop item' using errcode = '22023'; end if;

  assets := new.equipment_art - 'reviewed';
  changes_artwork := tg_op = 'INSERT';
  if tg_op = 'UPDATE' then
    changes_artwork := new.art is distinct from old.art
      or assets is distinct from (old.equipment_art - 'reviewed')
      or (new.status = 'published' and old.status <> 'published')
      or (new.status = 'published' and new.available and not old.available);
  end if;
  if new.status = 'published' and changes_artwork
     and new.equipment_art->'reviewed' is distinct from 'true'::jsonb
  then raise exception 'Review the in-game preview before publishing' using errcode = '22023'; end if;

  if new.category in ('avatarBorder','mascotOutfit') and changes_artwork
     and new.art not like '%.png'
  then raise exception 'Upload a PNG for the frame or mascot' using errcode = '22023'; end if;

  if new.category = 'mazeTheme' then
    if not coalesce(assets->>'accent' ~ '^#[0-9A-Fa-f]{6}$', false)
       or assets - 'accent' <> '{}'::jsonb
    then raise exception 'Choose a maze accent color' using errcode = '22023'; end if;
  elsif new.category = 'mascotOutfit' then
    if assets - 'mascot_mode' <> '{}'::jsonb or
       (assets = '{}'::jsonb and changes_artwork) or
       (assets <> '{}'::jsonb and not coalesce(assets->>'mascot_mode' in ('overlay','sprite'),false))
    then raise exception 'Choose a mascot artwork type' using errcode = '22023'; end if;
  elsif new.category = 'catcherBinSkin' then
    if assets - array['green','blue','amber','red'] <> '{}'::jsonb
       or (select count(*) from jsonb_object_keys(assets)) not in (1,4)
    then raise exception 'Choose one bin or upload a full set of four' using errcode = '22023'; end if;
    if (select count(*) from jsonb_object_keys(assets)) = 1
       and not exists (select 1 from jsonb_each_text(assets) where value = new.art)
    then raise exception 'Use the selected bin image as its Shop cover' using errcode = '22023'; end if;
    for asset_key, asset_path in select key,value from jsonb_each_text(assets) loop
      if not coalesce(asset_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](png|jpg|webp)$', false)
      then raise exception 'Upload a Shop image for each selected bin' using errcode = '22023'; end if;
      if tg_op = 'UPDATE' and asset_path is not distinct from old.equipment_art->>asset_key then
        continue;
      end if;
      select o.metadata into upload_metadata from storage.objects o
        where o.bucket_id = 'eco-shop-art' and o.name = asset_path
          and split_part(o.name, '/', 1) = auth.uid()::text;
      if asset_path not like '%.png' or upload_metadata->>'mimetype' is distinct from 'image/png'
         or coalesce(upload_metadata->>'size', '') !~ '^[0-9]{1,7}$'
      then raise exception 'Upload a PNG for each selected bin' using errcode = '22023'; end if;
      if (upload_metadata->>'size')::integer not between 1 and 3145728 then
        raise exception 'Bin images must be up to 3 MB' using errcode = '22023';
      end if;
    end loop;
  elsif assets <> '{}'::jsonb then
    raise exception 'Invalid equipment artwork' using errcode = '22023';
  end if;
  return new;
end;
$$;

commit;
