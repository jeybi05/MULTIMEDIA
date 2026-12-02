begin;

create function ecosort_private.check_eco_shop_artwork()
returns trigger language plpgsql security definer set search_path = '' as $$
declare
  needs_artwork boolean;
  check_upload boolean;
  upload_metadata jsonb;
begin
  if tg_op = 'INSERT' then
    needs_artwork := not new.included;
    check_upload := new.art is not null;
  else
    needs_artwork := old.art is not null or (new.included and not old.included)
      or (not new.included and (
      (old.price is null and (
        new.price is not null or
        (new.status = 'draft' and old.status <> 'draft')
      )) or
      (new.price is not null and new.status = 'published' and (
        old.status <> 'published' or (new.available and not old.available)
      ))
    ));
    check_upload := new.art is distinct from old.art;
  end if;

  if new.art is null then
    if needs_artwork then
      raise exception 'Upload a Shop image before saving this offer' using errcode = '22023';
    end if;
    return new;
  end if;

  if check_upload then
    select o.metadata into upload_metadata from storage.objects o
    where o.bucket_id = 'eco-shop-art' and o.name = new.art
      and split_part(o.name, '/', 1) = auth.uid()::text;

    if coalesce(upload_metadata->>'size', '') !~ '^[0-9]{1,7}$' or
      coalesce((upload_metadata->>'mimetype') = case
        when new.art like '%.png' then 'image/png'
        when new.art like '%.jpg' then 'image/jpeg'
        when new.art like '%.webp' then 'image/webp'
      end, false) is false
    then
      raise exception 'Upload a supported Shop image before saving this offer' using errcode = '22023';
    end if;

    if (upload_metadata->>'size')::integer not between 1 and 3145728 then
      raise exception 'Shop images must be up to 3 MB' using errcode = '22023';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function ecosort_private.check_eco_shop_artwork() from public, anon, authenticated;

create trigger eco_catalog_shop_artwork
before insert or update on ecosort_private.eco_catalog
for each row execute function ecosort_private.check_eco_shop_artwork();

commit;
