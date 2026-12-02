begin;

create function public.ecosort_game_statistics(mode_id text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  if mode_id is null or mode_id not in ('catcher', 'maze', 'quiz') then
    raise exception 'Unknown game mode' using errcode = '22023';
  end if;

  return (
    with sessions as materialized (
      select cursor_id, level_id, title, received_at, completed, score,
        accuracy, accuracy_total, duration_ms, receipt->'result' as result
      from ecosort_private.analytics_sessions
      where mode = mode_id and received_at >= now() - interval '30 days'
    ),
    levels as (
      select level_id, title, count(*) as count
      from sessions group by level_id, title
      order by count desc, level_id limit 5
    ),
    mistakes as (
      select case when mode_id = 'quiz'
          then event->>'questionId' else event->>'itemId' end as item_id,
        count(*) as count
      from sessions
      cross join lateral jsonb_array_elements(
        result->(case mode_id when 'catcher' then 'events'
          when 'maze' then 'deliveries' else 'outcomes' end)
      ) as action(event)
      where event->>'outcome' in ('incorrect', 'missed', 'unfinished')
        or (mode_id = 'quiz' and event->>'mark' in ('incorrect', 'unanswered'))
      group by 1
      order by count desc, item_id
      limit 5
    ),
    recent as (
      select cursor_id, title, received_at, completed, score
      from sessions order by received_at desc, cursor_id desc limit 5
    )
    select jsonb_build_object(
      'totalAttempts', count(*),
      'completedSessions', count(*) filter (where completed),
      'failedSessions', count(*) filter (where not completed),
      'averageScore', round(avg(score), 1),
      'averageAccuracy', round(avg(accuracy) filter (where accuracy_total > 0), 1),
      'averageDurationSeconds', round(avg(duration_ms) / 1000, 1),
      'popularLevels', coalesce((
        select jsonb_agg(jsonb_build_object('title', l.title, 'count', l.count)
          order by l.count desc, l.level_id)
        from levels l
      ), '[]'::jsonb),
      'commonMistakes', coalesce((
        select jsonb_agg(jsonb_build_object(
          'title', coalesce(w.published->>'name', m.item_id), 'count', m.count
        ) order by m.count desc, m.item_id)
        from mistakes m left join ecosort_private.waste_items w
          on mode_id <> 'quiz' and w.id = m.item_id
      ), '[]'::jsonb),
      'recentActivity', coalesce((
        select jsonb_agg(jsonb_build_object(
          'title', r.title, 'occurredAt', r.received_at,
          'detail', (case when r.completed then 'Cleared' else 'Failed' end)
            || ' · ' || r.score || ' points'
        ) order by r.received_at desc, r.cursor_id desc)
        from recent r
      ), '[]'::jsonb)
    )
    from sessions
  );
end;
$$;

revoke all on function public.ecosort_game_statistics(text) from public, anon, authenticated;
grant execute on function public.ecosort_game_statistics(text) to authenticated;

commit;
