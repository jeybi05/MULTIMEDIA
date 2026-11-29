begin;

alter table ecosort_private.archive_guidance
  add column content jsonb not null default '{}'::jsonb;

create table ecosort_private.archive_content (
  kind text not null check (kind in ('classification', 'article')),
  id text not null check (id ~ '^[a-z0-9][a-z0-9_-]{0,63}$'),
  content jsonb not null,
  revision integer not null default 1 check (revision > 0),
  primary key (kind, id)
);
alter table ecosort_private.archive_content enable row level security;
revoke all on ecosort_private.archive_content from public, anon, authenticated;

create function public.ecosort_archive_content() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'specimens', coalesce((
      select jsonb_object_agg(specimen_id, content || jsonb_build_object(
        'guidance', guidance, 'revision', revision
      )) from ecosort_private.archive_guidance
    ), '{}'::jsonb),
    'classifications', coalesce((
      select jsonb_object_agg(id, content || jsonb_build_object('revision', revision))
      from ecosort_private.archive_content where kind = 'classification'
    ), '{}'::jsonb),
    'articles', coalesce((
      select jsonb_object_agg(id, content || jsonb_build_object('revision', revision))
      from ecosort_private.archive_content where kind = 'article'
    ), '{}'::jsonb)
  );
$$;

create function public.ecosort_archive_publish_content(
  entry_kind text, entry_id text, entry_content jsonb, expected_revision integer
) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  allowed_fields text[];
  field record;
  saved integer;
begin
  perform ecosort_private.require_quiz_admin();
  allowed_fields := case entry_kind
    when 'specimen' then array['description', 'image', 'guidance', 'safety', 'sources']
    when 'classification' then array['description', 'examples', 'nonexamples', 'guidance', 'safety', 'sources']
    when 'article' then array['title', 'body', 'sources']
  end;
  if allowed_fields is null or entry_id is null
    or entry_id !~ '^[a-z0-9][a-z0-9_-]{0,63}$'
    or (entry_kind = 'classification' and entry_id not in ('biodegradable', 'recyclable', 'residual', 'special'))
    or jsonb_typeof(entry_content) is distinct from 'object' then
    raise exception 'Invalid Eco Archive entry' using errcode = '22023';
  end if;
  for field in select key, value from jsonb_each(entry_content) loop
    if not (field.key = any(allowed_fields)) or jsonb_typeof(field.value) <> 'string'
      or char_length(btrim(field.value #>> '{}')) not between 1 and (
        case field.key when 'body' then 12000 when 'title' then 160 else 2000 end
      ) then
      raise exception 'Invalid Eco Archive field' using errcode = '22023';
    end if;
  end loop;
  if entry_kind = 'specimen' then
    if not (entry_content ? 'guidance') or (
      entry_content ? 'image'
      and entry_content->>'image' !~ '^https://[a-zA-Z0-9.-]+(:[0-9]+)?/[^[:space:]]+$'
    ) then
      raise exception 'Provide disposal guidance and a valid HTTPS image URL when using custom artwork' using errcode = '22023';
    end if;
    saved := public.ecosort_archive_publish_guidance(
      entry_id, entry_content->>'guidance', expected_revision
    );
    update ecosort_private.archive_guidance
    set content = entry_content - 'guidance'
    where specimen_id = entry_id;
    return saved;
  end if;

  if entry_kind = 'article' and not (entry_content ?& array['title', 'body']) then
    raise exception 'An article requires a title and body' using errcode = '22023';
  end if;
  if expected_revision is null then
    insert into ecosort_private.archive_content (kind, id, content)
    values (entry_kind, entry_id, entry_content)
    on conflict do nothing returning revision into saved;
  else
    update ecosort_private.archive_content
    set content = entry_content, revision = revision + 1
    where kind = entry_kind and id = entry_id and revision = expected_revision
    returning revision into saved;
  end if;
  if saved is null then
    raise exception 'Refresh the Eco Archive entry before publishing again' using errcode = '40001';
  end if;
  return saved;
end;
$$;

revoke all on function public.ecosort_archive_content() from public, anon, authenticated;
grant execute on function public.ecosort_archive_content() to anon, authenticated;
revoke all on function public.ecosort_archive_publish_content(text, text, jsonb, integer) from public, anon, authenticated;
grant execute on function public.ecosort_archive_publish_content(text, text, jsonb, integer) to authenticated;

commit;
