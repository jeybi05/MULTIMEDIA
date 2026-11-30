begin;

create table ecosort_private.content_media (
  path text primary key,
  label text not null,
  mime text not null,
  size_bytes integer not null,
  uploaded_at timestamptz not null default now(),
  uploaded_by uuid not null,
  archived boolean not null default false
);

create table ecosort_private.content_entries (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('website','download','announcement')),
  revision integer not null default 0,
  draft jsonb,
  published jsonb,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  updated_by uuid,
  starts_at timestamptz,
  expires_at timestamptz,
  published_media text references ecosort_private.content_media(path)
);
create unique index content_singleton on ecosort_private.content_entries(kind)
  where kind in ('website','download');
create index content_active_announcements on ecosort_private.content_entries(starts_at,expires_at)
  where kind='announcement' and published is not null;
create index content_published_media on ecosort_private.content_entries(published_media)
  where published_media is not null;
insert into ecosort_private.content_entries(kind) values ('website'),('download');

create table ecosort_private.content_audit (
  id bigint generated always as identity primary key,
  entry_id uuid references ecosort_private.content_entries(id),
  media_path text references ecosort_private.content_media(path),
  action text not null,
  actor uuid not null,
  recorded_at timestamptz not null default clock_timestamp(),
  before_state jsonb,
  after_state jsonb
);

alter table ecosort_private.content_entries enable row level security;
alter table ecosort_private.content_media enable row level security;
alter table ecosort_private.content_audit enable row level security;
revoke all on ecosort_private.content_entries, ecosort_private.content_media,
  ecosort_private.content_audit from public, anon, authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('ecosort-content-images','ecosort-content-images',false,3145728,
  array['image/jpeg','image/png','image/webp']);

create function ecosort_private.content_active(
  entry ecosort_private.content_entries, channel text, player boolean
) returns boolean language sql stable set search_path = '' as $$
  select entry.kind='announcement' and entry.published is not null and not entry.archived
    and entry.starts_at <= now() and (entry.expires_at is null or entry.expires_at > now())
    and entry.published->>'platform' in (channel,'both')
    and (entry.published->>'audience'='everyone' or (channel='mobile' and player));
$$;

create function ecosort_private.content_is_player()
returns boolean language sql stable set search_path = '' as $$
  select ecosort_private.active_player_session(auth.uid())
    and not exists(select 1 from ecosort_private.admins where user_id=auth.uid());
$$;

create function public.ecosort_content_media_access(object_name text, writing boolean)
returns boolean language sql stable security definer set search_path = '' as $$
  select case
    when ecosort_private.active_player_session(auth.uid())
      and exists(select 1 from ecosort_private.admins where user_id=auth.uid()) then
      not writing or object_name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}[.](png|jpg|webp)$'
    when writing then false
    else exists (
      select 1 from ecosort_private.content_entries e
      where e.published_media=object_name and
        (ecosort_private.content_active(e,'website',false)
          or ecosort_private.content_active(e,'mobile',ecosort_private.content_is_player()))
    ) end;
$$;
create policy ecosort_content_upload on storage.objects for insert to authenticated
  with check (bucket_id='ecosort-content-images' and public.ecosort_content_media_access(name,true));
create policy ecosort_content_read on storage.objects for select to anon, authenticated
  using (bucket_id='ecosort-content-images'
    and storage.allow_any_operation(array['object.get_authenticated_info','object.get_authenticated'])
    and public.ecosort_content_media_access(name,false));

create function ecosort_private.content_text(value text, max_length integer, required boolean default false)
returns text language plpgsql immutable set search_path = '' as $$
declare clean text := nullif(btrim(value, E' \t\r\n'),'');
begin
  if (required and clean is null) or length(clean)>max_length
      or translate(clean,E'\r\n\t','') ~ '[[:cntrl:]<>]' then
    raise exception 'Check required text, length, and plain-text formatting' using errcode='22023';
  end if;
  return clean;
end;
$$;

create function ecosort_private.content_https(value text)
returns text language plpgsql immutable set search_path = '' as $$
declare clean text := ecosort_private.content_text(value,1000);
begin
  if clean is not null and clean !~ '^https://([a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?[.])+[a-zA-Z]{2,63}([/?][a-zA-Z0-9._~:/?&=%+@!$()*;,=-]*)?$' then
    raise exception 'Use an HTTPS URL with a named host and no credentials or fragment' using errcode='22023';
  end if;
  return clean;
end;
$$;

create function ecosort_private.content_validate(kind text, payload jsonb, publishing boolean)
returns jsonb language plpgsql stable set search_path = '' as $$
declare
  platform text;
  audience text;
  notice_type text;
  first_at timestamptz;
  last_at timestamptz;
  priority integer;
  media text;
  email text;
  url text;
  label text;
  version text;
  checksum text;
begin
  if jsonb_typeof(payload) is distinct from 'object' or pg_column_size(payload)>16384 then
    raise exception 'Invalid content data' using errcode='22023';
  end if;
  if kind='announcement' then
    platform := coalesce(payload->>'platform','mobile');
    audience := coalesce(payload->>'audience','everyone');
    notice_type := coalesce(payload->>'type','notice');
    priority := coalesce((payload->>'priority')::int,0);
    first_at := nullif(payload->>'startsAt','')::timestamptz;
    last_at := nullif(payload->>'expiresAt','')::timestamptz;
    media := nullif(payload->>'media','');
    if platform not in ('mobile','website','both') or audience not in ('everyone','players')
        or (audience='players' and platform<>'mobile')
        or notice_type not in ('notice','education','maintenance','release') or priority not between 0 and 100
        or (first_at is not null and not isfinite(first_at)) or (last_at is not null and not isfinite(last_at))
        or (last_at is not null and first_at is not null and last_at<=first_at)
        or (publishing and last_at is not null and last_at<=now()) then
      raise exception 'Check the announcement schedule, target, and priority' using errcode='22023';
    end if;
    if media is not null and not exists (
      select 1 from ecosort_private.content_media m join storage.objects o
        on o.name=m.path and o.bucket_id='ecosort-content-images'
      where m.path=media and not m.archived
    ) then
      raise exception 'Select an available image from Media Library' using errcode='22023';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'title',ecosort_private.content_text(payload->>'title',100,publishing),
      'message',ecosort_private.content_text(payload->>'message',1000,publishing),
      'platform',platform,'audience',audience,'type',notice_type,'priority',priority,
      'startsAt',coalesce(first_at,case when publishing then now() end),'expiresAt',last_at,'media',media));
  elsif kind='website' then
    email := ecosort_private.content_text(payload->>'contactEmail',160);
    label := ecosort_private.content_text(payload->>'linkLabel',50);
    url := ecosort_private.content_https(payload->>'linkUrl');
    if email is not null and email !~ '^[A-Za-z0-9._+%-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)+$' then
      raise exception 'Enter a valid public contact email' using errcode='22023';
    end if;
    if publishing and (label is null) <> (url is null) then
      raise exception 'The public link needs a label and an HTTPS URL' using errcode='22023';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'intro',ecosort_private.content_text(payload->>'intro',200),
      'education',ecosort_private.content_text(payload->>'education',480),
      'contactText',ecosort_private.content_text(payload->>'contactText',260),
      'contactEmail',email,'linkLabel',label,'linkUrl',url));
  elsif kind='download' then
    version := ecosort_private.content_text(payload->>'version',40,publishing);
    url := ecosort_private.content_https(payload->>'url');
    checksum := lower(ecosort_private.content_text(payload->>'sha256',64));
    if checksum is not null and checksum !~ '^[a-f0-9]{64}$' then
      raise exception 'Enter the 64-character APK SHA-256 checksum' using errcode='22023';
    end if;
    if publishing and (url is null or checksum is null
        or payload->'signedApproved' is distinct from 'true'::jsonb) then
      raise exception 'An approved signed APK, its HTTPS URL, and its SHA-256 checksum are required' using errcode='22023';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'version',version,'url',url,'sha256',checksum,
      'signedApproved',payload->'signedApproved' is not distinct from 'true'::jsonb,
      'notes',ecosort_private.content_text(payload->>'notes',1000)));
  end if;
  raise exception 'Unsupported content type' using errcode='22023';
end;
$$;

create function public.ecosort_content_save(
  entry_kind text, entry_id uuid, expected_revision integer, operation text, payload jsonb
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  entry ecosort_private.content_entries;
  previous jsonb;
  clean jsonb;
begin
  perform ecosort_private.require_player_admin();
  if entry_kind is null or entry_kind not in ('website','download','announcement')
      or operation is null or operation not in ('draft','publish','unpublish','archive') then
    raise exception 'Unsupported content operation' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(1818009);
  if entry_kind='announcement' and operation in ('draft','publish') and expected_revision is null then
    insert into ecosort_private.content_entries(id,kind) values(coalesce(entry_id,gen_random_uuid()),entry_kind)
      on conflict(id) do nothing returning * into entry;
    if not found then
      raise exception 'This announcement already exists. Refresh before editing' using errcode='40001';
    end if;
  else
    select * into entry from ecosort_private.content_entries e where e.id=entry_id and e.kind=entry_kind for update;
    if not found or entry.revision is distinct from expected_revision then
      raise exception 'Refresh this entry before editing' using errcode='40001';
    end if;
    previous := to_jsonb(entry);
  end if;
  if entry.archived or (operation='archive' and entry_kind<>'announcement') then
    raise exception 'This entry cannot be changed' using errcode='22023';
  end if;

  if operation in ('draft','publish') then
    clean := ecosort_private.content_validate(entry_kind,payload,operation='publish');
  end if;
  update ecosort_private.content_entries e set
    draft=case operation when 'draft' then clean when 'publish' then null
      else coalesce(e.draft,e.published) end,
    published=case operation when 'publish' then clean when 'draft' then e.published else null end,
    starts_at=case operation when 'publish' then (clean->>'startsAt')::timestamptz when 'draft' then e.starts_at end,
    expires_at=case operation when 'publish' then (clean->>'expiresAt')::timestamptz when 'draft' then e.expires_at end,
    published_media=case operation when 'publish' then clean->>'media' when 'draft' then e.published_media end,
    archived=operation='archive', revision=e.revision+1, updated_at=clock_timestamp(), updated_by=auth.uid()
  where e.id=entry.id returning * into entry;
  insert into ecosort_private.content_audit(entry_id,action,actor,before_state,after_state)
    values(entry.id,operation,auth.uid(),previous,to_jsonb(entry));
  return to_jsonb(entry);
end;
$$;

create function public.ecosort_content_media_save(object_path text, image_label text, archive boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare
  asset ecosort_private.content_media;
  previous jsonb;
  object_metadata jsonb;
begin
  perform ecosort_private.require_player_admin();
  perform pg_advisory_xact_lock(1818009);
  if archive then
    if exists(select 1 from ecosort_private.content_entries
        where published_media=object_path and (expires_at is null or expires_at>now())) then
      raise exception 'Unpublish or replace this image in its live or scheduled announcements first' using errcode='22023';
    end if;
    select to_jsonb(m) into strict previous from ecosort_private.content_media m where m.path=object_path;
    update ecosort_private.content_media set archived=true where path=object_path returning * into asset;
  else
    if not coalesce(public.ecosort_content_media_access(object_path,true),false) then
      raise exception 'Invalid image path' using errcode='22023';
    end if;
    select metadata into object_metadata from storage.objects
      where bucket_id='ecosort-content-images' and name=object_path and owner_id=auth.uid()::text;
    if not coalesce((object_metadata->>'size')::bigint between 1 and 3145728
        and (object_metadata->>'mimetype') =
          case split_part(object_path,'.',2) when 'jpg' then 'image/jpeg'
            when 'png' then 'image/png' when 'webp' then 'image/webp' end,false) then
      raise exception 'Upload a PNG, JPEG, or WebP image up to 3 MB first' using errcode='22023';
    end if;
    insert into ecosort_private.content_media(path,label,mime,size_bytes,uploaded_by)
      values(object_path,ecosort_private.content_text(image_label,100,true),
        object_metadata->>'mimetype',(object_metadata->>'size')::int,auth.uid())
      returning * into asset;
  end if;
  insert into ecosort_private.content_audit(media_path,action,actor,before_state,after_state)
    values(object_path,case when archive then 'archive image' else 'register image' end,auth.uid(),previous,to_jsonb(asset));
end;
$$;

create function public.ecosort_content_admin()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'entries',coalesce((select jsonb_agg(to_jsonb(e) order by updated_at desc,id) from ecosort_private.content_entries e),'[]'),
    'media',coalesce((select jsonb_agg(to_jsonb(m) order by uploaded_at desc,path) from ecosort_private.content_media m),'[]'),
    'activity',coalesce((select jsonb_agg(to_jsonb(a) order by id desc) from (
      select id,entry_id,media_path,action,actor,recorded_at from ecosort_private.content_audit order by id desc limit 30
    ) a),'[]'));
end;
$$;

create function public.ecosort_content_read(channel text)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('serverTime',now(),
    'announcements',coalesce((
      select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
        'id',id,'title',published->'title','message',published->'message','type',published->'type',
        'audience',published->'audience','expiresAt',expires_at,'media',published_media
      )) order by (published->>'priority')::integer desc,starts_at desc,id)
      from (
        select * from ecosort_private.content_entries e
        where channel in ('website','mobile')
          and ecosort_private.content_active(e,channel,channel='mobile' and ecosort_private.content_is_player())
        order by (published->>'priority')::integer desc,starts_at desc,id limit 8
      ) active
    ),'[]'),
    'website',case when channel='website' then
      (select published from ecosort_private.content_entries where kind='website') end,
    'download',case when channel='website' then
      (select published-'signedApproved' from ecosort_private.content_entries where kind='download') end);
$$;

revoke all on function public.ecosort_content_save(text,uuid,integer,text,jsonb),
  public.ecosort_content_media_save(text,text,boolean),public.ecosort_content_admin(),
  public.ecosort_content_read(text),public.ecosort_content_media_access(text,boolean)
  from public,anon,authenticated;
grant execute on function public.ecosort_content_save(text,uuid,integer,text,jsonb),
  public.ecosort_content_media_save(text,text,boolean),public.ecosort_content_admin() to authenticated;
grant execute on function public.ecosort_content_read(text),
  public.ecosort_content_media_access(text,boolean) to anon,authenticated;

commit;

