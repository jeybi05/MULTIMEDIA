-- The API exposes functions only. Answer keys and session state remain private.
create schema ecosort_private;
revoke all on schema ecosort_private from public, anon, authenticated;

create table ecosort_private.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

create table ecosort_private.quiz_questions (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9_-]{0,79}$'),
  record jsonb not null,
  version integer not null default 1 check (version > 0),
  check (jsonb_typeof(record) = 'object'),
  check ((record->>'status' in ('Draft', 'Published', 'Archived')) is true),
  check ((record->>'kind' in ('visual', 'material', 'truth', 'scenario', 'matching', 'sequence')) is true),
  check (coalesce(length(btrim(record->>'prompt')), 0) > 0),
  check ((jsonb_typeof(record->'task') = 'object') is true)
);

create table ecosort_private.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references auth.users(id) on delete cascade,
  question_id text not null references ecosort_private.quiz_questions(id),
  question_version integer not null,
  snapshot jsonb not null,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  response jsonb,
  response_label text,
  correct boolean
);

create index quiz_attempts_question_idx on ecosort_private.quiz_attempts (question_id);
alter table ecosort_private.admins enable row level security;
alter table ecosort_private.quiz_questions enable row level security;
alter table ecosort_private.quiz_attempts enable row level security;

create function ecosort_private.require_quiz_admin() returns void
language plpgsql security invoker set search_path = '' as $$
begin
  if not exists (select 1 from ecosort_private.admins where user_id = auth.uid()) then
    raise exception 'Administrator access required' using errcode = '42501';
  end if;
end;
$$;

-- Project fields explicitly so author-supplied metadata cannot leak an answer.
create function ecosort_private.quiz_options(source jsonb, shuffle boolean default false) returns jsonb
language sql volatile set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', item->>'id', 'label', item->>'label')
    order by case when shuffle then random() else position::double precision end), '[]'::jsonb)
  from jsonb_array_elements(case when jsonb_typeof(source) = 'array' then source else '[]'::jsonb end)
    with ordinality as entries(item, position);
$$;

create function ecosort_private.valid_quiz_choices(source jsonb) returns boolean
language sql immutable set search_path = '' as $$
  select count(*) >= 2
    and count(distinct item->>'id') = count(*)
    and coalesce(bool_and(coalesce(length(btrim(item->>'id')), 0) > 0
      and coalesce(length(btrim(item->>'label')), 0) > 0), false)
  from jsonb_array_elements(case when jsonb_typeof(source) = 'array' then source else '[]'::jsonb end) as entries(item);
$$;

create function public.ecosort_quiz_admin_bank() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare result jsonb;
begin
  perform ecosort_private.require_quiz_admin();
  select coalesce(jsonb_object_agg(q.id, q.record || jsonb_build_object(
    'id', q.id, 'version', q.version, 'analytics', jsonb_build_object(
      'attempts', totals.attempts, 'correct', totals.correct,
      'incorrect', totals.attempts - totals.correct, 'incorrectResponses', misses.responses
    )
  )), '{}'::jsonb) into result
  from ecosort_private.quiz_questions q
  cross join lateral (
    select count(*) as attempts, count(*) filter (where a.correct) as correct
    from ecosort_private.quiz_attempts a where a.question_id = q.id and a.submitted_at is not null
  ) totals
  cross join lateral (
    select coalesce(jsonb_agg(jsonb_build_object('label', x.label, 'count', x.total)
      order by x.total desc, x.label), '[]'::jsonb) as responses
    from (
      select a.response_label as label, count(*) as total
      from ecosort_private.quiz_attempts a
      where a.question_id = q.id and a.correct = false
      group by 1 order by total desc, label limit 5
    ) x
  ) misses;
  return jsonb_build_object('canEdit', true, 'questions', result);
end;
$$;

create function public.ecosort_quiz_save(question_id text, expected_version integer, question jsonb) returns integer
language plpgsql security definer set search_path = '' as $$
declare
  saved_version integer;
  task jsonb := question->'task';
  kind text := question->>'kind';
  ids jsonb;
begin
  perform ecosort_private.require_quiz_admin();
  if question ? 'id' and question->>'id' is distinct from question_id then
    raise exception 'Question ID must stay the same' using errcode = '22023';
  end if;
  if question->>'status' = 'Published' then
    if coalesce(length(btrim(question->>'explanation')), 0) = 0 then
      raise exception 'Published questions require an explanation' using errcode = '22023';
    end if;
    if kind = 'sequence' then
      if not ecosort_private.valid_quiz_choices(task->'steps')
        or jsonb_typeof(task->'acceptedOrders') is distinct from 'array' then
        raise exception 'A sequence requires steps and an accepted order' using errcode = '22023';
      end if;
      select jsonb_agg(item->'id') into ids from jsonb_array_elements(task->'steps') item;
      if jsonb_array_length(task->'acceptedOrders') = 0 or exists (
        select 1 from jsonb_array_elements(task->'acceptedOrders') as ord(value)
        where case when jsonb_typeof(value) = 'array'
          then jsonb_array_length(value) <> jsonb_array_length(ids) or not (value @> ids)
          else true end
      ) then raise exception 'Each order must include every step once' using errcode = '22023'; end if;
    else
      if not ecosort_private.valid_quiz_choices(task->'options') then
        raise exception 'At least two distinct choices are required' using errcode = '22023';
      end if;
      if kind = 'matching' then
        if jsonb_typeof(task->'answers') is distinct from 'object' then
          raise exception 'Matching requires an answer map' using errcode = '22023';
        end if;
        if (select count(*) from jsonb_each(task->'answers')) < 2 or exists (
          select 1 from jsonb_each(task->'answers') pair
          where not exists (select 1 from jsonb_array_elements(task->'options') opt where opt->'id' = pair.value)
        ) then raise exception 'Select a destination for each specimen' using errcode = '22023'; end if;
      elsif not exists (select 1 from jsonb_array_elements(task->'options') opt where opt->'id' = task->'answer') then
        raise exception 'The answer must match an available choice' using errcode = '22023';
      end if;
    end if;
  end if;
  if expected_version is null then
    insert into ecosort_private.quiz_questions(id, record)
    values (question_id, question - 'id' - 'version' - 'analytics')
    on conflict do nothing returning version into saved_version;
  else
    update ecosort_private.quiz_questions
    set record = question - 'id' - 'version' - 'analytics', version = version + 1
    where id = question_id and version = expected_version returning version into saved_version;
  end if;
  if saved_version is null then
    raise exception 'Refresh the question before saving again' using errcode = '40001';
  end if;
  return saved_version;
end;
$$;

-- Single-question connection pilot. The mobile campaign will use a separate round selector.
create function public.ecosort_quiz_start(question_id text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  player uuid := auth.uid();
  question ecosort_private.quiz_questions%rowtype;
  attempt uuid;
  task jsonb;
  kind text;
  option_field text;
  option_tokens jsonb;
  tokenized_options jsonb;
  tokenized_answers jsonb;
begin
  if player is null then raise exception 'Sign in first' using errcode = '42501'; end if;
  select * into question from ecosort_private.quiz_questions q
    where q.id = question_id and q.record->>'status' = 'Published';
  if not found then raise exception 'Published question unavailable' using errcode = 'P0002'; end if;
  task := question.record->'task';
  kind := question.record->>'kind';
  -- Bundled IDs such as action-0 and step-0 encode hints about the answer.
  -- Use per-attempt opaque IDs for choices, destinations, and steps.
  option_field := case when kind = 'sequence' then 'steps' else 'options' end;
  select jsonb_object_agg(item->>'id', gen_random_uuid()) into option_tokens
    from jsonb_array_elements(task->option_field) item;
  select jsonb_agg(jsonb_build_object('id', option_tokens->(item->>'id'), 'label', item->>'label')
    order by position) into tokenized_options
    from jsonb_array_elements(task->option_field) with ordinality as entries(item, position);
  task := jsonb_set(task, array[option_field], tokenized_options);
  if kind = 'sequence' then
    select jsonb_agg((select jsonb_agg(option_tokens->step_id order by step_position)
        from jsonb_array_elements_text(accepted.value) with ordinality as steps(step_id, step_position))
        order by accepted.position) into tokenized_answers
      from jsonb_array_elements(task->'acceptedOrders') with ordinality as accepted(value, position);
    task := jsonb_set(task, '{acceptedOrders}', tokenized_answers);
  elsif kind = 'matching' then
    select jsonb_object_agg(specimen_id, option_tokens->destination) into tokenized_answers
      from jsonb_each_text(task->'answers') as pairs(specimen_id, destination);
    task := jsonb_set(task, '{answers}', tokenized_answers);
  else
    task := jsonb_set(task, '{answer}', option_tokens->(task->>'answer'));
  end if;
  insert into ecosort_private.quiz_attempts (player_id, question_id, question_version, snapshot)
    values (player, question.id, question.version, jsonb_set(question.record, '{task}', task)) returning id into attempt;
  return jsonb_build_object('attemptId', attempt, 'questionId', question.id, 'kind', kind,
    'prompt', question.record->>'prompt', 'image', question.record->>'image', 'itemId', question.record->>'itemId',
    'options', ecosort_private.quiz_options(task->'options', kind <> 'truth'),
    'steps', ecosort_private.quiz_options(task->'steps', true),
    'specimenIds', case when kind = 'matching' then (
      select jsonb_agg(specimen order by random()) from jsonb_object_keys(task->'answers') specimen
    ) else '[]'::jsonb end);
end;
$$;

create function public.ecosort_quiz_submit(attempt_id uuid, answer jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  attempt ecosort_private.quiz_attempts%rowtype;
  task jsonb;
  kind text;
  graded boolean;
  ids jsonb;
  label text;
begin
  select * into attempt from ecosort_private.quiz_attempts a
    where a.id = attempt_id and a.player_id = auth.uid() and a.submitted_at is null
      and a.started_at > now() - interval '1 hour' for update;
  if not found then raise exception 'Attempt unavailable' using errcode = 'P0002'; end if;
  task := attempt.snapshot->'task';
  kind := attempt.snapshot->>'kind';
  if kind = 'sequence' then
    select jsonb_agg(item->'id') into ids from jsonb_array_elements(task->'steps') item;
    if jsonb_typeof(answer) is distinct from 'array' then
      raise exception 'Provide an ordered list of step IDs' using errcode = '22023';
    end if;
    if jsonb_array_length(answer) <> jsonb_array_length(ids) or not (answer @> ids) then
      raise exception 'Each step must appear exactly once' using errcode = '22023';
    end if;
    graded := exists (select 1 from jsonb_array_elements(task->'acceptedOrders') ord where ord = answer);
    select string_agg(step->>'label', ' → ' order by position) into label
      from jsonb_array_elements(answer) with ordinality as entries(token, position)
      join lateral jsonb_array_elements(task->'steps') step on step->'id' = token;
  elsif kind = 'matching' then
    if jsonb_typeof(answer) is distinct from 'object' then
      raise exception 'Provide a specimen-to-destination mapping' using errcode = '22023';
    end if;
    if (select count(*) from jsonb_each(answer)) <> (select count(*) from jsonb_each(task->'answers'))
      or exists (select 1 from jsonb_each(answer) pair where not (task->'answers' ? pair.key)
        or not exists (select 1 from jsonb_array_elements(task->'options') opt where opt->'id' = pair.value)) then
      raise exception 'Match every specimen to an available destination' using errcode = '22023';
    end if;
    graded := task->'answers' = answer;
    select string_agg(pair.key || ' → ' || (opt->>'label'), ', ' order by pair.key) into label
      from jsonb_each(answer) pair
      join lateral jsonb_array_elements(task->'options') opt on opt->'id' = pair.value;
  else
    if not exists (select 1 from jsonb_array_elements(task->'options') opt where opt->'id' = answer) then
      raise exception 'Select an available choice' using errcode = '22023';
    end if;
    graded := task->'answer' = answer;
    select opt->>'label' into label from jsonb_array_elements(task->'options') opt where opt->'id' = answer;
  end if;
  update ecosort_private.quiz_attempts set submitted_at = now(), response = answer, response_label = label, correct = graded
    where id = attempt.id;
  return jsonb_build_object('correct', graded, 'explanation', attempt.snapshot->>'explanation');
end;
$$;

revoke all on function public.ecosort_quiz_admin_bank(), public.ecosort_quiz_save(text, integer, jsonb),
  public.ecosort_quiz_start(text), public.ecosort_quiz_submit(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.ecosort_quiz_admin_bank(), public.ecosort_quiz_save(text, integer, jsonb),
  public.ecosort_quiz_start(text), public.ecosort_quiz_submit(uuid, jsonb) to authenticated;
