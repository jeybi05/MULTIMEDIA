begin;

create function public.ecosort_archive_admin_analytics() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare result jsonb;
begin
  perform ecosort_private.require_quiz_admin();

  with submitted as (
    select a.player_id, a.submitted_at, a.snapshot, a.response, a.correct
    from ecosort_private.quiz_attempts a
    join auth.users u on u.id = a.player_id
    where a.submitted_at is not null and a.correct is not null
      and not coalesce(u.is_anonymous, false)
      and not exists (
        select 1 from ecosort_private.admins admin where admin.user_id = a.player_id
      )
  ), evidence as (
    select player_id, submitted_at, snapshot->>'itemId' item_id, correct
    from submitted
    where snapshot->>'kind' in ('visual', 'material')

    union all

    select a.player_id, a.submitted_at, pair.key,
      pair.value = a.response->pair.key
    from submitted a
    cross join lateral jsonb_each(
      case when a.snapshot->>'kind' = 'matching' then a.snapshot #> '{task,answers}'
      else '{}'::jsonb end
    ) pair
    where a.response ? pair.key
  ), per_player as (
    select player_id, item_id, count(*) attempts, count(*) filter (where correct) correct,
      max(submitted_at) last_seen
    from evidence
    where item_id ~ '^[a-z0-9][a-z0-9_-]{0,63}$'
    group by player_id, item_id
  ), per_specimen as (
    select item_id, count(*) players, sum(attempts) attempts, sum(correct) correct,
      count(*) filter (
        where attempts >= 5 and correct >= 3 and correct * 5 >= attempts * 4
      ) mastered_players,
      max(last_seen) last_seen
    from per_player
    group by item_id
  )
  select jsonb_build_object(
    'players', (select count(distinct player_id) from per_player),
    'masteredPlayers', (select count(distinct player_id) from per_player
      where attempts >= 5 and correct >= 3 and correct * 5 >= attempts * 4),
    'specimens', coalesce(jsonb_agg(jsonb_build_object(
      'id', item_id, 'players', players, 'attempts', attempts,
      'correct', correct, 'masteredPlayers', mastered_players, 'lastSeen', last_seen
    ) order by item_id), '[]'::jsonb)
  ) into result
  from per_specimen;

  return result;
end;
$$;

revoke all on function public.ecosort_archive_admin_analytics() from public, anon, authenticated;
grant execute on function public.ecosort_archive_admin_analytics() to authenticated;

commit;
