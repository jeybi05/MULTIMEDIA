begin;

create table ecosort_private.level_settings (
  level_id text primary key references ecosort_private.campaign_levels(level_id),
  draft jsonb,
  version integer not null default 1
);
create table ecosort_private.level_releases (
  level_id text not null references ecosort_private.campaign_levels(level_id),
  version integer not null,
  campaign jsonb not null,
  rules jsonb not null,
  xp integer not null,
  published_at timestamptz not null default now(),
  primary key (level_id, version)
);
create table ecosort_private.campaign_quiz_releases (
  version integer generated always as identity primary key,
  questions jsonb not null,
  plans jsonb not null
);
create table ecosort_private.quiz_editor_history (
  question_id text not null,
  version integer not null,
  record jsonb not null,
  primary key (question_id, version)
);
alter table ecosort_private.quiz_editor_history enable row level security;
revoke all on ecosort_private.quiz_editor_history from public, anon, authenticated;

create table ecosort_private.game_editor_metadata (
  mode text primary key,
  general jsonb not null default '{}',
  stages jsonb not null default '{}'
);
alter table ecosort_private.level_settings enable row level security;
alter table ecosort_private.level_releases enable row level security;
alter table ecosort_private.campaign_quiz_releases enable row level security;
alter table ecosort_private.game_editor_metadata enable row level security;
revoke all on ecosort_private.level_settings, ecosort_private.level_releases,
  ecosort_private.campaign_quiz_releases, ecosort_private.game_editor_metadata from public, anon, authenticated;

create function ecosort_private.level_integer(settings jsonb, field text, min_value integer, max_value integer)
returns integer language plpgsql immutable set search_path = '' as $$
declare value text := settings->>field;
begin
  if not coalesce(value ~ '^[0-9]{1,5}$', false)
    or value::integer not between min_value and max_value then
    raise exception 'Invalid level setting: %', field using errcode = '22023';
  end if;
  return value::integer;
end;
$$;

create function ecosort_private.normalize_level(
  level ecosort_private.campaign_levels, candidate jsonb
) returns jsonb language plpgsql stable set search_path = '' as $$
declare
  settings jsonb := candidate->'settings';
  base jsonb := level.rules;
  seconds integer;
  lives integer;
  accuracy numeric;
  target integer;
  goal integer;
  spawn integer;
  falling numeric;
  pool jsonb;
  live jsonb;
  previous_level text;
  supplied_slots jsonb;
begin
  if jsonb_typeof(settings) is distinct from 'object'
    or candidate->>'stageId' is distinct from level.stage_id
    or coalesce(btrim(candidate->>'title'), '') = ''
    or coalesce(btrim(candidate->>'description'), '') = ''
    or coalesce(btrim(candidate->>'instructions'), '') = '' then
    raise exception 'Use the existing campaign stage and enter the level details' using errcode = '22023';
  end if;
  select l.level_id into previous_level from ecosort_private.campaign_levels l
  where l.mode = level.mode and l.level_number = level.level_number - 1;
  if coalesce(candidate->'prerequisiteIds','[]') <>
      (case when previous_level is null then '[]'::jsonb else jsonb_build_array(previous_level) end) then
    raise exception 'Campaign unlock order is fixed for this Android version' using errcode = '22023';
  end if;
  if (settings->>'correctPoints')::integer is distinct from (base #>> '{scoring,correct}')::integer
     or (settings->>'incorrectPenalty')::integer is distinct from (base #>> '{scoring,incorrectPenalty}')::integer
     or (settings ? 'missedPenalty' and (settings->>'missedPenalty')::integer is distinct from (base #>> '{scoring,missedPenalty}')::integer)
     or (level.mode='catcher' and settings ? 'comboMultipliers' and settings->'comboMultipliers' is distinct from base #> '{scoring,combo}')
  then
    raise exception 'The scoring mechanics are fixed for these campaign levels' using errcode = '22023';
  end if;
  if level.mode <> 'quiz' or settings->>'seconds' is not null then
    seconds := ecosort_private.level_integer(settings, 'seconds', 10, 300);
  end if;
  accuracy := (settings->>'minimumAccuracy')::numeric;
  if accuracy is null or accuracy not between 0 and 100 or (level.mode <> 'catcher' and accuracy <> trunc(accuracy)) then
    raise exception 'Invalid accuracy goal' using errcode='22023';
  end if;
  target := ecosort_private.level_integer(settings, 'targetScore', 0, 15000);
  if level.mode = 'quiz' then
    lives := case when settings->>'energy' is null then (base->>'lives')::integer
      else ecosort_private.level_integer(settings, 'energy', 1, 10) end;
    select jsonb_agg(jsonb_build_object('kind', slot->'kind', 'topic', slot->'topic', 'tag', slot->'tag') order by position)
    into supplied_slots from jsonb_array_elements(settings->'slots') with ordinality as s(slot, position);
    if supplied_slots is distinct from base->'slots' then
      raise exception 'Keep the existing quiz slots and assign questions in the Question Bank' using errcode = '22023';
    end if;
    goal := ecosort_private.level_integer(settings, 'minimumCorrect', 1, jsonb_array_length(supplied_slots));
    if target > jsonb_array_length(supplied_slots) * 100 then
      raise exception 'Score target exceeds the points available in this quiz' using errcode = '22023';
    end if;
  else
    lives := case when settings->>'lives' is null then (base->>'lives')::integer
      else ecosort_private.level_integer(settings, 'lives', 1, 10) end;
    live := public.ecosort_waste_catalog();
    select jsonb_agg(distinct id order by id) into pool from jsonb_array_elements_text(settings->'itemIds') as p(id);
    if pool is null or not coalesce((live->'levels'->level.level_id) @> pool, false) then
      raise exception 'The item pool must use published items assigned to this level in Waste Library' using errcode = '22023';
    end if;
    if level.mode='maze' and (settings->>'templateId' is distinct from level.level_id
        or settings->>'theme' is distinct from level.stage_id) then
      raise exception 'The Maze layout and theme stay with the existing level' using errcode='22023';
    end if;
    if level.mode = 'maze' and exists (
      select 1 from ecosort_private.campaign_items i
      where base->'items' ? i.item_id and i.maze_bin is not null and not exists (
        select 1 from jsonb_array_elements_text(pool) as item(id)
        where live->'items'->item.id->>'mazeBin' = i.maze_bin
      )
    ) then
      raise exception 'Keep at least one item for each Maze destination' using errcode = '22023';
    end if;
    if pool = live->'levels'->level.level_id then pool := null; end if;
    if level.mode = 'catcher' then
      goal := ecosort_private.level_integer(settings, 'minimumProcessed', 1, 100);
      spawn := ecosort_private.level_integer(settings, 'spawnIntervalMs', 250, 10000);
      falling := (settings->>'fallingSpeed')::numeric;
      if falling is null or falling not between .03 and 1 or seconds * 1000 / spawn + 1 not between goal and 200
          or target > (seconds * 1000 / spawn + 1) * 100 then
        raise exception 'Check Catcher speed, timing, and attainable goals' using errcode = '22023';
      end if;
    else
      goal := ecosort_private.level_integer(settings, 'requiredMatches', 1, 20);
      if target > goal * 100 then
        raise exception 'Maze score target exceeds the supported delivery goal' using errcode = '22023';
      end if;
    end if;
  end if;
  return base || jsonb_build_object('seconds', seconds, 'lives', lives,
    'accuracy', accuracy, 'score', target, 'configuredItems', pool)
    || case level.mode
      when 'catcher' then jsonb_build_object('minimumProcessed', goal, 'spawnInterval', spawn, 'fallingSpeed', falling,
        'stars', jsonb_build_array(jsonb_build_array(target,accuracy,1),
          jsonb_build_array(target,greatest(80,least(95,accuracy+5)),1),
          jsonb_build_array(round(target*1.08),greatest(92,least(98,accuracy+8)),2)))
      when 'maze' then jsonb_build_object('minimumCorrect', goal,
        'stars', jsonb_build_array(jsonb_build_array(target,accuracy,1),
          jsonb_build_array(target,greatest(85,least(95,accuracy+10)),2),
          jsonb_build_array(target+20,100,lives)))
      else jsonb_build_object('minimumCorrect',goal) end;
end;
$$;

create function public.ecosort_game_admin(mode_id text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'canEdit', true,
    'general', (select m.general from ecosort_private.game_editor_metadata m where m.mode = mode_id),
    'stages', (select m.stages from ecosort_private.game_editor_metadata m where m.mode = mode_id),
    'levels', coalesce((
      select jsonb_object_agg(l.level_id, jsonb_build_object(
        'version', l.version, 'draft', l.draft,
        'campaign', r.campaign, 'settings', r.campaign->'settings',
        'history', coalesce((select jsonb_agg(jsonb_build_object(
          'version', h.version,'status','Published','snapshot',h.campaign
        ) order by h.version desc) from ecosort_private.level_releases h where h.level_id=l.level_id),'[]')
      ))
      from ecosort_private.level_settings l
      join ecosort_private.campaign_levels b on b.level_id=l.level_id and b.mode=mode_id
      left join ecosort_private.level_releases r on r.level_id=l.level_id and r.version=l.version
    ), '{}')
  );
end;
$$;

create function public.ecosort_game_admin_save(mode_id text, patch jsonb) returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  entry record;
  l ecosort_private.campaign_levels;
  s ecosort_private.level_settings;
  candidate jsonb;
  normalized jsonb;
  xp integer;
begin
  perform ecosort_private.require_player_admin();
  if not coalesce(mode_id in ('catcher','maze','quiz'),false)
    or jsonb_typeof(patch) is distinct from 'object' or pg_column_size(patch)>65536 then
    raise exception 'Invalid game update' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(1818005);
  if patch ? 'general' or patch ? 'stages' then
    insert into ecosort_private.game_editor_metadata as m values (
      mode_id, coalesce(patch->'general','{}'), coalesce(patch->'stages','{}')
    ) on conflict (mode) do update set general=m.general || excluded.general,
      stages=m.stages || excluded.stages;
  end if;
  for entry in select key, value from jsonb_each(coalesce(patch->'levels','{}')) loop
    select * into l from ecosort_private.campaign_levels b where b.level_id=entry.key and b.mode=mode_id;
    if not found then raise exception 'Unknown campaign level' using errcode='22023'; end if;
    insert into ecosort_private.level_settings (level_id) values (entry.key) on conflict do nothing;
    select * into s from ecosort_private.level_settings a where a.level_id=entry.key;
    if entry.value ? 'expectedVersion' and (
      s.version is distinct from (entry.value->>'expectedVersion')::integer or
      s.draft is distinct from nullif(entry.value->'expectedDraft','null'::jsonb)
    ) then raise exception 'Refresh the level before saving' using errcode='40001'; end if;

    if entry.value->>'status' = 'Published' then
      candidate := entry.value->'campaign';
      normalized := ecosort_private.normalize_level(l, candidate);
      xp := ecosort_private.level_integer(candidate,'xpReward',0,1000);
      insert into ecosort_private.level_releases(level_id,version,campaign,rules,xp)
      values(entry.key,s.version+1,candidate,normalized,xp);
      update ecosort_private.level_settings set version=s.version+1,draft=null where level_id=entry.key;
    elsif entry.value ? 'draft' then
      update ecosort_private.level_settings set draft=entry.value->'draft' where level_id=entry.key;
    elsif entry.value ? 'settings' and not entry.value ? 'status' then
      if jsonb_typeof(entry.value->'settings') is distinct from 'object' then
        raise exception 'Invalid draft settings' using errcode='22023';
      end if;
      update ecosort_private.level_settings
      set draft=coalesce(draft,'{}') || jsonb_build_object('settings',
        coalesce(draft->'settings','{}') || (entry.value->'settings'))
      where level_id=entry.key;
    else
      raise exception 'Existing Android campaign levels remain available; publish or restore a version' using errcode='22023';
    end if;
  end loop;
  return true;
end;
$$;

create function public.ecosort_campaign_config(level_key text) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('schema',1,'levelId', b.level_id,'mode',b.mode,
    'version',r.version,'rules',r.rules,'xp',r.xp,
    'quizVersion',q.version,
    'plan',q.plans->b.level_id,
    'questions',case when q.version is null then null else coalesce((
      select jsonb_object_agg(question.key, question.value) from jsonb_each(q.questions) question
      where q.plans->b.level_id ? question.key
    ),'{}'::jsonb) end
  )
  from ecosort_private.campaign_levels b
  left join ecosort_private.level_settings s on s.level_id=b.level_id
  left join ecosort_private.level_releases r on r.level_id=b.level_id and r.version=s.version
  left join lateral (select * from ecosort_private.campaign_quiz_releases order by version desc limit 1) q
    on b.mode='quiz'
  where b.level_id=level_key;
$$;

create function ecosort_private.quiz_release_plans(questions jsonb)
returns jsonb language plpgsql stable set search_path = '' as $$
declare l record; slot record; entry record; chosen text; used text[]; ordered jsonb; plans jsonb := '{}';
begin
  for l in select * from ecosort_private.campaign_levels where mode='quiz' loop
    used := '{}';
    ordered := (select jsonb_agg(null::text) from jsonb_array_elements(l.rules->'slots'));
    for slot in
      select value as rule, (position-1)::integer as index
      from jsonb_array_elements(l.rules->'slots') with ordinality as s(value,position)
      order by ((value->>'tag' is not null)::integer * 2 + (value->>'topic' is not null)::integer) desc, position
    loop
      select pool.id into chosen from (
        select b.question_id id, b.rules, false priority
        from ecosort_private.campaign_questions b
        where b.version=1 and not questions ? b.question_id
        union all
        select q.key, q.value->'record', coalesce(q.value->'record'->'levelIds' ? l.level_id,false)
        from jsonb_each(questions) q
        where q.value <> 'null'::jsonb and (
          coalesce(jsonb_array_length(q.value->'record'->'levelIds'),0)=0
          or q.value->'record'->'levelIds' ? l.level_id)
      ) pool
      where not pool.id = any(used) and pool.rules->>'kind'=slot.rule->>'kind'
        and (slot.rule->>'tag' is null or pool.rules->>'tag'=slot.rule->>'tag')
        and (slot.rule->>'topic' is null or pool.rules->>'topic'=slot.rule->>'topic')
        and (l.level_number>5 or pool.rules->>'kind'='sequence' or (pool.rules->>'difficulty')::integer<=2)
      order by pool.priority desc, md5(pool.id || l.level_id) limit 1;
      if not found then raise exception 'This change leaves % without enough compatible questions',l.level_id using errcode='22023'; end if;
      used := array_append(used,chosen);
      ordered := jsonb_set(ordered,array[slot.index::text],to_jsonb(chosen));
    end loop;
    plans := plans || jsonb_build_object(l.level_id,ordered);
  end loop;
  for entry in select q.key, a.level_id from jsonb_each(questions) q
    cross join lateral jsonb_array_elements_text(q.value->'record'->'levelIds') a(level_id)
  loop
    if not coalesce(plans->entry.level_id ? entry.key,false) then
      raise exception 'Question % cannot fit an available slot in %',entry.key,entry.level_id using errcode='22023';
    end if;
  end loop;
  return plans;
end;
$$;

create function public.ecosort_quiz_admin_history(question_key text) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return (select coalesce(jsonb_agg(jsonb_build_object('version',h.version,'record',h.record)
    order by h.version desc),'[]') from ecosort_private.quiz_editor_history h
    where h.question_id=question_key);
end;
$$;
revoke all on function public.ecosort_quiz_admin_history(text) from public,anon,authenticated;
grant execute on function public.ecosort_quiz_admin_history(text) to authenticated;

alter function public.ecosort_quiz_save(text,integer,jsonb) set schema ecosort_private;

create function public.ecosort_quiz_save(question_id text, expected_version integer, question jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare
  saved integer;
  kind text := question->>'kind';
  task jsonb := question->'task';
  key jsonb;
  option_ids jsonb;
  item text := question->>'itemId';
  item_row jsonb;
  pairs record;
  material_mode boolean := coalesce(task->'materials' = 'true'::jsonb,false);
  specimens jsonb := '{}';
  questions jsonb;
  prior jsonb;
  prior_version integer;
  plans jsonb;
  order_count integer;
  step_count integer;
begin
  perform ecosort_private.require_player_admin();
  if jsonb_typeof(question) is distinct from 'object' or pg_column_size(question)>32768 then
    raise exception 'Invalid question' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(1818005);
  select record,version into prior,prior_version from ecosort_private.quiz_questions q where q.id=question_id;
  if prior->>'status'='Published' then
    insert into ecosort_private.quiz_editor_history values(question_id,prior_version,prior) on conflict do nothing;
  end if;
  saved := ecosort_private.ecosort_quiz_save(question_id,expected_version,question - '_withdraw');
  if question->>'status'='Draft' and not coalesce(question->'_withdraw'='true'::jsonb,false) then return saved; end if;
  select q.questions into questions from ecosort_private.campaign_quiz_releases q order by q.version desc limit 1;
  questions := coalesce(questions,'{}');
  if question->>'status'='Archived' or question->'_withdraw'='true'::jsonb then
    questions := questions || jsonb_build_object(question_id,null);
  else
    if not coalesce(question->>'topic' in ('sorting','materials','organics','special','prevention','coast','collection'),false)
      or not coalesce(question->>'difficulty' in ('1','2','3'),false)
      or coalesce(jsonb_typeof(question->'levelIds'),'array') <> 'array'
      or jsonb_array_length(coalesce(question->'levelIds','[]'))>20 then
      raise exception 'Use a supported question topic, difficulty and assignments' using errcode='22023';
    end if;
    if kind='sequence' then
      step_count := jsonb_array_length(task->'steps');
      order_count := jsonb_array_length(task->'acceptedOrders');
      if step_count not between 3 and 6 or order_count >= (array[1,2,6,24,120,720])[step_count]
        or order_count <> (select count(distinct value) from jsonb_array_elements(task->'acceptedOrders')) then
        raise exception 'Use three to six steps and retain at least one incorrect order' using errcode='22023';
      end if;
      key := task->'acceptedOrders'->0;
    elsif kind='matching' then
      key := task->'answers';
      if (select count(*) from jsonb_each(key)) not between 2 and 6 then
        raise exception 'Use two to six specimens for matching' using errcode='22023';
      end if;
      for pairs in select * from jsonb_each_text(key) loop
        select published into item_row from ecosort_private.waste_items w where w.id=pairs.key;
        if item_row is null
          or pairs.value is distinct from item_row->>(case when material_mode then 'material' else 'category' end)
          or (material_mode and pairs.value='other') then
          raise exception 'Each matching answer must use the published specimen classification' using errcode='22023';
        end if;
        specimens := specimens || jsonb_build_object(pairs.key,item_row);
      end loop;
    else
      key := task->'answer';
      if kind in ('visual','material') then
        select published into item_row from ecosort_private.waste_items w where w.id=item;
        if item_row is null or (
          key is distinct from item_row->'category' and
          (kind='visual' or key is distinct from item_row->'material' or item_row->>'material'='other')
        ) then raise exception 'Use the published specimen and its current classification' using errcode='22023'; end if;
        specimens := jsonb_build_object(item,item_row);
      end if;
    end if;
    select jsonb_agg(value->'id') into option_ids
    from jsonb_array_elements(task->(case when kind='sequence' then 'steps' else 'options' end));
    if (kind='truth' and (jsonb_array_length(option_ids)<>2 or not option_ids @> '["true","false"]'))
       or (kind='scenario' and jsonb_array_length(option_ids)<3)
       or (kind in ('visual','material','matching') and exists (
         select 1 from jsonb_array_elements_text(option_ids) o(value)
         where o.value not in ('biodegradable','recyclable','residual','special','paper','organic','plastic','glass','metal')
       ))
       or (coalesce(question->>'image','')<>'' and (question->>'image') !~ '^https://[a-zA-Z0-9.-]+(:[0-9]+)?/[^[:space:]]+$'
           and (question->>'image') is distinct from prior->>'image')
    then raise exception 'Use supported answers and public HTTPS artwork' using errcode='22023'; end if;

    insert into ecosort_private.campaign_questions(question_id,version,rules)
    values(question_id,1000000+saved,jsonb_build_object('kind',kind,'topic',question->'topic',
      'difficulty',question->'difficulty','tag',question->'tag','answer',key,'options',option_ids,
      'orders',task->'acceptedOrders','itemId',item));
    questions := questions || jsonb_build_object(question_id,jsonb_build_object(
      'version',1000000+saved,
      'record',jsonb_strip_nulls(jsonb_build_object(
        'kind',kind,'topic',question->'topic','difficulty',question->'difficulty',
        'tag',question->'tag','itemId',item,'image',question->'image','levelIds',question->'levelIds',
        'prompt',question->'prompt','explanation',question->'explanation','task',task)),
      'specimens',specimens
    ));
  end if;
  if question->>'status'='Published' then
    insert into ecosort_private.quiz_editor_history values(question_id,saved,question - 'analytics' - '_withdraw');
  end if;
  plans := ecosort_private.quiz_release_plans(questions);
  insert into ecosort_private.campaign_quiz_releases(questions,plans) values(questions,plans);
  return saved;
end;
$$;
revoke all on function ecosort_private.quiz_release_plans(jsonb),
  ecosort_private.ecosort_quiz_save(text,integer,jsonb),public.ecosort_quiz_save(text,integer,jsonb)
  from public, anon, authenticated;
grant execute on function public.ecosort_quiz_save(text,integer,jsonb) to authenticated;

create or replace function public.ecosort_campaign_submit(expected_player uuid, submission jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  player uuid := ecosort_private.require_campaign_player(expected_player);
  session_key text := submission->>'id';
  payload jsonb := submission->'result';
  level ecosort_private.campaign_levels%rowtype;
  previous ecosort_private.campaign_sessions%rowtype;
  rules jsonb;
  saved_config ecosort_private.level_releases%rowtype;
  quiz_plan jsonb;
  quiz_questions jsonb;
  expected_question_version integer := 1;
  published_catalog jsonb;
  catalog_version integer;
  pool jsonb;
  scoring jsonb;
  event jsonb;
  events jsonb;
  event_count integer;
  event_position integer := 0;
  event_ms integer;
  seen_ids text[] := '{}';
  event_key text;
  question jsonb;
  quiz_slot jsonb;
  response jsonb;
  expected text;
  selected text;
  outcome text;
  selected_outcome text;
  parts integer;
  correct_parts integer;
  wall_start timestamptz;
  wall_end timestamptz;
  duration integer;
  completed boolean;
  passed boolean;
  correct_count integer := 0;
  wrong_count integer := 0;
  missing_count integer := 0;
  accuracy_total integer;
  accuracy_percent numeric;
  lives integer;
  combo integer := 0;
  multiplier numeric;
  score integer := 0;
  score_before integer;
  stars integer := 0;
  threshold jsonb;
  star_index integer := 0;
  attempt integer;
  xp integer;
  response_receipt jsonb;
begin
  if jsonb_typeof(submission) is distinct from 'object'
      or pg_column_size(submission) > 262144
      or not coalesce(session_key ~ '^[a-zA-Z0-9-]{8,80}$', false)
      or jsonb_typeof(payload) is distinct from 'object'
      or jsonb_typeof(submission->'completed') is distinct from 'boolean' then
    raise exception 'Invalid campaign submission' using errcode = '22023';
  end if;

  -- A player lock serializes attempts, first-clear XP and the sync cursor.
  perform pg_advisory_xact_lock(hashtextextended(player::text, 1818));
  select s.* into previous from ecosort_private.campaign_sessions s
  where s.player_id = player and s.session_id = session_key;
  if found then
    if previous.submission <> submission then
      raise exception 'Session identifier already used' using errcode = '23505';
    end if;
    return previous.receipt;
  end if;

  select l.* into level from ecosort_private.campaign_levels l
  where l.level_id = submission->>'levelId'
    and l.mode = payload->>'gameModeId' and l.stage_id = payload->>'stageId';
  if not found then
    raise exception 'Unknown campaign level' using errcode = '22023';
  end if;
  if level.level_number > 1 and not exists (
    select 1 from ecosort_private.campaign_levels prerequisite
    join ecosort_private.campaign_progress progress on progress.level_id = prerequisite.level_id
    where prerequisite.mode = level.mode and prerequisite.level_number = level.level_number - 1
      and progress.player_id = player and progress.first_clear_at is not null
  ) then
    raise exception 'Campaign prerequisite incomplete' using errcode = '22023';
  end if;
  rules := level.rules;
  if payload ? 'configurationVersion' then
    select r.* into saved_config from ecosort_private.level_releases r
    where r.level_id=level.level_id and r.version=(payload->>'configurationVersion')::integer;
    if not found then raise exception 'Unknown level configuration' using errcode='22023'; end if;
    rules := saved_config.rules;
    level.clear_xp := saved_config.xp;
  end if;
  if payload ? 'quizVersion' then
    if level.mode <> 'quiz' then raise exception 'Quiz version is only valid for quiz' using errcode='22023'; end if;
    select q.plans->level.level_id,q.questions into quiz_plan,quiz_questions
    from ecosort_private.campaign_quiz_releases q where q.version=(payload->>'quizVersion')::integer;
    if not found or quiz_plan is null then raise exception 'Unknown quiz release' using errcode='22023'; end if;
  end if;
  pool := rules->'items';
  if payload ? 'catalogVersion' then
    if level.mode = 'quiz' or jsonb_typeof(payload->'catalogVersion') is distinct from 'number' then
      raise exception 'Invalid game catalog version' using errcode = '22023';
    end if;
    catalog_version := (payload->>'catalogVersion')::integer;
    select r.snapshot into published_catalog
    from ecosort_private.waste_catalog_releases r where r.version = catalog_version;
    if not found then
      raise exception 'Unknown published game catalog' using errcode = '22023';
    end if;
    pool := published_catalog->'levels'->level.level_id;
  end if;
  if jsonb_typeof(rules->'configuredItems')='array' then
    if not coalesce(pool @> (rules->'configuredItems'),false) then
      raise exception 'The level pool is not compatible with that waste release' using errcode='22023';
    end if;
    pool := rules->'configuredItems';
  end if;
  scoring := rules->'scoring';
  completed := (submission->>'completed')::boolean;
  wall_start := (payload->>'startedAt')::timestamptz;
  wall_end := (submission->>'at')::timestamptz;
  duration := (payload->>'durationMs')::integer;
  if wall_start is null or wall_end is null or not isfinite(wall_start) or not isfinite(wall_end)
      or wall_start > wall_end or wall_end > now() + interval '10 minutes'
      or duration is null or duration < 0
      or duration > coalesce((rules->>'seconds')::integer * 1000 + 1000, 86400000)
      or duration > extract(epoch from wall_end - wall_start) * 1000 + 5000 then
    raise exception 'Invalid session timing' using errcode = '22023';
  end if;

  events := payload->case level.mode when 'catcher' then 'events'
    when 'maze' then 'deliveries' else 'outcomes' end;
  if jsonb_typeof(events) is distinct from 'array' then
    raise exception 'Session evidence is missing' using errcode = '22023';
  end if;
  event_count := jsonb_array_length(events);
  if event_count > 200
      or (level.mode = 'catcher' and event_count > duration / (rules->>'spawnInterval')::integer + 1)
      or (level.mode = 'quiz' and event_count <> jsonb_array_length(rules->'slots')) then
    raise exception 'Invalid session evidence count' using errcode = '22023';
  end if;
  lives := (rules->>'lives')::integer;
  for event in select value from jsonb_array_elements(events) loop
    event_ms := (event->>'elapsedMs')::integer;
    if event_ms is null or event_ms < 0 or event_ms > duration + 1000 then
      raise exception 'Invalid evidence timing' using errcode = '22023';
    end if;
    correct_parts := 0;
    parts := 0;
    score_before := score;
    if level.mode = 'quiz' then
      quiz_slot := rules->'slots'->event_position;
      event_key := event->>'questionId';
      if quiz_plan is not null and event_key is distinct from quiz_plan->>event_position then
        raise exception 'Question does not match the published mission' using errcode='22023';
      end if;
      expected_question_version := coalesce((quiz_questions->event_key->>'version')::integer,1);
      if (event->>'version')::integer is distinct from expected_question_version then
        raise exception 'Question version does not match the published mission' using errcode='22023';
      end if;
      select q.rules into question from ecosort_private.campaign_questions q
      where q.question_id = event_key and q.version = (event->>'version')::integer;
      if not found or event_key = any(seen_ids)
          or question->>'kind' <> quiz_slot->>'kind'
          or (quiz_slot->>'topic' is not null and question->>'topic' is distinct from quiz_slot->>'topic')
          or (quiz_slot->>'tag' is not null and question->>'tag' is distinct from quiz_slot->>'tag')
          or (level.level_number <= 5 and question->>'kind' <> 'sequence'
              and (question->>'difficulty')::integer > 2) then
        raise exception 'Invalid campaign question' using errcode = '22023';
      end if;
      seen_ids := array_append(seen_ids, event_key);
      response := event->'response';
      if response is null or response = 'null'::jsonb then
        outcome := 'unanswered';
      else
        if missing_count > 0 or lives <= 0 then
          raise exception 'Answer after quiz ended' using errcode = '22023';
        end if;
        parts := case jsonb_typeof(question->'answer')
          when 'array' then jsonb_array_length(question->'answer')
          when 'object' then (select count(*) from jsonb_object_keys(question->'answer'))
          else 1 end;
        correct_parts := ecosort_private.campaign_quiz_parts(question, response);
        outcome := case when correct_parts = parts then 'correct' else 'incorrect' end;
      end if;
      selected_outcome := event->>'mark';
    else
      if lives <= 0 or not coalesce(pool ? (event->>'itemId'), false) then
        raise exception 'Invalid campaign item' using errcode = '22023';
      end if;
      if level.mode = 'catcher' then
        event_key := event->>'runtimeId';
        if event_key is null or event_key !~ '^[0-9]+$' or event_key = any(seen_ids) then
          raise exception 'Invalid Catcher item identifier' using errcode = '22023';
        end if;
        seen_ids := array_append(seen_ids, event_key);
      end if;
      if published_catalog is null then
        select case level.mode when 'catcher' then i.catcher_bin else i.maze_bin end
        into expected from ecosort_private.campaign_items i where i.item_id = event->>'itemId';
      else
        expected := published_catalog->'items'->(event->>'itemId')->>
          (case level.mode when 'catcher' then 'category' else 'mazeBin' end);
      end if;
      selected := event->>'selected';
      if expected is null or (selected is not null and not (
        case level.mode when 'catcher' then selected in ('biodegradable','recyclable','residual','special')
          else selected in ('paper','organic','plastic','glass','metal') end
      )) then
        raise exception 'Invalid sorting destination' using errcode = '22023';
      end if;
      outcome := case when selected = expected then 'correct'
        when selected is not null then 'incorrect'
        when level.mode = 'catcher' then 'missed' else 'unfinished' end;
      selected_outcome := event->>'outcome';
    end if;
    if outcome is distinct from selected_outcome then
      raise exception 'Gameplay evidence does not match its result' using errcode = '22023';
    end if;
    case outcome
      when 'correct' then
        correct_count := correct_count + 1;
        combo := combo + 1;
        select coalesce((select value::numeric from jsonb_each_text(scoring->'combo')
          where key::integer <= combo order by key::integer desc limit 1), 1) into multiplier;
        score := score + round((scoring->>'correct')::integer * multiplier)::integer;
      when 'incorrect' then
        wrong_count := wrong_count + 1;
        combo := 0;
        lives := lives - (scoring->>'incorrectLifeCost')::integer;
        score := greatest(0, score - (scoring->>'incorrectPenalty')::integer
          + case when parts > 1 and (rules->>'partial')::boolean
            then (scoring->>'correct')::integer * correct_parts / parts else 0 end);
      when 'missed' then
        missing_count := missing_count + 1;
        combo := 0;
        score := greatest(0, score - (scoring->>'missedPenalty')::integer);
        lives := lives - (scoring->>'missedLifeCost')::integer;
      else
        missing_count := missing_count + 1;
        if outcome = 'unfinished' and event_position + 1 <> event_count then
          raise exception 'Invalid unfinished delivery' using errcode = '22023';
        end if;
    end case;
    if (event->>case level.mode when 'quiz' then 'points' else 'scoreChange' end)::integer
        is distinct from score - score_before then
      raise exception 'Invalid action score' using errcode = '22023';
    end if;
    event_position := event_position + 1;
  end loop;

  accuracy_total := correct_count + wrong_count
    + case when level.mode = 'catcher' then missing_count else 0 end;
  accuracy_percent := coalesce(100.0 * correct_count / nullif(accuracy_total, 0), 0);
  passed := lives > 0 and score >= (rules->>'score')::integer
    and accuracy_percent >= (rules->>'accuracy')::numeric
    and correct_count >= (rules->>'minimumCorrect')::integer
    and case level.mode
      when 'catcher' then event_count >= (rules->>'minimumProcessed')::integer
      when 'quiz' then missing_count = 0 else true end;
  if completed is distinct from passed then
    raise exception 'Session status does not match campaign objectives' using errcode = '22023';
  end if;
  if not completed and lives > 0
      and not (level.mode = 'quiz' and missing_count = 0)
      and not coalesce(duration >= (rules->>'seconds')::integer * 1000, false) then
    raise exception 'Session ended before a terminal result' using errcode = '22023';
  end if;
  if passed then
    score := score + round((scoring->>'accuracyBonus')::integer * accuracy_percent / 100)::integer;
    stars := 1;
    if level.mode = 'quiz' then
      stars := case when correct_count = event_count then 3
        when accuracy_percent >= 85 and lives >= 2 then 2 else 1 end;
    else
      for threshold in select value from jsonb_array_elements(rules->'stars') loop
        star_index := star_index + 1;
        if score >= (threshold->>0)::integer and accuracy_percent >= (threshold->>1)::numeric
            and lives >= (threshold->>2)::integer then
          stars := star_index;
        end if;
      end loop;
    end if;
  end if;
  if score is distinct from (submission->>'score')::integer
      or stars is distinct from (submission->>'stars')::integer
      or lives is distinct from (payload->>case when level.mode = 'quiz' then 'energy'
        else 'remainingLives' end)::integer
      or (level.mode <> 'quiz' and (
        correct_count is distinct from (payload->>'correct')::integer
        or wrong_count is distinct from (payload->>'incorrect')::integer
        or missing_count is distinct from (payload->>case when level.mode = 'maze' then 'unfinished'
          else 'missed' end)::integer
      )) then
    raise exception 'Campaign totals do not match gameplay evidence' using errcode = '22023';
  end if;

  select coalesce((
    select p.attempts from ecosort_private.campaign_progress p
    where p.player_id = player and p.level_id = level.level_id
  ), 0) + 1 into attempt;
  xp := case when completed and not exists (
    select 1 from ecosort_private.campaign_progress p
    where p.player_id = player and p.level_id = level.level_id and p.first_clear_at is not null
  ) then level.clear_xp else 0 end;

  response_receipt := jsonb_build_object(
    'id', session_key, 'levelId', level.level_id, 'score', score, 'stars', stars,
    'completed', completed, 'at', wall_end, 'xp', xp,
    'result', (payload - 'dailyEligible') || jsonb_build_object(
      'startedAt', wall_start, 'accuracy', round(accuracy_percent, 2), 'attempt', attempt
    )
  );
  insert into ecosort_private.campaign_sessions (
    player_id, session_id, level_id, completed, started_at, ended_at, duration_ms,
    score, correct, incorrect, unanswered, accuracy, accuracy_total, stars, xp,
    attempt_number, submission, receipt
  ) values (
    player, session_key, level.level_id, completed, wall_start, wall_end, duration,
    score, correct_count, wrong_count, missing_count, round(accuracy_percent, 2),
    accuracy_total, stars, xp, attempt, submission, response_receipt
  );
  insert into ecosort_private.campaign_progress as p values (
    player, level.level_id, attempt, case when completed then wall_end end, score, stars, xp
  ) on conflict (player_id, level_id) do update set
    attempts = excluded.attempts,
    first_clear_at = least(p.first_clear_at, excluded.first_clear_at),
    best_score = greatest(p.best_score, excluded.best_score),
    best_stars = greatest(p.best_stars, excluded.best_stars),
    xp = p.xp + excluded.xp;
  return response_receipt;
exception when invalid_text_representation or invalid_datetime_format
    or datetime_field_overflow or numeric_value_out_of_range then
  raise exception 'Invalid campaign result values' using errcode = '22023';
end;
$$;

create or replace view ecosort_private.archive_specimen_evidence as
with campaign as (
  select s.player_id, s.ended_at as observed_at, l.mode, s.receipt->'result' as payload
  from ecosort_private.campaign_sessions s
  join ecosort_private.campaign_levels l on l.level_id = s.level_id
), campaign_quiz as (
  select s.player_id, s.observed_at, q.question_id, q.rules, outcome
  from campaign s
  cross join lateral jsonb_array_elements(s.payload->'outcomes') evidence(outcome)
  join ecosort_private.campaign_questions q on q.question_id = outcome->>'questionId'
    and q.version = (outcome->>'version')::integer
  where s.mode = 'quiz' and outcome->>'mark' in ('correct', 'incorrect')
), pilot as (
  select a.player_id, a.submitted_at as observed_at, a.snapshot, a.response, a.correct
  from ecosort_private.quiz_attempts a where a.submitted_at is not null and a.correct is not null
), evidence as (
  select s.player_id, s.observed_at, activity->>'itemId' as item_id,
    case activity->>'outcome' when 'correct' then true when 'incorrect' then false end as correct
  from campaign s
  cross join lateral jsonb_array_elements(s.payload->(
    case s.mode when 'catcher' then 'events' when 'maze' then 'deliveries' end
  )) actions(activity)
  where s.mode in ('catcher', 'maze')
  union all
  select player_id, observed_at, coalesce(rules->>'itemId',substring(question_id from position('-' in question_id) + 1)),
    outcome->>'mark' = 'correct'
  from campaign_quiz where rules->>'kind' in ('visual', 'material')
  union all
  select q.player_id, q.observed_at, pair.key, pair.value = q.outcome->'response'->pair.key
  from campaign_quiz q
  cross join lateral jsonb_each(
    case when q.rules->>'kind' = 'matching' then q.rules->'answer' else '{}'::jsonb end
  ) pair
  union all
  select player_id, observed_at, snapshot->>'itemId', correct
  from pilot where snapshot->>'kind' in ('visual', 'material')
  union all
  select p.player_id, p.observed_at, pair.key, pair.value = p.response->pair.key
  from pilot p
  cross join lateral jsonb_each(
    case when p.snapshot->>'kind' = 'matching' then p.snapshot #> '{task,answers}' else '{}'::jsonb end
  ) pair
  where p.response ? pair.key
)
select e.player_id, e.item_id, count(*) encounters, count(e.correct) attempts,
  count(*) filter (where e.correct) correct, max(e.observed_at) last_seen,
  count(e.correct) >= 5 and count(*) filter (where e.correct) >= 3
    and count(*) filter (where e.correct) * 5 >= count(e.correct) * 4 as mastered
from evidence e join auth.users u on u.id = e.player_id
where e.item_id ~ '^[a-z0-9][a-z0-9_-]{0,63}$' and u.is_anonymous is not true
  and not exists (select 1 from ecosort_private.admins a where a.user_id = e.player_id)
group by e.player_id, e.item_id;


revoke all on function public.ecosort_game_admin(text), public.ecosort_game_admin_save(text,jsonb),
  public.ecosort_campaign_config(text), ecosort_private.level_integer(jsonb,text,integer,integer),
  ecosort_private.normalize_level(ecosort_private.campaign_levels,jsonb)
  from public, anon, authenticated;
grant execute on function public.ecosort_game_admin(text), public.ecosort_game_admin_save(text,jsonb) to authenticated;
grant execute on function public.ecosort_campaign_config(text) to anon, authenticated;

commit;
