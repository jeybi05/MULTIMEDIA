begin;

alter function ecosort_private.content_validate(text,jsonb,boolean)
  rename to content_validate_existing;

create function ecosort_private.content_validate(kind text, payload jsonb, publishing boolean)
returns jsonb language plpgsql stable set search_path = '' as $$
declare
  clean jsonb := ecosort_private.content_validate_existing(kind,payload,publishing);
  slot integer;
  question text;
  answer text;
begin
  if kind <> 'website' then return clean; end if;
  clean := clean || jsonb_strip_nulls(jsonb_build_object(
    'aboutTitle',ecosort_private.content_text(payload->>'aboutTitle',120),
    'aboutBody',ecosort_private.content_text(payload->>'aboutBody',900),
    'gamesIntro',ecosort_private.content_text(payload->>'gamesIntro',420),
    'catcherSummary',ecosort_private.content_text(payload->>'catcherSummary',420),
    'mazeSummary',ecosort_private.content_text(payload->>'mazeSummary',420),
    'quizSummary',ecosort_private.content_text(payload->>'quizSummary',420)));
  for slot in 1..5 loop
    question := ecosort_private.content_text(payload->>('faqQuestion'||slot),120);
    answer := ecosort_private.content_text(payload->>('faqAnswer'||slot),700);
    if publishing and (question is null) <> (answer is null) then
      raise exception 'Each FAQ needs both a question and an answer' using errcode='22023';
    end if;
    clean := clean || jsonb_strip_nulls(jsonb_build_object(
      'faqQuestion'||slot,question,'faqAnswer'||slot,answer));
  end loop;
  return clean;
end;
$$;
revoke all on function ecosort_private.content_validate(text,jsonb,boolean),
  ecosort_private.content_validate_existing(text,jsonb,boolean) from public,anon,authenticated;

alter table ecosort_private.content_media add column category text not null default 'images'
  check (category in ('images','artwork','icons','game_assets'));

create or replace function public.ecosort_content_admin()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'websiteSectionsVersion',1,
    'entries',coalesce((select jsonb_agg(to_jsonb(e) order by updated_at desc,id) from ecosort_private.content_entries e),'[]'),
    'media',coalesce((select jsonb_agg(to_jsonb(m) order by uploaded_at desc,path) from ecosort_private.content_media m),'[]'),
    'activity',coalesce((select jsonb_agg(to_jsonb(a) order by id desc) from (
      select id,entry_id,media_path,action,actor,recorded_at from ecosort_private.content_audit order by id desc limit 30
    ) a),'[]'));
end;
$$;

create function public.ecosort_content_media_categorize(
  object_path text, media_category text, image_label text
) returns void language plpgsql security definer set search_path = '' as $$
declare
  existing ecosort_private.content_media;
  changed ecosort_private.content_media;
begin
  perform ecosort_private.require_player_admin();
  if media_category is null or media_category not in ('images','artwork','icons','game_assets') then
    raise exception 'Choose a supported media category' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(1818009);
  select * into existing from ecosort_private.content_media where path=object_path for update;
  if not found and image_label is not null then
    perform public.ecosort_content_media_save(object_path,image_label,false);
    select * into strict existing from ecosort_private.content_media where path=object_path;
  elsif not found or existing.archived then
    raise exception 'Select an active image' using errcode='22023';
  end if;
  if existing.category is distinct from media_category then
    update ecosort_private.content_media set category=media_category
      where path=object_path returning * into changed;
    insert into ecosort_private.content_audit(media_path,action,actor,before_state,after_state)
      values(object_path,'categorize image',auth.uid(),to_jsonb(existing),to_jsonb(changed));
  end if;
end;
$$;
revoke all on function public.ecosort_content_media_categorize(text,text,text) from public,anon,authenticated;
grant execute on function public.ecosort_content_media_categorize(text,text,text) to authenticated;

commit;
