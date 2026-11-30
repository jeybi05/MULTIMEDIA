begin;

create table ecosort_private.player_admin_actions (
  id uuid primary key,
  player_id uuid not null,
  actor_id uuid not null,
  action text not null check (action in ('suspend', 'reactivate', 'requestCorrection', 'reviewCorrection')),
  reason text not null check (char_length(reason) between 1 and 1000),
  area text,
  evidence_reference text,
  request_id uuid references ecosort_private.player_admin_actions(id),
  decision text check (decision in ('Approved for authorized repair', 'Rejected')),
  before_state jsonb,
  after_state jsonb,
  recorded_at timestamptz not null default clock_timestamp()
);
create index player_admin_actions_player_idx
  on ecosort_private.player_admin_actions (player_id, recorded_at desc, id);
create unique index player_admin_actions_one_review
  on ecosort_private.player_admin_actions (request_id) where action = 'reviewCorrection';
alter table ecosort_private.player_admin_actions enable row level security;
revoke all on ecosort_private.player_admin_actions from public, anon, authenticated;

-- A suspended or revoked session cannot use an existing access token for
-- authenticated EcoSort operations, including after the account is reactivated.
create function ecosort_private.active_player_session(account_id uuid)
returns boolean language sql stable set search_path = '' as $$
  select exists (
    select 1 from auth.users u
    join auth.sessions s on s.user_id = u.id
    where u.id = account_id
      and s.id = case when auth.jwt()->>'session_id' ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$'
        then (auth.jwt()->>'session_id')::uuid end
      and u.is_anonymous is not true
      and u.email_confirmed_at is not null
      and (u.banned_until is null or u.banned_until <= now())
  );
$$;

create function ecosort_private.require_player_admin()
returns void language plpgsql stable set search_path = '' as $$
begin
  perform ecosort_private.require_quiz_admin();
  if not ecosort_private.active_player_session(auth.uid()) then
    raise exception 'Active administrator session required' using errcode = '42501';
  end if;
end;
$$;

create or replace function ecosort_private.require_campaign_player(expected_player uuid)
returns uuid language plpgsql stable set search_path = '' as $$
declare
  player uuid := auth.uid();
begin
  if player is null or player is distinct from expected_player
      or not ecosort_private.active_player_session(player) then
    raise exception 'Active player session required' using errcode = '42501';
  end if;
  return player;
end;
$$;

alter function public.ecosort_quiz_start(text) set schema ecosort_private;
alter function public.ecosort_quiz_submit(uuid, jsonb) set schema ecosort_private;

create function public.ecosort_quiz_start(question_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_campaign_player(auth.uid());
  return ecosort_private.ecosort_quiz_start(question_id);
end;
$$;

create function public.ecosort_quiz_submit(attempt_id uuid, answer jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_campaign_player(auth.uid());
  return ecosort_private.ecosort_quiz_submit(attempt_id, answer);
end;
$$;

create function public.ecosort_players_admin_action(
  target_player uuid, operation_id uuid, action_name text, details jsonb
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid();
  target auth.users%rowtype;
  existing ecosort_private.player_admin_actions%rowtype;
  request ecosort_private.player_admin_actions%rowtype;
  reason text := btrim(details->>'reason');
  area text := details->>'area';
  evidence text := btrim(details->>'reference');
  correction_id uuid;
  decision text := details->>'decision';
  suspended_until timestamptz;
  before_state jsonb;
  after_state jsonb;
begin
  perform ecosort_private.require_player_admin();

  if target_player is null or operation_id is null
      or action_name is null
      or action_name not in ('suspend', 'reactivate', 'requestCorrection', 'reviewCorrection')
      or jsonb_typeof(details) is distinct from 'object'
      or pg_column_size(details) > 8192
      or jsonb_typeof(details->'reason') is distinct from 'string'
      or not coalesce(char_length(reason) between 1 and 1000, false) then
    raise exception 'Invalid administrative action' using errcode = '22023';
  end if;

  select u.* into target from auth.users u
  where u.id = target_player and u.email is not null and u.is_anonymous is not true
  for update;
  if not found or target.id = actor
      or exists (select 1 from ecosort_private.admins a where a.user_id = target.id) then
    raise exception 'Player unavailable for this action' using errcode = '42501';
  end if;

  if action_name = 'requestCorrection' then
    if details - array['reason', 'area', 'reference'] <> '{}'::jsonb
        or not coalesce(area in ('Scores', 'XP', 'Stars', 'EcoCoins', 'Ownership', 'Progression'), false)
        or jsonb_typeof(details->'reference') is distinct from 'string'
        or not coalesce(char_length(evidence) between 1 and 200, false) then
      raise exception 'A correction area and evidence reference are required' using errcode = '22023';
    end if;
    decision := null;
  elsif action_name = 'reviewCorrection' then
    correction_id := (details->>'requestId')::uuid;
    if details - array['reason', 'requestId', 'decision'] <> '{}'::jsonb
        or correction_id is null
        or not coalesce(decision in ('Approved for authorized repair', 'Rejected'), false) then
      raise exception 'A correction request and decision are required' using errcode = '22023';
    end if;
    area := null;
    evidence := null;
  else
    if details - 'reason' <> '{}'::jsonb then
      raise exception 'Unexpected account moderation fields' using errcode = '22023';
    end if;
    area := null;
    evidence := null;
    decision := null;
  end if;

  select a.* into existing from ecosort_private.player_admin_actions a where a.id = operation_id;
  if found then
    if existing.actor_id <> actor or existing.player_id <> target_player
        or existing.action <> action_name or existing.reason <> reason
        or existing.area is distinct from area or existing.evidence_reference is distinct from evidence
        or existing.request_id is distinct from correction_id or existing.decision is distinct from decision then
      raise exception 'Operation identifier already used' using errcode = '23505';
    end if;
    return jsonb_build_object('actionId', existing.id);
  end if;

  if action_name = 'suspend' or action_name = 'reactivate' then
    if (action_name = 'suspend') = coalesce(target.banned_until > now(), false) then
      raise exception 'Account status already changed' using errcode = '22023';
    end if;
    -- Use a finite timestamp compatible with GoTrue. The workspace can reactivate earlier.
    suspended_until := case when action_name = 'suspend' then now() + interval '100 years' end;
    before_state := jsonb_build_object('suspendedUntil', target.banned_until);
    after_state := jsonb_build_object('suspendedUntil', suspended_until);
    update auth.users set banned_until = suspended_until
    where id = target.id;
    if action_name = 'suspend' then
      delete from auth.sessions where user_id = target.id;
    end if;
  elsif action_name = 'reviewCorrection' then
    select a.* into request from ecosort_private.player_admin_actions a
    where a.id = correction_id and a.player_id = target_player and a.action = 'requestCorrection';
    if not found or request.actor_id = actor then
      raise exception 'Correction requires a different authorized reviewer' using errcode = '42501';
    end if;
  end if;

  insert into ecosort_private.player_admin_actions (
    id, player_id, actor_id, action, reason, area, evidence_reference,
    request_id, decision, before_state, after_state
  ) values (
    operation_id, target_player, actor, action_name, reason, area, evidence,
    correction_id, decision, before_state, after_state
  );
  return jsonb_build_object('actionId', operation_id);
exception when invalid_text_representation then
  raise exception 'Invalid correction request identifier' using errcode = '22023';
end;
$$;

create or replace function ecosort_private.campaign_player_record(actor uuid, base jsonb)
returns jsonb language sql stable set search_path = '' as $$
  select base || jsonb_build_object(
    'registeredAt', to_char(u.created_at at time zone 'UTC', 'YYYY-MM-DD'),
    'emailVerified', u.email_confirmed_at is not null,
    'gamesPlayed', metrics.attempts,
    'xp', metrics.xp,
    'level', metrics.xp / 500 + 1,
    'rank', case when metrics.xp >= 10000 then 'Eco Legend'
      when metrics.xp >= 8000 then 'Eco Champion'
      when metrics.xp >= 6000 then 'Earth Protector'
      when metrics.xp >= 4000 then 'Nature Guardian'
      when metrics.xp >= 2500 then 'Waste Specialist'
      when metrics.xp >= 1000 then 'Eco Explorer'
      else 'Eco Rookie' end,
    'stars', metrics.stars,
    'bestScore', metrics.best_score,
    'lastActiveAt', greatest(u.last_sign_in_at, (base->>'lastActiveAt')::timestamptz, (
      select s.ended_at from ecosort_private.campaign_sessions s
      where s.player_id = actor order by s.ended_at desc limit 1
    )),
    'permissions', jsonb_build_array(
      case when u.banned_until > now() then 'reactivate' else 'suspend' end,
      'requestCorrection', 'reviewCorrection'
    )
  )
  from auth.users u
  cross join lateral (
    select coalesce(sum(p.attempts), 0) attempts, coalesce(sum(p.xp), 0) xp,
      coalesce(sum(p.best_stars), 0) stars, max(p.best_score) best_score
    from ecosort_private.campaign_progress p where p.player_id = actor
  ) metrics
  where u.id = actor;
$$;

create or replace function public.ecosort_players_admin_roster()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object('players', coalesce((
    select jsonb_agg(ecosort_private.campaign_player_record(r.id, r.player) order by r.id)
    from ecosort_private.player_roster r
  ), '[]'::jsonb), 'canExport', true);
end;
$$;

alter function public.ecosort_players_admin_profile(uuid) rename to ecosort_players_campaign_profile;
alter function public.ecosort_players_campaign_profile(uuid) set schema ecosort_private;

create function public.ecosort_players_admin_profile(player_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  target uuid := player_id;
  profile jsonb;
  sections jsonb;
  progression jsonb;
  personal_records jsonb;
  learning_progress jsonb;
  account_activity jsonb;
begin
  perform ecosort_private.require_player_admin();
  profile := ecosort_private.ecosort_players_campaign_profile(target);
  sections := profile->'sections';

  select coalesce(jsonb_agg(
    jsonb_set(entry, '{fields,Completed levels}', (
      select coalesce(jsonb_agg(l.level_number order by l.level_number), '[]'::jsonb)
      from ecosort_private.campaign_progress p
      join ecosort_private.campaign_levels l on l.level_id = p.level_id
      where p.player_id = target and p.first_clear_at is not null
        and ecosort_private.campaign_mode_label(l.mode) = entry->>'title'
    )) order by position
  ), '[]'::jsonb) into progression
  from jsonb_array_elements(sections->'progression') with ordinality as progress(entry, position);

  select coalesce(jsonb_agg(jsonb_build_object(
    'title', ecosort_private.campaign_mode_label(r.mode),
    'fields', jsonb_strip_nulls(jsonb_build_object(
      'High score', r.score,
      'Best completed accuracy', r.accuracy::text || '%',
      'Fastest clear (seconds)', round(r.duration / 1000.0, 2),
      'Three-star levels', r.perfect_levels
    ))
  ) order by r.mode), '[]'::jsonb) into personal_records
  from (
    select l.mode, max(s.score) score, max(s.accuracy) filter (where s.completed) accuracy,
      min(s.duration_ms) filter (where s.completed) duration,
      count(distinct s.level_id) filter (where s.stars = 3) perfect_levels
    from ecosort_private.campaign_sessions s
    join ecosort_private.campaign_levels l on l.level_id = s.level_id
    where s.player_id = target group by l.mode
  ) r;

  select coalesce(jsonb_agg(jsonb_build_object(
    'title', case summary.topic
      when 'sorting' then 'Waste segregation' when 'materials' then 'Material recovery'
      when 'organics' then 'Organics' when 'special' then 'Special waste'
      when 'prevention' then 'Waste prevention' when 'coast' then 'Waterways and cleanup'
      when 'collection' then 'Collection systems' end,
    'fields', jsonb_build_object(
      'Answered', summary.answered, 'Correct', summary.correct,
      'Accuracy', round(100.0 * summary.correct / summary.answered, 1)::text || '%',
      'Last answered', summary.last_answered
    )
  ) order by summary.topic), '[]'::jsonb) into learning_progress
  from (
    select q.rules->>'topic' topic, count(*) answered,
      count(*) filter (where outcome->>'mark' = 'correct') correct, max(s.ended_at) last_answered
    from ecosort_private.campaign_sessions s
    join ecosort_private.campaign_levels l on l.level_id = s.level_id and l.mode = 'quiz'
    cross join lateral jsonb_array_elements(s.receipt->'result'->'outcomes') as evidence(outcome)
    join ecosort_private.campaign_questions q
      on q.question_id = outcome->>'questionId' and q.version = (outcome->>'version')::integer
    where s.player_id = target and outcome->>'mark' in ('correct', 'incorrect')
    group by q.rules->>'topic'
  ) summary;

  select coalesce(jsonb_agg(jsonb_build_object(
    'title', case a.action when 'suspend' then 'Account suspended'
      when 'reactivate' then 'Account reactivated' when 'requestCorrection' then 'Correction requested'
      when 'reviewCorrection' then 'Correction reviewed' end,
    'fields', jsonb_strip_nulls(jsonb_build_object(
      'Action ID', a.id, 'Administrator ID', a.actor_id, 'Recorded (UTC)', a.recorded_at,
      'Reason', a.reason, 'Area', a.area, 'Evidence reference', a.evidence_reference,
      'Correction request ID', a.request_id, 'Decision', a.decision,
      'Status', case when a.action = 'requestCorrection' then coalesce(review.decision, 'Pending review') end,
      'Previous suspension until', a.before_state->>'suspendedUntil',
      'New suspension until', a.after_state->>'suspendedUntil'
    ))
  ) order by a.recorded_at desc, a.id), '[]'::jsonb) into account_activity
  from (
    select * from ecosort_private.player_admin_actions event
    where event.player_id = target order by event.recorded_at desc, event.id limit 100
  ) a
  left join ecosort_private.player_admin_actions review
    on review.request_id = a.id and review.action = 'reviewCorrection';

  return jsonb_set(profile, '{sections}', sections || jsonb_build_object(
    'progression', progression, 'personalRecords', personal_records,
    'learningProgress', learning_progress, 'accountActivity', account_activity
  ));
end;
$$;

revoke all on function ecosort_private.active_player_session(uuid),
  ecosort_private.require_player_admin(),
  ecosort_private.ecosort_players_campaign_profile(uuid), ecosort_private.ecosort_quiz_start(text),
  ecosort_private.ecosort_quiz_submit(uuid, jsonb), public.ecosort_quiz_start(text),
  public.ecosort_quiz_submit(uuid, jsonb), public.ecosort_players_admin_action(uuid, uuid, text, jsonb),
  public.ecosort_players_admin_profile(uuid) from public, anon, authenticated;
grant execute on function public.ecosort_quiz_start(text), public.ecosort_quiz_submit(uuid, jsonb),
  public.ecosort_players_admin_action(uuid, uuid, text, jsonb),
  public.ecosort_players_admin_profile(uuid) to authenticated;

commit;
