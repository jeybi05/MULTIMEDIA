begin;

create index if not exists campaign_sessions_analytics_date
  on ecosort_private.campaign_sessions (received_at);
create index if not exists campaign_sessions_analytics_player_date
  on ecosort_private.campaign_sessions (player_id, received_at);
create index if not exists eco_ledger_analytics_date
  on ecosort_private.eco_ledger (recorded_at);
create index if not exists eco_ownership_analytics_date
  on ecosort_private.eco_ownership (acquired_at);

create view ecosort_private.analytics_players as
select id, created_at, last_sign_in_at,
  coalesce(nullif(btrim(raw_user_meta_data->>'username'), ''), 'Player') as label
from auth.users u
where u.email is not null and u.is_anonymous is not true
  and not exists (select 1 from ecosort_private.admins a where a.user_id = u.id);

create view ecosort_private.analytics_sessions as
select s.*, l.mode, l.stage_id, l.title, l.level_number
from ecosort_private.campaign_sessions s
join ecosort_private.campaign_levels l using (level_id)
join ecosort_private.analytics_players p on p.id = s.player_id
where ecosort_private.reward_campaign_eligible(s.submission)
  and (s.submission #> '{result,abandoned}') is distinct from 'true'::jsonb;

revoke all on ecosort_private.analytics_players, ecosort_private.analytics_sessions
  from public, anon, authenticated;

create or replace function public.ecosort_admin_dashboard(from_date date, to_date date)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  lo timestamptz := from_date::timestamp at time zone 'UTC';
  hi timestamptz := (to_date + 1)::timestamp at time zone 'UTC';
  payload jsonb;
begin
  perform ecosort_private.require_player_admin();
  if from_date is null or to_date is null or not isfinite(from_date)
     or not isfinite(to_date) or from_date > to_date then
    raise exception 'Select a valid dashboard date range' using errcode = '22023';
  end if;

  with players as (select * from ecosort_private.analytics_players),
  registrations as (select * from players where created_at >= lo and created_at < hi),
  rounds as (
    select s.player_id, s.cursor_id, s.level_id, s.mode, s.title, s.level_number,
      s.received_at, s.completed, s.correct, s.accuracy_total, s.xp,
      (received_at at time zone 'UTC')::date as day
    from ecosort_private.analytics_sessions s where received_at >= lo and received_at < hi
  ), pilot as (
    select a.id,a.player_id,a.question_id,a.correct,a.submitted_at
    from ecosort_private.quiz_attempts a join players p on p.id = a.player_id
    where a.submitted_at >= lo and a.submitted_at < hi and a.correct is not null
  ), active as (
    select id as player_id, (last_sign_in_at at time zone 'UTC')::date as day
    from players where last_sign_in_at >= lo and last_sign_in_at < hi
    union select player_id, day from rounds
    union select player_id, (submitted_at at time zone 'UTC')::date from pilot
  ), ledger as (
    select e.id,e.kind,e.amount,e.description,e.recorded_at,
      (recorded_at at time zone 'UTC')::date as day
    from ecosort_private.eco_ledger e join players p on p.id = e.player_id
    where recorded_at >= lo and recorded_at < hi
  ), archive_totals as (
    select count(*) as discoveries, count(*) filter(where mastered) as mastered
    from ecosort_private.archive_specimen_evidence
  ), challenge_attempts as (
    select c.player_id, c.day, c.mode, d.definition, s.received_at as at,
      c.session_cursor,
      case when d.definition->>'objective' = 'stars' then
        greatest(c.units - coalesce(max(c.units) over (
          partition by c.player_id,c.day,c.mode,c.level_id
          order by s.received_at,c.session_cursor rows between unbounded preceding and 1 preceding
        ),0),0)
      else c.units end as units
    from ecosort_private.daily_contributions c
    join ecosort_private.daily_schedule d using (day, mode)
    join ecosort_private.campaign_sessions s on s.cursor_id = c.session_cursor
    join players p on p.id = c.player_id
    where c.day between from_date and to_date
  ), challenge_running as (
    select *, sum(units) over (
      partition by player_id,day,mode order by at,session_cursor
      rows unbounded preceding
    ) >= (definition->>'target')::int as reached
    from challenge_attempts
  ), challenge_progress as (
    select player_id, day, mode, bool_or(reached) as completed, min(at) filter(where reached) as at
    from challenge_running group by player_id,day,mode
  ), events as (
    select 'registrations' as kind, label as title, 'Player registered' as detail, created_at as at, id::text as key from registrations
    union all select 'onlineQuizAttempts', p.label, a.question_id || case when a.correct then ' · Correct' else ' · Incorrect' end,
      a.submitted_at, a.id::text from pilot a join players p on p.id = a.player_id
    union all select 'completedSessions', p.label, ecosort_private.campaign_mode_label(r.mode) || ' · ' || r.title,
      r.received_at, r.cursor_id::text from rounds r join players p on p.id = r.player_id where r.completed
    union all select 'cosmeticPurchases', description, amount::text || ' EcoCoins', recorded_at, id::text
      from ledger where kind = 'purchase'
    union all select 'achievementUnlocks', p.label, h.definition->>'title', h.unlocked_at, h.player_id::text || h.honor_id
      from ecosort_private.honor_unlocks h join players p on p.id = h.player_id where h.unlocked_at >= lo and h.unlocked_at < hi
    union all select 'challengeCompletions', p.label, ecosort_private.campaign_mode_label(c.mode), c.at, c.player_id::text || c.mode
      from challenge_progress c join players p on p.id = c.player_id
      where c.completed and c.at >= lo and c.at < hi
    union all select 'contentPublications', 'Campaign level published', level_id, published_at, level_id || ':' || version
      from ecosort_private.level_releases where version > 1 and published_at >= lo and published_at < hi
    union all select 'contentPublications', 'Waste catalog published', 'Version ' || version, published_at, version::text
      from ecosort_private.waste_catalog_releases where published_by is not null and published_at >= lo and published_at < hi
    union all select 'administratorActivities', 'Player account review', action, recorded_at, id::text
      from ecosort_private.player_admin_actions where recorded_at >= lo and recorded_at < hi
    union all select 'administratorActivities', 'Ranking review', action, reviewed_at, id::text
      from ecosort_private.ranking_reviews where reviewed_at >= lo and reviewed_at < hi
  ), activity as (
    select kind, jsonb_agg(jsonb_build_object('title',title,'detail',detail,'occurredAt',at) order by at desc,key) as entries
    from (select events.*, row_number() over(partition by kind order by at desc,key) as n from events) recent
    where n <= 20 group by kind
  ), chart_points as (
    select 'registrations' as kind, (created_at at time zone 'UTC')::date::text as label, count(*)::numeric as value, null::numeric as comparison
      from registrations group by 2
    union all select 'onlineQuizAttempts', (submitted_at at time zone 'UTC')::date::text,count(*),null from pilot group by 2
    union all select 'dailyActivePlayers',day::text,count(*),null from active group by day
    union all select 'monthlyActivePlayers',to_char(day,'YYYY-MM'),count(distinct player_id),null from active group by 2
    union all select 'gamesPlayed',day::text,count(*),null from rounds group by day
    union all select 'gameModePopularity',ecosort_private.campaign_mode_label(mode),count(*),null from rounds group by mode
    union all select 'averageAccuracy',ecosort_private.campaign_mode_label(mode),
      round(100 * avg(correct::numeric / accuracy_total),1),null from rounds where accuracy_total > 0 group by mode
    union all select 'levelCompletion',ecosort_private.campaign_mode_label(mode) || ' L' || lpad(level_number::text,2,'0'),
      round(100 * avg(completed::int),1),null from rounds group by mode,level_number
    union all select 'ecoCoins',day::text,coalesce(sum(amount) filter(where amount > 0),0),
      coalesce(-sum(amount) filter(where kind = 'purchase' and amount < 0),0) from ledger group by day
    union all select 'cosmeticPurchases',day::text,count(*),null from ledger where kind = 'purchase' group by day
    union all select 'dailyChallengeCompletion',day::text,round(100 * avg(completed::int),1),null from challenge_progress group by day
  ), charts as (
    select kind, jsonb_agg(jsonb_strip_nulls(jsonb_build_object('label',label,'value',value,'comparison',comparison)) order by label) as points
    from chart_points group by kind
  )
  select jsonb_build_object(
    'summary',jsonb_build_object(
      'totalRegisteredPlayers',(select count(*) from players),
      'activePlayers',(select count(distinct player_id) from active),
      'newPlayers',(select count(*) from registrations),
      'onlineQuizAttempts',(select count(*) from pilot),
      'onlineQuizAccuracy',(select round(100 * avg(correct::int),1) from pilot),
      'totalGameSessions',(select count(*) from rounds),
      'completedGames',(select count(*) from rounds where completed),
      'averageAccuracy',(select round(100 * avg(correct::numeric / accuracy_total),1) from rounds where accuracy_total > 0),
      'totalXpAwarded',(select coalesce(sum(xp),0) from rounds),
      'totalEcoCoinsIssued',(select coalesce(sum(amount),0) from ledger where amount > 0),
      'totalEcoCoinsSpent',(select coalesce(-sum(amount),0) from ledger where kind = 'purchase' and amount < 0),
      'activeGameModes',(select count(distinct l.mode) from ecosort_private.campaign_levels l
        left join ecosort_private.game_editor_metadata m on m.mode = l.mode
        where (m.general->'available') is distinct from 'false'::jsonb),
      'publishedLevels',(select count(*) from ecosort_private.campaign_levels),
      'activeDailyChallenges',(select count(*) from ecosort_private.daily_schedule where starts_at <= now() and ends_at > now()),
      'completedLevels',(select count(distinct (player_id,level_id)) from rounds where completed),
      'campaignFinishers',(select count(*) from (
        select player_id from ecosort_private.analytics_sessions where completed
        group by player_id having count(distinct level_id) = (select count(*) from ecosort_private.campaign_levels)
      ) finishers),
      'confirmedRewards',(select coalesce(sum(amount),0) from ledger
        where amount > 0 and kind <> 'adjustment'),
      'archiveDiscoveries',(select discoveries from archive_totals),
      'masteredSpecimens',(select mastered from archive_totals)
    ),
    'charts',(select jsonb_object_agg(k,coalesce(points,'[]'::jsonb)) from unnest(array[
      'registrations','onlineQuizAttempts','dailyActivePlayers','monthlyActivePlayers','gamesPlayed',
      'gameModePopularity','averageAccuracy','levelCompletion','ecoCoins','cosmeticPurchases','dailyChallengeCompletion'
    ]) keys(k) left join charts on kind = k),
    'activity',(select jsonb_object_agg(k,coalesce(entries,'[]'::jsonb)) from unnest(array[
      'registrations','onlineQuizAttempts','completedSessions','cosmeticPurchases','achievementUnlocks',
      'challengeCompletions','contentPublications','administratorActivities'
    ]) keys(k) left join activity on kind = k)
  ) into payload;
  return payload;
end;
$$;

revoke all on function public.ecosort_admin_dashboard(date,date) from public, anon, authenticated;
grant execute on function public.ecosort_admin_dashboard(date,date) to authenticated;


create function public.ecosort_admin_report(
  dataset text, filters jsonb default '{}', page_offset integer default 0
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  from_day date := (filters->>'from')::date;
  to_day date := (filters->>'to')::date;
  lo timestamptz := coalesce(from_day::timestamp at time zone 'UTC', '-infinity');
  hi timestamptz := coalesce((to_day + 1)::timestamp at time zone 'UTC', 'infinity');
  game text := filters->>'game';
  stage text := filters->>'stage';
  level_key text := filters->>'level';
  player text := lower(nullif(btrim(filters->>'player'), ''));
  completion text := filters->>'completion';
  transaction_kind text := filters->>'transaction';
  category text := filters->>'category';
  result jsonb;
begin
  perform ecosort_private.require_player_admin();
  if dataset is null or dataset not in ('games','levels','players','registrations','participation','ranks',
    'items','selections','quiz','archive','coverage','transactions','cosmetics','ownership','economyTrend')
    or page_offset is null or page_offset < 0 or page_offset % 50 <> 0
    or not coalesce(isfinite(from_day),true) or not coalesce(isfinite(to_day),true) or lo >= hi
     or coalesce(length(player),0) > 100
     or (game is not null and game not in ('catcher','maze','quiz'))
     or (completion is not null and completion not in ('cleared','failed')) then
    raise exception 'Invalid report filters' using errcode = '22023';
  end if;

  with players as (
    select * from ecosort_private.analytics_players
    where player is null or strpos(lower(label),player) > 0 or id::text = player
  ), rounds as (
    select s.player_id,s.level_id,s.mode,s.stage_id,s.title,s.received_at,s.completed,
      s.score,s.correct,s.accuracy_total,s.stars,s.xp,
      case when dataset in ('items','selections','quiz') then s.receipt->'result' end as evidence,
      case when dataset in ('items','selections') then (s.submission#>>'{result,catalogVersion}')::int end as catalog_version
    from ecosort_private.analytics_sessions s join players p on p.id = s.player_id
    where dataset in ('games','levels','players','participation','items','selections','quiz')
      and s.received_at >= lo and s.received_at < hi
      and (game is null or s.mode = game)
      and (stage is null or s.stage_id = stage)
      and (level_key is null or s.level_id = level_key)
      and (completion is null or s.completed = (completion = 'cleared'))
  ), game_stats as (
    select case when dataset = 'games' then mode else level_id end as key,
      ecosort_private.campaign_mode_label(mode) as game_name,
      case when dataset = 'levels' then stage_id end as stage_name,
      case when dataset = 'levels' then title end as level_title,
      count(*) as attempts, count(distinct player_id) as participants,
      count(*) filter(where completed) as clears,
      count(*) filter(where not completed) as failures,
      round(100 * avg(completed::int),1) as clear_rate,
      round(100 * avg((not completed)::int),1) as fail_rate,
      round(avg(score),1) as score,
      round(100 * avg(correct::numeric / nullif(accuracy_total,0)),1) as accuracy,
      sum(stars) as stars, sum(xp) as xp
    from rounds where dataset in ('games','levels') group by 1,2,3,4
  ), player_rounds as (
    select player_id, count(*) as attempts, count(*) filter(where completed) as clears,
      count(distinct level_id) filter(where completed) as levels,
      round(100 * avg(correct::numeric / nullif(accuracy_total,0)),1) as accuracy,
      round(100 * max(correct::numeric / nullif(accuracy_total,0)),1) as best_accuracy,
      max(stars) as best_stars, coalesce(sum(xp),0) as xp
    from rounds where dataset = 'players' group by 1
  ), lifecycle as (
    select p.id, (coalesce(sum(c.xp),0)/500)::int + 1 as player_level
    from players p left join ecosort_private.analytics_sessions c on p.id = c.player_id
    where dataset = 'ranks' group by p.id
  ), ranks as (
    select case when player_level >= 21 then 7 when player_level >= 17 then 6
      when player_level >= 13 then 5 when player_level >= 9 then 4
      when player_level >= 6 then 3 when player_level >= 3 then 2 else 1 end as rank
    from lifecycle
  ), sorting as (
    select r.mode, event->>'itemId' as item, event->>'outcome' as outcome, event->>'selected' as selected,
      case r.mode when 'catcher' then
        coalesce(release.snapshot->'items'->(event->>'itemId')->>'category',baseline.catcher_bin)
      else coalesce(release.snapshot->'items'->(event->>'itemId')->>'mazeBin',baseline.maze_bin) end as expected
    from rounds r
    cross join lateral jsonb_array_elements(r.evidence->(case r.mode when 'catcher' then 'events' else 'deliveries' end)) actions(event)
    left join ecosort_private.campaign_items baseline on baseline.item_id = event->>'itemId'
    left join ecosort_private.waste_catalog_releases release on release.version = r.catalog_version
    where dataset in ('items','selections') and r.mode in ('catcher','maze')
      and event->>'itemId' is not null
  ), items as (
    select mode, item, expected, count(*) as attempts,
      count(*) filter(where outcome = 'incorrect') as incorrect,
      count(*) filter(where outcome in ('missed','unfinished')) as missed
    from sorting where dataset = 'items' and (category is null or expected = category)
    group by 1,2,3 having count(*) filter(where outcome in ('incorrect','missed','unfinished')) > 0
  ), selections as (
    select mode, expected, selected, count(*) as times
    from sorting where dataset = 'selections' and outcome = 'incorrect' and selected is not null
      and (category is null or expected = category)
    group by 1,2,3
  ), quiz_evidence as (
    select 'Campaign' as source, outcome->>'questionId' as question,
      outcome->>'version' as version, outcome->>'mark' as mark
    from rounds r cross join lateral jsonb_array_elements(r.evidence->'outcomes') outcomes(outcome)
    where dataset = 'quiz' and r.mode = 'quiz' and outcome->>'questionId' is not null
    union all
    select 'Online pilot', a.question_id, a.question_version::text, case when a.correct then 'correct' else 'incorrect' end
    from ecosort_private.quiz_attempts a join players p on p.id = a.player_id
    where dataset = 'quiz' and (game is null or game = 'quiz') and stage is null and level_key is null
      and completion is null and a.submitted_at >= lo and a.submitted_at < hi and a.correct is not null
  ), quiz_stats as (
    select source,question,version,count(*) as encounters,
      count(*) filter(where mark='correct') as correct,
      count(*) filter(where mark='incorrect') as incorrect,
      count(*) filter(where mark not in ('correct','incorrect')) as unanswered,
      round(100 * avg((mark='correct')::int),1) as accuracy
    from quiz_evidence group by 1,2,3
  ), ledger as (
    select l.* from ecosort_private.eco_ledger l join players p on p.id = l.player_id
    where dataset in ('transactions','cosmetics','ownership','economyTrend')
      and l.recorded_at >= lo and l.recorded_at < hi
      and (transaction_kind is null or l.kind = transaction_kind)
  ), cosmetics as (
    select l.related_id, coalesce(c.name,l.related_id) as title,
      count(*) as purchases, -sum(l.amount) as spent
    from ledger l left join ecosort_private.eco_catalog c on c.id = l.related_id
    where dataset = 'cosmetics' and l.kind = 'purchase' group by 1,2
  ), ownership as (
    select o.item_id, c.name, count(*) as owners
    from ecosort_private.eco_ownership o join players p on p.id = o.player_id
    join ecosort_private.eco_catalog c on c.id = o.item_id
    where dataset = 'ownership' and o.acquired_at >= lo and o.acquired_at < hi
    group by o.item_id,c.name
  ), report_rows as (
    select 0::numeric as priority, key as sort_key,
      jsonb_build_array(game_name,stage_name,level_title,attempts,participants,clears,failures,clear_rate,fail_rate,score,accuracy,stars,xp) as cells
    from game_stats
    union all select -p.attempts, a.label || a.id,
      jsonb_build_array(a.label,p.attempts,p.clears,p.levels,p.accuracy,p.best_accuracy,p.best_stars,p.xp)
      from player_rounds p join players a on a.id = p.player_id
    union all select 0, day::text, jsonb_build_array(day,count(*)) from (
      select (created_at at time zone 'UTC')::date as day from players
      where dataset='registrations' and created_at >= lo and created_at < hi
    ) dates group by day
    union all select rank, rank::text, jsonb_build_array(
      (array['Eco Rookie','Eco Explorer','Waste Specialist','Nature Guardian',
        'Earth Protector','Eco Champion','Eco Legend'])[rank],count(*)) from ranks group by rank
    union all select 0, day::text,jsonb_build_array(day,count(distinct player_id),count(*))
      from (select player_id,(received_at at time zone 'UTC')::date as day
        from rounds where dataset='participation') by_day group by day
    union all select -(incorrect+missed), mode || item || coalesce(expected,''),
      jsonb_build_array(ecosort_private.campaign_mode_label(mode),item,expected,attempts,incorrect,missed)
      from items
    union all select -times, mode || coalesce(expected,'') || selected,
      jsonb_build_array(ecosort_private.campaign_mode_label(mode),expected,selected,times) from selections
    union all select -(incorrect+unanswered), source || question || coalesce(version,''),
      jsonb_build_array(source,question,version,encounters,correct,incorrect,unanswered,accuracy) from quiz_stats
    union all select -count(*), e.item_id,
      jsonb_build_array(e.item_id,count(*),count(*) filter(where e.mastered),sum(e.attempts),sum(e.correct))
      from ecosort_private.archive_specimen_evidence e join players p on p.id = e.player_id
      where dataset = 'archive' group by e.item_id
    union all select 0, bins.id, jsonb_build_array(bins.label,count(w.id))
      from (values ('biodegradable','Biodegradable'),('recyclable','Recyclable'),
                   ('residual','Residual'),('special','Special Waste')) bins(id,label)
      left join ecosort_private.waste_items w on w.published->>'category' = bins.id
      where dataset = 'coverage' and (category is null or category = bins.id)
      group by bins.id,bins.label
    union all select -extract(epoch from recorded_at), id::text,
      jsonb_build_array(to_char(recorded_at at time zone 'UTC','YYYY-MM-DD HH24:MI:SS'),kind,source,amount)
      from ledger where dataset = 'transactions'
    union all select -purchases, related_id, jsonb_build_array(title,purchases,spent) from cosmetics
    union all select -owners, item_id, jsonb_build_array(name,owners) from ownership
    union all select 0, day::text,
      jsonb_build_array(day,coalesce(sum(amount) filter(where amount>0),0),
        coalesce(-sum(amount) filter(where kind='purchase' and amount<0),0),
        count(*) filter(where kind='purchase'), coalesce(sum(amount) filter(where kind in ('daily','bonus')),0),
        coalesce(sum(amount) filter(where kind='achievement'),0))
      from (select l.*, (recorded_at at time zone 'UTC')::date as day from ledger l where dataset='economyTrend') by_day
      group by day
  ), page as (
    select * from report_rows order by priority,sort_key,cells offset page_offset limit 51
  )
  select jsonb_build_object(
    'metrics', case
      when dataset in ('games','levels','players','participation') then jsonb_build_array(
        count(*), count(distinct player_id), count(*) filter(where completed),
        round(100 * avg(correct::numeric / nullif(accuracy_total,0)),1))
      when dataset in ('transactions','cosmetics','economyTrend') then (
        select jsonb_build_array(coalesce(sum(amount) filter(where amount>0),0),
          coalesce(-sum(amount) filter(where kind='purchase' and amount<0),0), count(*) filter(where kind='purchase'),
          coalesce(sum(amount) filter(where kind in ('daily','bonus','achievement')),0)) from ledger)
      else '[]'::jsonb end,
    'rows', coalesce((select jsonb_agg(cells order by priority,sort_key,cells) from
      (select * from page order by priority,sort_key,cells limit 50) visible),'[]'::jsonb),
    'hasMore', (select count(*) > 50 from page)
  ) into result from rounds;
  return result;
end;
$$;

create function public.ecosort_admin_report_levels()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return (select coalesce(jsonb_agg(jsonb_build_object(
    'id',level_id,'game',mode,'stage',stage_id,'title',title
  ) order by mode,level_number),'[]'::jsonb) from ecosort_private.campaign_levels);
end;
$$;

revoke all on function public.ecosort_admin_report(text,jsonb,integer),
  public.ecosort_admin_report_levels() from public, anon, authenticated;
grant execute on function public.ecosort_admin_report(text,jsonb,integer),
  public.ecosort_admin_report_levels() to authenticated;

commit;

