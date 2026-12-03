begin;

-- Retain the existing specimen/article contract and centralize category publication.
alter function public.ecosort_archive_publish_content(text,text,jsonb,integer)
  set schema ecosort_private;
revoke all on function ecosort_private.ecosort_archive_publish_content(text,text,jsonb,integer)
  from public, anon, authenticated;

create function public.ecosort_archive_publish_content(
  entry_kind text, entry_id text, entry_content jsonb, expected_revision integer
) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  current_row ecosort_private.archive_content%rowtype;
  field record;
  path text;
  saved integer;
begin
  if entry_kind is distinct from 'classification' then
    return ecosort_private.ecosort_archive_publish_content(
      entry_kind, entry_id, entry_content, expected_revision);
  end if;
  perform ecosort_private.require_player_admin();
  if entry_id is null or entry_id not in ('biodegradable','recyclable','residual','special')
     or jsonb_typeof(entry_content) is distinct from 'object' then
    raise exception 'Invalid official category' using errcode = '22023';
  end if;
  select * into current_row from ecosort_private.archive_content
    where kind = 'classification' and id = entry_id for update;
  if current_row.revision is distinct from expected_revision then
    raise exception 'Refresh the Eco Archive entry before publishing again' using errcode = '40001';
  end if;
  -- Older Admin clients can continue editing text after artwork is published.
  if not (entry_content ? 'artwork' or entry_content ? 'thumbnail')
     and current_row.content ?& array['artwork','thumbnail'] then
    entry_content := jsonb_build_object(
      'artwork', current_row.content->'artwork',
      'thumbnail', current_row.content->'thumbnail') || entry_content;
  end if;
  for field in select key, value from jsonb_each(entry_content) loop
    if field.key not in ('description','examples','nonexamples','guidance','safety','sources',
       'preparation','artwork','thumbnail')
       or jsonb_typeof(field.value) is distinct from 'string'
       or char_length(btrim(field.value #>> '{}')) not between 1 and 2000 then
      raise exception 'Invalid category guidance field' using errcode = '22023';
    end if;
    if field.key in ('artwork','thumbnail') then
      path := field.value #>> '{}';
      if path !~ '^[0-9a-f-]{36}/[0-9a-f-]{36}[.](png|jpg|webp)$'
         or not exists (select 1 from storage.objects o
           where o.bucket_id = 'waste-catalog-images' and o.name = path
           and o.metadata->>'mimetype' = case
             when path like '%.jpg' then 'image/jpeg'
             when path like '%.png' then 'image/png' else 'image/webp' end
           and coalesce((o.metadata->>'size')::numeric, 0) between 1 and 3145728) then
        raise exception 'Category artwork must reference a validated catalog upload' using errcode = '22023';
      end if;
    end if;
  end loop;
  if (entry_content ? 'artwork') <> (entry_content ? 'thumbnail') then
    raise exception 'Publish display artwork and thumbnail together' using errcode = '22023';
  end if;
  if expected_revision is null then
    insert into ecosort_private.archive_content(kind,id,content)
      values ('classification',entry_id,entry_content)
      on conflict do nothing returning revision into saved;
  else
    update ecosort_private.archive_content set content = entry_content, revision = revision + 1
      where kind = 'classification' and id = entry_id and revision = expected_revision
      returning revision into saved;
  end if;
  if saved is null then
    raise exception 'Refresh the Eco Archive entry before publishing again' using errcode = '40001';
  end if;
  return saved;
end;
$$;
revoke all on function public.ecosort_archive_publish_content(text,text,jsonb,integer)
  from public, anon, authenticated;
grant execute on function public.ecosort_archive_publish_content(text,text,jsonb,integer)
  to authenticated;

commit;
