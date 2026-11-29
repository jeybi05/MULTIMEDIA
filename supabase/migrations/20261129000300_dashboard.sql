begin;

create index if not exists quiz_attempts_submitted_at_idx
  on ecosort_private.quiz_attempts (submitted_at)
  where submitted_at is not null;

create function public.ecosort_admin_dashboard(from_date date, to_date date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  range_start timestamptz := from_date::timestamp at time zone 'UTC';
  range_end timestamptz := (to_date + 1)::timestamp at time zone 'UTC';
  payload jsonb;
begin
  perform ecosort_private.require_quiz_admin();
  if from_date is null or to_date is null or from_date > to_date
    or not isfinite(from_date) or not isfinite(to_date) then
    raise exception 'Select a valid dashboard date range' using errcode = '22023';
  end if;

  with players as (
    select u.id, u.created_at, u.last_sign_in_at,
      coalesce(nullif(btrim(u.raw_user_meta_data->>'full_name'), ''),
        nullif(btrim(u.raw_user_meta_data->>'username'), ''), 'Player') as label
    from auth.users u
    where u.email is not null and u.is_anonymous is not true
      and not exists (select 1 from ecosort_private.admins a where a.user_id = u.id)
  ), registrations as (
    select * from players where created_at >= range_start and created_at < range_end
  ), submissions as (
    select a.id, a.player_id, a.submitted_at, a.correct, a.question_id, p.label
    from ecosort_private.quiz_attempts a join players p on p.id = a.player_id
    where a.submitted_at >= range_start and a.submitted_at < range_end
  ), active_players as (
    select id from players where last_sign_in_at >= range_start and last_sign_in_at < range_end
    union select player_id from submissions
  ), registered_by_day as (
    select (created_at at time zone 'UTC')::date as day, count(*) as total
    from registrations group by 1
  ), submitted_by_day as (
    select (submitted_at at time zone 'UTC')::date as day, count(*) as total
    from submissions group by 1
  )
  select jsonb_build_object(
    'summary', jsonb_strip_nulls(jsonb_build_object(
      'totalRegisteredPlayers', (select count(*) from players),
      'newPlayers', (select count(*) from registrations),
      'activePlayers', (select count(*) from active_players),
      'onlineQuizAttempts', (select count(*) from submissions),
      'onlineQuizAccuracy', (select round(avg(correct::int) * 100, 1) from submissions)
    )),
    'charts', jsonb_build_object(
      'registrations', coalesce((select jsonb_agg(jsonb_build_object('label', day, 'value', total) order by day)
        from registered_by_day), '[]'::jsonb),
      'onlineQuizAttempts', coalesce((select jsonb_agg(jsonb_build_object('label', day, 'value', total) order by day)
        from submitted_by_day), '[]'::jsonb)
    ),
    'activity', jsonb_build_object(
      'registrations', coalesce((select jsonb_agg(jsonb_build_object(
        'title', label, 'detail', 'Player registered', 'occurredAt', created_at
      ) order by created_at desc, id) from (
        select * from registrations order by created_at desc, id limit 20
      ) r), '[]'::jsonb),
      'onlineQuizAttempts', coalesce((select jsonb_agg(jsonb_build_object(
        'title', label, 'detail', question_id || case when correct then ' · Correct' else ' · Incorrect' end,
        'occurredAt', submitted_at
      ) order by submitted_at desc, id) from (
        select * from submissions order by submitted_at desc, id limit 20
      ) s), '[]'::jsonb)
    )
  ) into payload;
  return payload;
end;
$$;

revoke all on function public.ecosort_admin_dashboard(date, date) from public, anon, authenticated;
grant execute on function public.ecosort_admin_dashboard(date, date) to authenticated;

commit;
