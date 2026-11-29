begin;

create index if not exists quiz_attempts_player_submissions_idx
  on ecosort_private.quiz_attempts (player_id, submitted_at desc)
  where submitted_at is not null;

create view ecosort_private.player_roster as
select u.id,
  jsonb_build_object(
    'id', u.id,
    'fullName', coalesce(nullif(btrim(u.raw_user_meta_data->>'full_name'), ''), 'Player'),
    'username', coalesce(nullif(btrim(u.raw_user_meta_data->>'username'), ''), ''),
    'email', u.email,
    'status', case
      when u.banned_until > now() then 'suspended'
      when u.email_confirmed_at is null then 'pending'
      else 'active'
    end,
    'registeredAt', to_char(u.created_at at time zone 'UTC', 'Mon DD, YYYY'),
    'lastActiveAt', greatest(u.last_sign_in_at, activity.last_answer),
    'quizAttempts', activity.attempts
  ) as player
from auth.users u
cross join lateral (
  select count(*) as attempts, max(a.submitted_at) as last_answer
  from ecosort_private.quiz_attempts a
  where a.player_id = u.id and a.submitted_at is not null
) activity
where u.email is not null
  and u.is_anonymous is not true
  and not exists (select 1 from ecosort_private.admins ad where ad.user_id = u.id);

revoke all on ecosort_private.player_roster from public, anon, authenticated;

create function public.ecosort_players_admin_roster() returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_quiz_admin();
  return jsonb_build_object('players', coalesce((
    select jsonb_agg(r.player order by r.id) from ecosort_private.player_roster r
  ), '[]'::jsonb), 'canExport', true);
end;
$$;

create function public.ecosort_players_admin_profile(player_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  player_record jsonb;
  history jsonb;
  performance jsonb;
begin
  perform ecosort_private.require_quiz_admin();
  select r.player into player_record from ecosort_private.player_roster r where r.id = player_id;
  if not found then
    raise exception 'Player unavailable' using errcode = 'P0002';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'title', a.snapshot->>'prompt',
    'fields', jsonb_build_object(
      'Mode', 'Online quiz pilot', 'Question ID', a.question_id,
      'Result', case when a.correct then 'Correct' else 'Incorrect' end,
      'Submitted (UTC)', to_char(a.submitted_at at time zone 'UTC', 'YYYY-MM-DD HH24:MI:SS')
    )
  ) order by a.submitted_at desc, a.id), '[]'::jsonb)
  into history from (
    select x.id, x.snapshot, x.question_id, x.correct, x.submitted_at
    from ecosort_private.quiz_attempts x
    where x.player_id = ecosort_players_admin_profile.player_id and x.submitted_at is not null
    order by x.submitted_at desc, x.id limit 100
  ) a;

  select case when count(*) = 0 then '[]'::jsonb else jsonb_build_array(jsonb_build_object(
    'title', 'Online quiz pilot', 'fields', jsonb_build_object(
      'Quiz attempts', count(*), 'Correct', count(*) filter (where a.correct),
      'Incorrect', count(*) filter (where not a.correct),
      'Accuracy', round(100.0 * count(*) filter (where a.correct) / count(*), 1)::text || '%'
    )
  )) end into performance
  from ecosort_private.quiz_attempts a
  where a.player_id = ecosort_players_admin_profile.player_id and a.submitted_at is not null;

  return jsonb_build_object('player', player_record, 'sections', jsonb_build_object(
    'gameHistory', history, 'performance', performance
  ));
end;
$$;

revoke all on function public.ecosort_players_admin_roster(),
  public.ecosort_players_admin_profile(uuid) from public, anon, authenticated;
grant execute on function public.ecosort_players_admin_roster(),
  public.ecosort_players_admin_profile(uuid) to authenticated;

commit;
