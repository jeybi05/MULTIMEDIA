begin;

create or replace function public.ecosort_campaign_presentation()
returns jsonb language sql stable security definer set search_path = '' as $$
  with modes as (
    select m.mode, g.general->'available' is distinct from 'false'::jsonb as available
    from (values ('catcher'), ('maze'), ('quiz')) m(mode)
    left join ecosort_private.game_editor_metadata g on g.mode = m.mode
  )
  select jsonb_build_object(
    'schema', 1,
    'modes', (select jsonb_object_agg(mode, available) from modes),
    'levels', coalesce((
      select jsonb_object_agg(b.level_id, ecosort_private.level_presentation(r.campaign) ||
        case when m.available then '{}'::jsonb else '{"available":false}'::jsonb end)
      from ecosort_private.campaign_levels b
      join modes m on m.mode = b.mode
      left join ecosort_private.level_settings s on s.level_id = b.level_id
      left join ecosort_private.level_releases r on r.level_id = s.level_id and r.version = s.version
      where r.level_id is not null or not m.available
    ), '{}'::jsonb)
  );
$$;

create or replace function public.ecosort_campaign_config(level_key text)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('schema',1,'levelId',b.level_id,'mode',b.mode,
    'version',r.version,'rules',r.rules,'xp',r.xp,
    'presentation',ecosort_private.level_presentation(r.campaign) ||
      case when g.general->'available' = 'false'::jsonb then '{"available":false}'::jsonb
        else '{}'::jsonb end,
    'quizVersion',q.version,
    'plan',q.plans->b.level_id,'questions',case when q.version is null then null else coalesce((
      select jsonb_object_agg(question.key,question.value)
      from jsonb_each(q.questions) question where q.plans->b.level_id ? question.key
    ),'{}'::jsonb) end)
  from ecosort_private.campaign_levels b
  left join ecosort_private.game_editor_metadata g on g.mode = b.mode
  left join ecosort_private.level_settings s on s.level_id=b.level_id
  left join ecosort_private.level_releases r on r.level_id=b.level_id and r.version=s.version
  left join lateral (select * from ecosort_private.campaign_quiz_releases order by version desc limit 1) q
    on b.mode='quiz' and ecosort_private.active_player_session(auth.uid())
  where b.level_id=level_key;
$$;

commit;
