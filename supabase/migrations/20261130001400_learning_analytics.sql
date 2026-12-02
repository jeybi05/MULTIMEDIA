begin;

-- One row per answered item or matching pair in accepted, versioned evidence.
create view ecosort_private.learning_evidence as
with campaign as not materialized (
  select s.*, s.receipt->'result' as result
  from ecosort_private.analytics_sessions s
), sorting as (
  select s.player_id, s.received_at as observed_at, s.mode, s.level_id,
    s.title as level_title, 'campaign:' || s.cursor_id as assessment,
    e->>'itemId' as item_id,
    case when r.version is not null then r.snapshot->'items'->(e->>'itemId')->>'category'
      else i.catcher_bin end as category,
    case when r.version is not null then
      coalesce(r.snapshot->'items'->(e->>'itemId')->>'mazeBin', r.snapshot->'items'->(e->>'itemId')->>'material')
      else i.maze_bin end as material,
    e->>'outcome' = 'correct' as correct
  from campaign s
  cross join lateral jsonb_array_elements(s.result->(case s.mode when 'maze' then 'deliveries' else 'events' end)) x(e)
  left join ecosort_private.campaign_items i on i.item_id=e->>'itemId'
  left join ecosort_private.waste_catalog_releases r on r.version=(s.submission#>>'{result,catalogVersion}')::int
  where s.mode in ('catcher','maze') and e->>'outcome' in ('correct','incorrect')
), quizzes as not materialized (
  select s.player_id, s.received_at as observed_at, s.level_id, s.title as level_title,
    'campaign:' || s.cursor_id as assessment, q.rules as question,
    e->'response' as answer, q.rules->'answer' as expected, e->>'mark'='correct' as correct,
    coalesce(q.rules->>'itemId', substring(q.question_id from position('-' in q.question_id)+1)) as specimen,
    q.version=1 as baseline
  from campaign s
  cross join lateral jsonb_array_elements(s.result->'outcomes') x(e)
  join ecosort_private.campaign_questions q on q.question_id=e->>'questionId' and q.version=(e->>'version')::int
  where s.mode='quiz' and e->>'mark' in ('correct','incorrect')
  union all
  select a.player_id, a.submitted_at, null, 'Online quiz pilot',
    'pilot:' || a.id, a.snapshot, a.response, a.snapshot#>'{task,answers}', a.correct,
    a.snapshot->>'itemId', false
  from ecosort_private.quiz_attempts a join ecosort_private.analytics_players p on p.id=a.player_id
  where a.submitted_at is not null and a.correct is not null
), quiz_items as (
  select q.*, q.specimen as item_id, q.correct as item_correct
  from quizzes q where q.question->>'kind' in ('visual','material') and q.specimen is not null
  union all
  select q.*, pair.key, q.answer->pair.key=pair.value
  from quizzes q cross join lateral jsonb_each(
    case when q.question->>'kind'='matching' and jsonb_typeof(q.expected)='object' then q.expected else '{}' end
  ) pair where q.answer ? pair.key
)
select * from sorting
union all
select q.player_id, q.observed_at, 'quiz', q.level_id, q.level_title, q.assessment, q.item_id,
  coalesce(q.question->'specimens'->q.item_id->>'category',
    case when q.baseline then i.catcher_bin end,
    case when q.question->>'kind'='matching' and q.expected->>q.item_id in ('biodegradable','recyclable','residual','special')
      then q.expected->>q.item_id end),
  coalesce(q.question->'specimens'->q.item_id->>'material', case when q.baseline then i.maze_bin end),
  q.item_correct
from quiz_items q left join ecosort_private.campaign_items i using (item_id)
where q.item_correct is not null;
revoke all on ecosort_private.learning_evidence from public, anon, authenticated;

create table ecosort_private.learning_policy (
  revision integer primary key,
  configuration jsonb not null,
  published_at timestamptz not null default now(),
  published_by uuid references auth.users(id) on delete set null
);
alter table ecosort_private.learning_policy enable row level security;
revoke all on ecosort_private.learning_policy from public, anon, authenticated;
insert into ecosort_private.learning_policy(revision, configuration)
values (1,'{"minimumAttempts":5,"masteryThreshold":80,"rules":["category","specimen","article","quiz","level"],"articles":{}}');

create function ecosort_private.validate_learning_policy(config jsonb) returns void
language plpgsql stable set search_path='' as $$
begin
  if jsonb_typeof(config) is distinct from 'object'
    or not config ?& array['minimumAttempts','masteryThreshold','rules','articles']
    or config - array['minimumAttempts','masteryThreshold','rules','articles'] <> '{}' then
    raise exception 'Invalid learning policy fields' using errcode='22023';
  end if;
  if jsonb_typeof(config->'minimumAttempts') is distinct from 'number'
    or (config->>'minimumAttempts') !~ '^[0-9]{1,3}$'
    or (config->>'minimumAttempts')::numeric not between 3 and 100
    or jsonb_typeof(config->'masteryThreshold') is distinct from 'number'
    or (config->>'masteryThreshold') !~ '^[0-9]{1,3}$'
    or (config->>'masteryThreshold')::numeric not between 1 and 100
    or jsonb_typeof(config->'rules') is distinct from 'array'
    or jsonb_typeof(config->'articles') is distinct from 'object' then
    raise exception 'Minimum attempts must be 3–100 and mastery threshold 1–100' using errcode='22023';
  end if;
  if exists(select 1 from jsonb_array_elements(config->'rules') r
      where jsonb_typeof(r)<>'string' or (r#>>'{}') not in ('category','specimen','article','quiz','level'))
    or (select count(distinct r) from jsonb_array_elements(config->'rules') r) <> jsonb_array_length(config->'rules')
    or exists(select 1 from jsonb_each(config->'articles') m
      where m.key not in ('biodegradable','recyclable','residual','special') or jsonb_typeof(m.value)<>'string'
        or not exists(select 1 from ecosort_private.archive_content a where a.kind='article' and a.id=m.value#>>'{}')) then
    raise exception 'Unknown rule or unavailable Archive article' using errcode='22023';
  end if;
end;
$$;

create function ecosort_private.learning_rollup(n bigint, good bigint, config jsonb) returns jsonb
language sql immutable set search_path='' as $$
  select jsonb_build_object('attempts',n,'correct',good,'incorrect',n-good,
    'accuracy',round(100.0*good/nullif(n,0),1),
    'status',case when n < (config->>'minimumAttempts')::int then 'insufficient'
      when 100.0*good >= n::numeric*(config->>'masteryThreshold')::int then 'mastered'
      else 'practice' end);
$$;

create function ecosort_private.learning_report(filters jsonb, subject uuid, config jsonb, profile boolean)
returns jsonb language plpgsql stable set search_path='' as $$
declare
  from_day date := (filters->>'from')::date;
  to_day date := (filters->>'to')::date;
  lo timestamptz := coalesce(from_day::timestamp at time zone 'UTC','-infinity');
  hi timestamptz := coalesce((to_day+1)::timestamp at time zone 'UTC','infinity');
  mode_filter text := filters->>'game';
  level_filter text := filters->>'level';
  category_filter text := filters->>'category';
  material_filter text := filters->>'material';
  search text := lower(nullif(btrim(filters->>'player'),''));
  result jsonb;
begin
  if jsonb_typeof(filters) is distinct from 'object'
    or filters-array['from','to','game','level','category','material','player']<>'{}'
    or exists(select 1 from jsonb_each(filters) f where jsonb_typeof(f.value)<>'string')
    or not coalesce(isfinite(from_day),true) or not coalesce(isfinite(to_day),true) or lo>=hi
    or length(search)>100 or mode_filter not in ('catcher','maze','quiz')
    or category_filter not in ('biodegradable','recyclable','residual','special')
    or material_filter not in ('organic','paper','plastic','glass','metal','other')
    or (level_filter is not null and not exists(select 1 from ecosort_private.campaign_levels l
      where l.level_id=level_filter and (mode_filter is null or l.mode=mode_filter))) then
    raise exception 'Invalid learning filters' using errcode='22023';
  end if;

  with evidence as materialized (
    select e.*,p.label from ecosort_private.learning_evidence e
    join ecosort_private.analytics_players p on p.id=e.player_id
    where (subject is null or e.player_id=subject)
      and e.observed_at>=lo and e.observed_at<hi
      and (search is null or p.id::text=search or strpos(lower(p.label),search)>0)
      and (mode_filter is null or e.mode=mode_filter)
      and (level_filter is null or e.level_id=level_filter)
      and (category_filter is null or e.category=category_filter)
      and (material_filter is null or e.material=material_filter)
  ), groups as (
    select d.dimension,d.key,d.label,count(*) n,count(*) filter(where correct) good
    from evidence e
    cross join lateral (values
      ('categories',category,category), ('materials',material,material),
      ('mazeMaterials',case when mode='maze' then material end,material),
      ('games',mode,mode), ('levels',level_id,level_title),
      ('trend',to_char(observed_at at time zone 'UTC','YYYY-MM'),to_char(observed_at at time zone 'UTC','YYYY-MM'))
    ) d(dimension,key,label)
    where key is not null group by 1,2,3
  ), items as (
    select item_id,count(*) n,count(*) filter(where correct) good from evidence group by 1
    having count(*) filter(where not correct)>0
    order by count(*) filter(where not correct) desc,item_id limit 25
  ), players as (
    select player_id,label,count(*) n,count(*) filter(where correct) good from evidence
    where not profile group by 1,2
    having count(*) >= (config->>'minimumAttempts')::int
      and count(*) filter(where correct)*100.0 < count(*)::numeric*(config->>'masteryThreshold')::int
    order by count(*) filter(where correct)::numeric/count(*),player_id limit 50
  ), assessments as (
    select assessment,mode,level_id,level_title,max(observed_at) observed_at,count(*) n,
      count(*) filter(where correct) good from evidence where profile group by 1,2,3,4
    order by observed_at desc,assessment limit 25
  )
  select jsonb_build_object('summary',ecosort_private.learning_rollup(count(*),count(*) filter(where correct),config)
      || jsonb_build_object('players',count(distinct player_id)),
    'breakdowns',coalesce((select jsonb_object_agg(dimension,entries) from (
      select dimension,jsonb_agg(jsonb_build_object('id',key,'label',label)
        || ecosort_private.learning_rollup(n,good,config) order by key) entries
      from groups group by dimension
    ) g),'{}'::jsonb),
    'items',coalesce((select jsonb_agg(jsonb_build_object('id',item_id)
      || ecosort_private.learning_rollup(n,good,config) order by n-good desc,item_id) from items),'[]'::jsonb),
    'practicePlayers',coalesce((select jsonb_agg(jsonb_build_object('id',player_id,'label',label)
      || ecosort_private.learning_rollup(n,good,config) order by good::numeric/n,player_id) from players),'[]'::jsonb),
    'assessments',coalesce((select jsonb_agg(jsonb_build_object('id',assessment,'game',mode,
      'level',level_id,'label',level_title,'at',observed_at)
      || ecosort_private.learning_rollup(n,good,config) order by observed_at desc,assessment) from assessments),'[]'::jsonb))
  into result from evidence;
  return result;
end;
$$;

-- Recommendation records are derived at read time from committed evidence and a single policy revision.
create function ecosort_private.learning_recommendations(subject uuid, config jsonb, policy_revision integer)
returns jsonb language sql stable set search_path='' as $$
  with recent as materialized (
    select e.* from ecosort_private.learning_evidence e
    where player_id=subject and observed_at>=now()-interval '30 days'
  ), weak as (
    select category,count(*) n,count(*) filter(where correct) good
    from recent where category in ('biodegradable','recyclable','residual','special') group by 1
    having count(*) >= (config->>'minimumAttempts')::int and count(*) filter(where not correct)>=2
      and count(*) filter(where correct)*100.0 < count(*)::numeric*(config->>'masteryThreshold')::int
    order by count(*) filter(where correct)::numeric/count(*),category limit 1
  ), missed as (
    select r.item_id,r.category,count(*) n,count(*) filter(where correct) good
    from recent r where exists(select 1 from recent offset (config->>'minimumAttempts')::int-1)
      and (exists(select 1 from ecosort_private.campaign_items i where i.item_id=r.item_id)
        or exists(select 1 from ecosort_private.waste_items w where w.id=r.item_id and (w.published->>'guide')::boolean is true))
    group by 1,2 having count(*) filter(where not correct)>=2
    order by count(*) filter(where not correct) desc,r.item_id,r.category limit 1
  ), levels as (
    select r.mode,r.level_id,coalesce(v.campaign->>'title',l.title) title,r.category,
      count(*) n,count(*) filter(where r.correct) good
    from recent r join weak w using(category)
    join ecosort_private.campaign_levels l on l.level_id=r.level_id
    left join ecosort_private.level_settings s on s.level_id=l.level_id
    left join ecosort_private.level_releases v on v.level_id=s.level_id and v.version=s.version
    where coalesce((v.campaign->>'mobileAvailable')::boolean,true)
    group by 1,2,3,4 having count(*) filter(where not r.correct)>0
  ), result as (
    select 'category' kind,category target,category, 'Practice waste classification' title,n,good,null::text game from weak
    union all select 'specimen',m.item_id,m.category,'Review ' || coalesce(w.published->>'name',m.item_id),m.n,m.good,null
      from missed m left join ecosort_private.waste_items w on w.id=m.item_id
    union all select 'article',a.id,w.category,a.content->>'title',w.n,w.good,null from weak w
      join ecosort_private.archive_content a on a.kind='article' and a.id=config->'articles'->>w.category
    union all (select 'quiz',level_id,category,title,n,good,mode from levels where mode='quiz'
      order by n-good desc,level_id limit 1)
    union all (select 'level',level_id,category,title,n,good,mode from levels where mode<>'quiz'
      order by n-good desc,level_id limit 1)
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',kind||':'||target,'kind',kind,'targetId',target,'category',category,'game',game,'title',title,
    'revision',policy_revision,'reason',format('%s incorrect out of %s recorded classifications in the last 30 days.',n-good,n),
    'attempts',n,'incorrect',n-good) order by kind),'[]'::jsonb)
  from result where config->'rules' ? kind;
$$;

create function public.ecosort_learning_admin_report(filters jsonb default '{}') returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare policy ecosort_private.learning_policy;
begin
  perform ecosort_private.require_player_admin();
  select * into policy from ecosort_private.learning_policy order by revision desc limit 1;
  return ecosort_private.learning_report(filters,null,policy.configuration,false)
    || jsonb_build_object('policy',policy.configuration,'revision',policy.revision);
end;
$$;

create function public.ecosort_learning_admin_profile(player_id uuid, preview jsonb default null) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare policy ecosort_private.learning_policy;
begin
  perform ecosort_private.require_player_admin();
  if not exists(select 1 from ecosort_private.analytics_players where id=player_id) then
    raise exception 'Player unavailable' using errcode='22023';
  end if;
  select * into policy from ecosort_private.learning_policy order by revision desc limit 1;
  if preview is not null then perform ecosort_private.validate_learning_policy(preview); end if;
  return ecosort_private.learning_report('{}',player_id,coalesce(preview,policy.configuration),true)
    || jsonb_build_object('recommendations',ecosort_private.learning_recommendations(
      player_id,coalesce(preview,policy.configuration),case when preview is null then policy.revision end),
      'revision',policy.revision,'preview',preview is not null);
end;
$$;

create function public.ecosort_learning_me() returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare subject uuid := auth.uid(); policy ecosort_private.learning_policy; report jsonb;
begin
  if not ecosort_private.active_player_session(subject)
    or not exists(select 1 from ecosort_private.analytics_players where id=subject) then
    raise exception 'Active player session required' using errcode='42501';
  end if;
  select * into policy from ecosort_private.learning_policy order by revision desc limit 1;
  report := ecosort_private.learning_report('{}',subject,policy.configuration,true);
  return jsonb_build_object('schema',1,'revision',policy.revision,'summary',report->'summary',
    'categories',coalesce(report#>'{breakdowns,categories}','[]'),
    'recommendations',ecosort_private.learning_recommendations(subject,policy.configuration,policy.revision));
end;
$$;

create function public.ecosort_learning_admin_policy() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object('history',(
    select jsonb_agg(to_jsonb(h) order by revision desc) from
    (select * from ecosort_private.learning_policy order by revision desc limit 50) h),
    'articles',coalesce((select jsonb_agg(jsonb_build_object('id',id,'label',content->>'title') order by id)
      from ecosort_private.archive_content where kind='article'),'[]'::jsonb));
end;
$$;

create function public.ecosort_learning_admin_publish(expected_revision integer, config jsonb) returns integer
language plpgsql security definer set search_path='' as $$
declare current_revision integer;
begin
  perform ecosort_private.require_player_admin();
  perform ecosort_private.validate_learning_policy(config);
  lock table ecosort_private.learning_policy in share row exclusive mode;
  select max(revision) into current_revision from ecosort_private.learning_policy;
  if expected_revision is distinct from current_revision then
    raise exception 'Refresh the learning policy before publishing' using errcode='40001';
  end if;
  insert into ecosort_private.learning_policy(revision,configuration,published_by)
    values (current_revision+1,config,auth.uid());
  return current_revision+1;
end;
$$;

revoke all on function ecosort_private.validate_learning_policy(jsonb),
  ecosort_private.learning_rollup(bigint,bigint,jsonb),
  ecosort_private.learning_report(jsonb,uuid,jsonb,boolean),
  ecosort_private.learning_recommendations(uuid,jsonb,integer),
  public.ecosort_learning_admin_report(jsonb),public.ecosort_learning_admin_profile(uuid,jsonb),
  public.ecosort_learning_me(),public.ecosort_learning_admin_policy(),
  public.ecosort_learning_admin_publish(integer,jsonb) from public, anon, authenticated;
grant execute on function public.ecosort_learning_admin_report(jsonb),
  public.ecosort_learning_admin_profile(uuid,jsonb),public.ecosort_learning_me(),
  public.ecosort_learning_admin_policy(),public.ecosort_learning_admin_publish(integer,jsonb) to authenticated;

commit;
