begin;

create table ecosort_private.archive_guidance (
  specimen_id text primary key check (specimen_id ~ '^[a-z0-9][a-z0-9_-]{0,63}$'),
  guidance text not null check (char_length(btrim(guidance)) between 1 and 2000),
  revision integer not null default 1 check (revision > 0)
);
alter table ecosort_private.archive_guidance enable row level security;
revoke all on ecosort_private.archive_guidance from public, anon, authenticated;

-- The public feed contains only published educational guidance and stable IDs.
create function public.ecosort_archive_guidance() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_object_agg(specimen_id, jsonb_build_object(
    'guidance', guidance, 'revision', revision
  )), '{}'::jsonb) from ecosort_private.archive_guidance;
$$;

create function public.ecosort_archive_publish_guidance(
  item_id text, disposal_guidance text, expected_revision integer
) returns integer
language plpgsql security definer set search_path = '' as $$
declare saved integer;
begin
  perform ecosort_private.require_quiz_admin();
  if expected_revision is null then
    insert into ecosort_private.archive_guidance (specimen_id, guidance)
    values (item_id, btrim(disposal_guidance))
    on conflict do nothing returning revision into saved;
  else
    update ecosort_private.archive_guidance
    set guidance = btrim(disposal_guidance), revision = revision + 1
    where specimen_id = item_id and revision = expected_revision returning revision into saved;
  end if;
  if saved is null then
    raise exception 'Refresh the specimen before publishing again' using errcode = '40001';
  end if;
  return saved;
end;
$$;

revoke all on function public.ecosort_archive_guidance() from public, anon, authenticated;
grant execute on function public.ecosort_archive_guidance() to anon, authenticated;
revoke all on function public.ecosort_archive_publish_guidance(text, text, integer) from public, anon, authenticated;
grant execute on function public.ecosort_archive_publish_guidance(text, text, integer) to authenticated;

commit;
