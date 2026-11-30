begin;

create table ecosort_private.ranking_reviews (
  id bigint generated always as identity primary key,
  session_cursor bigint not null references ecosort_private.campaign_sessions(cursor_id) on delete cascade,
  actor_id uuid not null,
  action text not null check (action in ('invalidate','restore')),
  reason text not null check (char_length(btrim(reason)) between 1 and 1000),
  reviewed_at timestamptz not null default clock_timestamp()
);
create index ranking_reviews_session on ecosort_private.ranking_reviews(session_cursor,id desc);
alter table ecosort_private.ranking_reviews enable row level security;
revoke all on ecosort_private.ranking_reviews from public,anon,authenticated;

create view ecosort_private.ranking_session_evidence as
select s.*, l.mode, l.title, l.level_number, l.stage_id,
  review.id as review_id, review.action as review_action, review.reason as review_reason,
  case
    when not s.completed then 'incomplete'
    when not ecosort_private.reward_campaign_eligible(s.submission)
      or s.submission #> '{result,abandoned}' = 'true'::jsonb then 'practice'
    when s.correct < 1 or s.accuracy_total < 1 or s.duration_ms < 1 then 'unscored'
    when (s.submission #> '{result,configurationVersion}' is not null and r.rules is distinct from l.rules)
      or coalesce(s.submission #>> '{result,catalogVersion}','1') <> '1'
      or s.submission #> '{result,quizVersion}' is not null then 'configuration'
    when review.action = 'invalidate' then 'invalidated'
    else 'eligible'
  end as eligibility
from ecosort_private.campaign_sessions s
join ecosort_private.campaign_levels l on l.level_id=s.level_id
left join ecosort_private.level_releases r on r.level_id=s.level_id
  and r.version=(s.submission #>> '{result,configurationVersion}')::integer
left join lateral (
  select id,action,reason from ecosort_private.ranking_reviews
  where session_cursor=s.cursor_id order by id desc limit 1
) review on true;
revoke all on ecosort_private.ranking_session_evidence from public,anon,authenticated;

create function ecosort_private.ranking_since(period_key text, at_time timestamptz)
returns timestamptz language sql stable set search_path = '' as $$
  select case period_key
    when 'daily' then date_trunc('day',at_time at time zone 'Asia/Manila') at time zone 'Asia/Manila'
    when 'weekly' then date_trunc('week',at_time at time zone 'Asia/Manila') at time zone 'Asia/Manila'
    when 'monthly' then date_trunc('month',at_time at time zone 'Asia/Manila') at time zone 'Asia/Manila'
    else '-infinity'::timestamptz end;
$$;

create function ecosort_private.ranking_identity(actor uuid) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('name',
    case when u.raw_user_meta_data->>'username' ~ '^[A-Za-z0-9_]{3,24}$'
      then u.raw_user_meta_data->>'username' else 'Eco Explorer' end,
    'avatar',case when equipment.item_id in ('mika','kai','amara','mateo','lin')
      then equipment.item_id else 'mika' end)
  from auth.users u left join ecosort_private.eco_equipment equipment
    on equipment.player_id=u.id and equipment.category='playerAvatar'
  where u.id=actor;
$$;

create function public.ecosort_rankings(
  mode_key text default 'overall', period_key text default 'all_time',
  page_number integer default 1, page_size integer default 20, player_search text default ''
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare result jsonb;
begin
  if mode_key is null or mode_key not in ('overall','catcher','maze','quiz')
      or period_key is null or period_key not in ('daily','weekly','monthly','all_time')
      or page_number is null or page_number not between 1 and 10000
      or page_size is null or page_size not between 1 and 100
      or coalesce(char_length(player_search),0)>80 then
    raise exception 'Invalid ranking filters' using errcode='22023'; end if;

  with eligible as materialized (
    select s.* from ecosort_private.ranking_session_evidence s join auth.users u on u.id=s.player_id
    where s.eligibility='eligible' and ecosort_private.eco_eligible(s.player_id)
      and (u.banned_until is null or u.banned_until<=statement_timestamp())
      and (mode_key='overall' or s.mode=mode_key)
      and s.received_at>=ecosort_private.ranking_since(period_key,statement_timestamp())
  ), level_bests as (
    select distinct on(player_id,level_id) player_id,level_id,stars,received_at,correct,accuracy_total
    from eligible where mode_key='overall'
    order by player_id,level_id,stars desc,accuracy desc,received_at,cursor_id
  ), best_scores as (
    select distinct on(player_id) player_id,score,accuracy,received_at
    from eligible where mode_key<>'overall'
    order by player_id,score desc,accuracy desc,received_at,cursor_id
  ), totals as (
    select player_id,count(*) games
    from eligible group by player_id
  ), standings as (
    select b.player_id,sum(b.stars) score,sum(b.correct)*100.0/nullif(sum(b.accuracy_total),0) accuracy,
      max(b.received_at) achieved_at,t.games
    from level_bests b join totals t using(player_id) group by b.player_id,t.games
    union all
    select b.player_id,b.score,b.accuracy,b.received_at,t.games from best_scores b join totals t using(player_id)
  ), ranked as (
    select *,row_number() over(order by score desc,accuracy desc nulls last,achieved_at,player_id) place
    from standings
  ), matches as (
    select r.player_id,r.place,row_number() over(order by r.place) result_index
    from ranked r
    where coalesce(btrim(player_search),'')='' or
      strpos(lower(ecosort_private.ranking_identity(r.player_id)->>'name'),lower(btrim(player_search)))>0
  ), visible as (
    select r.*,ecosort_private.ranking_identity(r.player_id) ||
      jsonb_build_object('rank',r.place,'score',r.score,'accuracy',round(r.accuracy,2),'games',r.games) payload
    from ranked r
    left join matches m on m.player_id=r.player_id
    where m.result_index between (page_number-1)*page_size+1 and page_number*page_size or
      (r.player_id=auth.uid() and ecosort_private.active_player_session(r.player_id))
  )
  select jsonb_build_object('entries',coalesce((
      select jsonb_agg(v.payload order by v.place) from visible v join matches m using(player_id)
      where m.result_index between (page_number-1)*page_size+1 and page_number*page_size
    ),'[]'::jsonb),'hasMore',exists(select 1 from matches where result_index>page_number*page_size),
    'currentPlayer',(select payload from visible where player_id=auth.uid() and ecosort_private.active_player_session(player_id)))
  into result;
  return result;
end;
$$;

create function public.ecosort_personal_records(expected_player uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare actor uuid := ecosort_private.require_eco_player(expected_player);
begin
  return coalesce((
    with eligible as materialized (
      select * from ecosort_private.ranking_session_evidence where player_id=actor and eligibility='eligible'
    ), picks as (
      (select distinct on(mode) 'Best score' metric,s.* from eligible s
        order by mode,score desc,accuracy desc,received_at,cursor_id)
      union all
      (select distinct on(mode) 'Best accuracy',s.* from eligible s
        order by mode,accuracy desc,accuracy_total desc,received_at,cursor_id)
      union all
      (select distinct on(mode) 'Highest stars',s.* from eligible s
        order by mode,stars desc,received_at,cursor_id)
      union all
      (select distinct on(level_id) 'Fastest clear',s.* from eligible s where mode='maze'
        order by level_id,duration_ms,received_at,cursor_id)
    )
    select jsonb_agg(jsonb_build_object('metric',metric,'mode',mode,'title',title,'level',level_number,
      'stage',stage_id,'accuracy',accuracy,'durationMs',duration_ms,'correct',correct,
      'incorrect',incorrect,'missed',unanswered,'receipt',receipt - 'result')
      order by mode,metric,level_number) from picks
  ),'[]'::jsonb);
end;
$$;

create function public.ecosort_ranking_review_queue(
  mode_key text, period_key text, search_text text, eligibility_filter text, page_number integer default 1
) returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  if page_number is null or page_number not between 1 and 10000
      or mode_key is null or mode_key not in ('overall','catcher','maze','quiz')
      or period_key is null or period_key not in ('daily','weekly','monthly','all_time')
      or eligibility_filter is null or eligibility_filter not in ('all','eligible','invalidated','ineligible') then
    raise exception 'Invalid review filters' using errcode='22023'; end if;
  return coalesce((
    select jsonb_agg(to_jsonb(record) order by record.cursor desc) from (
      select s.cursor_id cursor, s.session_id session, identity->>'name' player, s.player_id,
        s.mode,s.level_id,s.title,s.score,s.stars,s.accuracy,s.correct,s.incorrect,s.unanswered,
        s.duration_ms,s.received_at,s.eligibility,
        s.review_id,s.review_action,s.review_reason,
        (u.banned_until>statement_timestamp()) is true suspended,
        s.submission->'result'->'configurationVersion' configuration,
        s.submission->'result'->'catalogVersion' catalog,
        s.submission->'result'->'quizVersion' quiz,
        coalesce((select jsonb_agg(jsonb_build_object('action',r.action,'reason',r.reason,'at',r.reviewed_at,'actor',r.actor_id)
          order by r.id desc) from (select * from ecosort_private.ranking_reviews where session_cursor=s.cursor_id order by id desc limit 20) r),'[]'::jsonb) reviews
      from ecosort_private.ranking_session_evidence s join auth.users u on u.id=s.player_id
      cross join lateral (select ecosort_private.ranking_identity(s.player_id) identity) p
      where ecosort_private.eco_eligible(s.player_id)
        and (mode_key='overall' or s.mode=mode_key)
        and s.received_at>=ecosort_private.ranking_since(period_key,statement_timestamp())
        and (eligibility_filter='all' or s.eligibility=eligibility_filter
          or (eligibility_filter='ineligible' and s.eligibility not in ('eligible','invalidated')))
        and (strpos(lower(identity->>'name'),lower(left(coalesce(btrim(search_text),''),80)))>0
          or s.player_id::text=search_text or s.session_id=search_text)
      order by s.cursor_id desc limit 21 offset (page_number-1)*20
    ) record
  ),'[]'::jsonb);
end;
$$;

create function public.ecosort_ranking_review(session_cursor bigint, decision text, review_reason text, expected_review bigint)
returns bigint language plpgsql security definer set search_path = '' as $$
declare current_review bigint; eligibility text; saved bigint;
begin
  perform ecosort_private.require_player_admin();
  if decision is null or decision not in ('invalidate','restore')
      or coalesce(char_length(btrim(review_reason)),0) not between 1 and 1000 then
    raise exception 'Select a review action and document the reason' using errcode='22023'; end if;
  perform 1 from ecosort_private.campaign_sessions where cursor_id=session_cursor for update;
  if not found then raise exception 'Session unavailable' using errcode='22023'; end if;
  select s.review_id,s.eligibility into current_review,eligibility
    from ecosort_private.ranking_session_evidence s where s.cursor_id=session_cursor;
  if current_review is distinct from expected_review then raise exception 'Refresh the session before reviewing again' using errcode='40001'; end if;
  if (decision='invalidate' and eligibility<>'eligible') or
      (decision='restore' and eligibility<>'invalidated') then
    raise exception 'This session is not eligible for that review action' using errcode='22023'; end if;
  insert into ecosort_private.ranking_reviews(session_cursor,actor_id,action,reason)
    values(session_cursor,auth.uid(),decision,btrim(review_reason)) returning id into saved;
  return saved;
end;
$$;

revoke all on function public.ecosort_rankings(text,text,integer,integer,text),public.ecosort_personal_records(uuid),
 public.ecosort_ranking_review_queue(text,text,text,text,integer),public.ecosort_ranking_review(bigint,text,text,bigint)
 from public,anon,authenticated;
grant execute on function public.ecosort_rankings(text,text,integer,integer,text) to anon,authenticated;
grant execute on function public.ecosort_personal_records(uuid),public.ecosort_ranking_review_queue(text,text,text,text,integer),
 public.ecosort_ranking_review(bigint,text,text,bigint) to authenticated;

commit;
