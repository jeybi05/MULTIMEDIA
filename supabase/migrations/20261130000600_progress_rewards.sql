begin;

alter table ecosort_private.eco_ledger drop constraint eco_ledger_kind_check;
alter table ecosort_private.eco_ledger add constraint eco_ledger_kind_check
  check (kind in ('firstClear','star','perfect','stage','replay','level','purchase','adjustment','daily','bonus','achievement'));

create table ecosort_private.daily_templates (
  id text primary key check (id ~ '^[a-z0-9][a-z0-9_-]{0,63}$'),
  title text not null check (char_length(btrim(title)) between 1 and 120),
  description text not null check (char_length(description) <= 1500),
  objective text not null check (objective in ('clear','correct','accurate','flawless','level','stars')),
  mode text not null check (mode in ('catcher','maze','quiz')),
  target integer not null check (target between 1 and 10000),
  level_id text references ecosort_private.campaign_levels(level_id),
  min_accuracy integer not null default 80 check (min_accuracy between 1 and 100),
  coins integer not null check (coins between 1 and 10000),
  status text not null check (status in ('draft','published','archived')),
  revision integer not null default 1,
  rotation_order integer,
  check ((objective = 'level') = (level_id is not null))
);
insert into ecosort_private.daily_templates
  (id,title,description,objective,mode,target,coins,status,rotation_order)
values
('sort-15','Sort 15 items correctly','','correct','catcher',15,50,'published',1),
('sort-30','Sort 30 items correctly','','correct','catcher',30,90,'published',2),
('catcher-clear','Clear a Waste Catcher level','','clear','catcher',1,65,'published',3),
('catcher-80','Clear a level with 80% accuracy','','accurate','catcher',1,100,'published',4),
('maze-clear','Clear a Living Maze level','','clear','maze',1,65,'published',1),
('maze-deliver','Deliver eight items correctly','','correct','maze',8,75,'published',2),
('maze-80','Clear a maze with 80% accuracy','','accurate','maze',1,90,'published',3),
('maze-flawless','Clear a maze without incorrect deliveries','','flawless','maze',1,100,'published',4),
('quiz-5','Answer five questions correctly','','correct','quiz',5,50,'published',1),
('quiz-10','Answer ten questions correctly','','correct','quiz',10,90,'published',2),
('quiz-clear','Clear an Eco Quiz mission','','clear','quiz',1,65,'published',3),
('quiz-flawless','Clear a quiz without incorrect answers','','flawless','quiz',1,100,'published',4);

create table ecosort_private.daily_schedule (
  day date not null,
  mode text not null check (mode in ('catcher','maze','quiz')),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  claim_until timestamptz not null,
  template_id text not null references ecosort_private.daily_templates(id),
  definition jsonb not null,
  primary key (day, mode)
);
create table ecosort_private.daily_contributions (
  player_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  mode text not null,
  session_cursor bigint not null references ecosort_private.campaign_sessions(cursor_id) on delete cascade,
  level_id text not null,
  units integer not null check (units > 0),
  primary key (player_id, day, mode, session_cursor),
  foreign key (day,mode) references ecosort_private.daily_schedule(day,mode)
);
create table ecosort_private.honor_definitions (
  id text primary key,
  title text not null check (char_length(btrim(title)) between 1 and 120),
  description text not null check (char_length(description) <= 1500),
  rule text not null,
  parameter text,
  target integer not null check (target between 1 and 10000),
  icon text not null,
  reward_id text,
  coins integer not null check (coins between 0 and 10000),
  status text not null default 'published' check (status in ('published','archived')),
  revision integer not null default 1,
  check ((reward_id is not null) = (coins > 0))
);
create table ecosort_private.honor_unlocks (
  player_id uuid not null references auth.users(id) on delete cascade,
  honor_id text not null references ecosort_private.honor_definitions(id),
  unlocked_at timestamptz not null default clock_timestamp(),
  acknowledged_at timestamptz,
  definition jsonb not null,
  primary key (player_id,honor_id)
);
create table ecosort_private.honor_featured (
  player_id uuid primary key references auth.users(id) on delete cascade,
  honor_id text not null,
  foreign key (player_id,honor_id) references ecosort_private.honor_unlocks(player_id,honor_id)
);
create table ecosort_private.progress_reward_claims (
  player_id uuid not null references auth.users(id) on delete cascade,
  claim_key text not null,
  kind text not null check (kind in ('daily','bonus','achievement')),
  source text not null,
  revision integer not null,
  amount integer not null check (amount > 0),
  claimed_at timestamptz not null default clock_timestamp(),
  primary key (player_id,claim_key),
  foreign key (player_id,claim_key) references ecosort_private.eco_ledger(player_id,entry_key) on delete cascade
);

alter table ecosort_private.daily_templates enable row level security;
alter table ecosort_private.daily_schedule enable row level security;
alter table ecosort_private.daily_contributions enable row level security;
alter table ecosort_private.honor_definitions enable row level security;
alter table ecosort_private.honor_unlocks enable row level security;
alter table ecosort_private.honor_featured enable row level security;
alter table ecosort_private.progress_reward_claims enable row level security;
revoke all on ecosort_private.daily_templates, ecosort_private.daily_schedule,
  ecosort_private.daily_contributions, ecosort_private.honor_definitions, ecosort_private.honor_unlocks,
  ecosort_private.honor_featured, ecosort_private.progress_reward_claims from public, anon, authenticated;

insert into ecosort_private.honor_definitions (id,title,description,rule,parameter,target,icon,reward_id,coins) values
('A01','First Expedition','Complete your first eligible campaign level in any Tideglass Outpost station.','campaignLevelsCompleted',null,1,'compass','reward-title-a01',50),
('A02','Rising Explorer','Build steady field momentum across the Tideglass Outpost stations.','campaignLevelsCompleted',null,5,'sprout',null,0),
('A03','Seasoned Explorer','Chart paths across Sorting Depot, Living Maze, and Field Laboratory.','campaignLevelsCompleted',null,15,'map','reward-title-a03',100),
('A04','Veteran of the Outpost','Master half of the Tideglass Outpost campaign.','campaignLevelsCompleted',null,30,'shield',null,0),
('A05','Star Collector','Earn high-precision star ratings across your campaign expeditions.','campaignStarsEarned',null,30,'star',null,0),
('A06','Stellar Explorer','Reach 90 campaign stars through disciplined sorting and research.','campaignStarsEarned',null,90,'stars','reward-title-a06',175),
('B01','Sorting Rookie','Successfully complete your first Waste Catcher shift.','modeLevelsCompleted','catcher',1,'basket',null,0),
('B02','Sorting Specialist','Deliver 100 accurate waste placements across eligible Waste Catcher runs.','catcherCorrectActions',null,100,'recycle',null,0),
('B03','Precision Sorter','Finish an eligible Waste Catcher mission with 100% accuracy and at least 5 recorded items.','catcherPerfectRun',null,1,'target','reward-seal-b03',100),
('B04','Combo Commander','Maintain an unbroken sorting streak of 5 or more in Waste Catcher.','catcherBestCombo',null,5,'bolt',null,0),
('B05','Depot Veteran','Conquer half of the Sorting Depot campaign stages.','modeLevelsCompleted','catcher',10,'medal',null,0),
('B06','Sorting Depot Champion','Complete every Waste Catcher campaign level at the Sorting Depot.','modeLevelsCompleted','catcher',20,'trophy','reward-trophy-b06',300),
('C01','First Delivery','Guide your first materials safely through the Living Maze.','modeLevelsCompleted','maze',1,'route',null,0),
('C02','Material Courier','Complete 50 accurate material deliveries inside the Living Maze.','mazeCorrectDeliveries',null,50,'leaf',null,0),
('C03','Precision Navigator','Clear an eligible Living Maze level with zero wrong deliveries and 2+ recorded items.','mazeCleanRun',null,1,'navigation','reward-seal-c03',100),
('C04','Material Explorer','Successfully deliver Paper, Organic, Plastic, Glass, and Metal in the Living Maze.','mazeAllMaterials',null,5,'layers',null,0),
('C05','Maze Navigator','Master 10 distinct botanical labyrinths in the Living Maze.','modeLevelsCompleted','maze',10,'medal',null,0),
('C06','Living Maze Champion','Complete every Living Maze campaign level across all four garden stages.','modeLevelsCompleted','maze',20,'trophy','reward-trophy-c06',300),
('D01','First Experiment','Complete your first Field Laboratory research mission.','modeLevelsCompleted','quiz',1,'flask',null,0),
('D02','Knowledge Seeker','Answer 50 Eco Quiz challenges correctly across eligible missions.','quizCorrectOutcomes',null,50,'book',null,0),
('D03','Eco Scholar','Complete an eligible Eco Quiz mission with 100% recorded accuracy.','quizPerfectRun',null,1,'award','reward-title-d03',100),
('D04','Versatile Researcher','Solve at least one challenge correctly in all 6 Eco Quiz formats.','quizAllQuestionTypes',null,6,'science',null,0),
('D05','Laboratory Veteran','Complete 10 distinct Field Laboratory missions.','modeLevelsCompleted','quiz',10,'medal',null,0),
('D06','Field Laboratory Champion','Complete all 20 Field Laboratory Eco Quiz missions.','modeLevelsCompleted','quiz',20,'trophy','reward-trophy-d06',300),
('E01','Specimen Explorer','Encounter and catalog your first 5 distinct waste specimens.','archiveDiscovered',null,5,'search',null,0),
('E02','Waste Researcher','Discover half of the Tideglass Eco Archive specimen catalog.','archiveDiscovered',null,20,'archive',null,0),
('E03','Archive Keeper','Discover all 40 enabled waste specimens in the Eco Archive.','archiveDiscovered',null,40,'trophy','reward-trophy-e03',300),
('E04','First Mastery','Master a specimen with 5+ attempts, 3+ correct, and 80%+ accuracy.','archiveMastered',null,1,'verified',null,0),
('E05','Environmental Researcher','Master 10 unique waste specimens through consistent accuracy.','archiveMastered',null,10,'gem','reward-title-e05',175),
('F01','Biodegradable Expert','Sustain 80%+ accuracy across at least 10 recorded Biodegradable encounters.','classificationMastery','biodegradable',10,'eco',null,0),
('F02','Recycling Expert','Sustain 80%+ accuracy across at least 10 recorded Recyclable encounters.','classificationMastery','recyclable',10,'recycle',null,0),
('F03','Residual Waste Expert','Sustain 80%+ accuracy across at least 10 recorded Residual Waste encounters.','classificationMastery','residual',10,'shield',null,0),
('F04','Special Waste Expert','Sustain 80%+ accuracy across at least 10 recorded Special Waste encounters.','classificationMastery','special',10,'hazard',null,0),
('G01','Returning Explorer','Complete 10 distinct eligible gameplay sessions across any stations.','completedSessions',null,10,'history',null,0),
('G02','Dedicated Guardian','Complete 50 distinct eligible gameplay sessions across Tideglass Outpost.','completedSessions',null,50,'crown','reward-title-g02',175),
('H01','Three Stations, One Mission','Complete all 20 campaign levels in Waste Catcher, Living Maze, and Eco Quiz.','allStationsCompleted',null,3,'trifecta',null,0),
('H02','Perfect Constellation','Earn every campaign star across all 60 Tideglass Outpost levels.','allCampaignStars',null,180,'constellation','reward-trophy-h02',300),
('H03','Outpost Legend','Achieve complete campaign mastery, full Eco Archive discovery, and all four Environmental Mastery honors.','outpostLegend',null,3,'legend','reward-trophy-h03',300);

create function ecosort_private.reward_day(at_time timestamptz) returns date
language sql stable set search_path = '' as $$
  select (at_time at time zone 'Asia/Manila')::date;
$$;

create function ecosort_private.daily_schedule_template(board_day date, template ecosort_private.daily_templates, replace_slot boolean)
returns void language plpgsql set search_path = '' as $$
begin
  insert into ecosort_private.daily_schedule(day,mode,starts_at,ends_at,claim_until,template_id,definition)
  values (board_day,template.mode,board_day::timestamp at time zone 'Asia/Manila',
    (board_day+1)::timestamp at time zone 'Asia/Manila',
    (board_day+3)::timestamp at time zone 'Asia/Manila',template.id,to_jsonb(template))
  on conflict (day,mode) do update
  set template_id = excluded.template_id, definition = excluded.definition
  where replace_slot;
end;
$$;

create function ecosort_private.ensure_daily_schedule(board_day date)
returns void language plpgsql set search_path = '' as $$
declare
  station text;
  station_index integer := 0;
  chosen ecosort_private.daily_templates;
  available integer;
begin
  if (select count(*) from ecosort_private.daily_schedule where day = board_day) = 3 then return; end if;
  foreach station in array array['catcher','maze','quiz'] loop
    if not exists (select 1 from ecosort_private.daily_schedule where day = board_day and mode = station) then
      select count(*) into available from ecosort_private.daily_templates
      where mode = station and status = 'published' and rotation_order is not null;
      if available > 0 then
        select * into chosen from ecosort_private.daily_templates
        where mode = station and status = 'published' and rotation_order is not null
        order by rotation_order
        offset (((board_day - date '1970-01-01') / (station_index+1) + station_index) % available)
        limit 1;
        perform ecosort_private.daily_schedule_template(board_day,chosen,false);
      end if;
    end if;
    station_index := station_index + 1;
  end loop;
end;
$$;

create function ecosort_private.daily_units(actor uuid, board_day date, station text, objective text)
returns integer language sql stable set search_path = '' as $$
  select coalesce(sum(units),0)::integer from (
    select max(units) as units
    from ecosort_private.daily_contributions c
    where c.player_id=actor and c.day=board_day and c.mode=station
    group by case when objective='stars' then c.level_id else c.session_cursor::text end
  ) evidence;
$$;

create function ecosort_private.reward_campaign_eligible(payload jsonb) returns boolean
language sql immutable set search_path = '' as $$
  select (payload #> '{result,practice}') is distinct from 'true'::jsonb
     and (payload #> '{result,tutorial}') is distinct from 'true'::jsonb;
$$;

create function ecosort_private.daily_record(s ecosort_private.campaign_sessions) returns void
language plpgsql set search_path = '' as $$
declare
  board_day date := ecosort_private.reward_day(s.received_at);
  station text;
  schedule ecosort_private.daily_schedule;
  units integer;
begin
  if not ecosort_private.reward_campaign_eligible(s.submission)
      or ecosort_private.reward_day(s.ended_at) <> board_day or s.ended_at > s.received_at then return; end if;
  select mode into strict station from ecosort_private.campaign_levels where level_id=s.level_id;
  select * into schedule from ecosort_private.daily_schedule where day=board_day and mode=station;
  if not found then
    perform ecosort_private.ensure_daily_schedule(board_day);
    select * into schedule from ecosort_private.daily_schedule where day=board_day and mode=station;
    if not found then return; end if;
  end if;
  if s.ended_at < schedule.starts_at or s.received_at >= schedule.ends_at then return; end if;
  units := case schedule.definition->>'objective'
    when 'correct' then s.correct
    when 'clear' then s.completed::integer
    when 'level' then (s.completed and s.level_id=schedule.definition->>'level_id')::integer
    when 'accurate' then (s.completed and s.accuracy_total>0
      and s.correct*100 >= s.accuracy_total*(schedule.definition->>'min_accuracy')::integer)::integer
    when 'flawless' then (s.completed and s.correct>0 and s.incorrect=0 and s.unanswered=0)::integer
    when 'stars' then case when s.completed then s.stars else 0 end
  end;
  if units > 0 then
    insert into ecosort_private.daily_contributions values(s.player_id,board_day,station,s.cursor_id,s.level_id,units)
    on conflict do nothing;
  end if;
end;
$$;

-- Keep Archive and Honors on the same eligible specimen evidence.
create or replace view ecosort_private.archive_specimen_evidence as
with campaign as (
  select s.player_id, s.ended_at as observed_at, l.mode, s.receipt->'result' as payload
  from ecosort_private.campaign_sessions s
  join ecosort_private.campaign_levels l on l.level_id = s.level_id
  where ecosort_private.reward_campaign_eligible(s.submission)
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

create function ecosort_private.honor_metrics(actor uuid) returns jsonb
language sql stable set search_path = '' as $$
  with sessions as materialized (
    select s.*, l.mode from ecosort_private.campaign_sessions s
    join ecosort_private.campaign_levels l on l.level_id=s.level_id
    where s.player_id=actor and ecosort_private.reward_campaign_eligible(s.submission)
  ), levels as (
    select mode,level_id,max(stars) stars from sessions where completed group by mode,level_id
  ), mode_counts as (
    select mode,count(*) n from levels group by mode
  ), catcher_actions as (
    select s.cursor_id, a.outcome='correct' ok,
      count(*) filter(where a.outcome is distinct from 'correct') over(partition by s.cursor_id order by a.position) streak
    from sessions s cross join lateral jsonb_array_elements(s.receipt #> '{result,events}')
      with ordinality actions(event,position)
    cross join lateral (select actions.event->>'outcome' outcome, actions.position) a
    where s.mode='catcher'
  ), combos as (
    select count(*) n from catcher_actions where ok group by cursor_id,streak
  ), specimens as materialized (
    select * from ecosort_private.archive_specimen_evidence where player_id=actor
  ), classifications as (
    select coalesce(w.published->>'category',ci.catcher_bin) category,
      sum(s.correct) correct,sum(s.attempts) attempts from specimens s
    left join ecosort_private.waste_items w on w.id=s.item_id
    left join ecosort_private.campaign_items ci on ci.item_id=s.item_id
    where coalesce(w.published->>'category',ci.catcher_bin) in ('biodegradable','recyclable','residual','special')
    group by 1
  )
  select jsonb_build_object(
    'campaignLevelsCompleted',(select count(*) from levels),
    'campaignStarsEarned',(select coalesce(sum(stars),0) from levels),
    'modeLevelsCompleted',coalesce((select jsonb_object_agg(mode,n) from mode_counts),'{}'::jsonb),
    'catcherCorrectActions',coalesce(sum(correct) filter(where mode='catcher'),0),
    'catcherPerfectRun',coalesce(bool_or(completed and correct>=5 and incorrect=0 and unanswered=0) filter(where mode='catcher'),false)::integer,
    'catcherBestCombo',(select coalesce(max(n),0) from combos),
    'mazeCorrectDeliveries',coalesce(sum(correct) filter(where mode='maze'),0),
    'mazeCleanRun',coalesce(bool_or(completed and correct>=2 and incorrect=0) filter(where mode='maze'),false)::integer,
    'mazeAllMaterials',(select count(distinct e->>'selected') from sessions s
      cross join lateral jsonb_array_elements(s.receipt #> '{result,deliveries}') e
      where s.mode='maze' and e->>'outcome'='correct'),
    'quizCorrectOutcomes',coalesce(sum(correct) filter(where mode='quiz'),0),
    'quizPerfectRun',coalesce(bool_or(completed and correct>0 and incorrect=0 and unanswered=0) filter(where mode='quiz'),false)::integer,
    'quizAllQuestionTypes',(select count(distinct q.rules->>'kind') from sessions s
      cross join lateral jsonb_array_elements(s.receipt #> '{result,outcomes}') e
      join ecosort_private.campaign_questions q on q.question_id=e->>'questionId' and q.version=(e->>'version')::integer
      where s.mode='quiz' and e->>'mark'='correct'),
    'archiveDiscovered',(select count(*) from specimens),
    'archiveMastered',(select count(*) from specimens where mastered),
    'classificationMastery',coalesce((select jsonb_object_agg(category,
      case when correct*5>=attempts*4 then attempts else 0 end) from classifications),'{}'::jsonb),
    'completedSessions',count(*) filter(where completed),
    'allStationsCompleted',(select count(*) from mode_counts where n>=20),
    'allCampaignStars',(select coalesce(sum(stars),0) from levels),
    'outpostLegend',((select count(*) from levels)>=60)::integer +
      ((select count(*) from specimens)>=40)::integer +
      ((select count(*) from classifications where attempts>=10 and correct*5>=attempts*4)>=4)::integer
  ) from sessions;
$$;

create function ecosort_private.honor_value(metrics jsonb, rule text, parameter text)
returns integer language sql immutable set search_path = '' as $$
  select coalesce(case when parameter is null then (metrics->>rule)::integer
    else (metrics->rule->>parameter)::integer end,0);
$$;

create function ecosort_private.honor_reconcile(actor uuid, metrics jsonb, historical boolean default false)
returns void language sql set search_path = '' as $$
  insert into ecosort_private.honor_unlocks(player_id,honor_id,definition,acknowledged_at)
  select actor,d.id,to_jsonb(d),case when historical then now() else null end
  from ecosort_private.honor_definitions d
  where status='published' and ecosort_private.honor_value(metrics,d.rule,d.parameter)>=d.target
  on conflict do nothing;
$$;

create function ecosort_private.progress_after_campaign() returns trigger
language plpgsql set search_path = '' as $$
begin
  if ecosort_private.eco_eligible(new.player_id) and ecosort_private.reward_campaign_eligible(new.submission) then
    perform ecosort_private.eco_lock(new.player_id);
    perform ecosort_private.daily_record(new);
    perform ecosort_private.honor_reconcile(new.player_id,ecosort_private.honor_metrics(new.player_id));
  end if;
  return new;
end;
$$;
create trigger progress_campaign_reward after insert on ecosort_private.campaign_sessions
for each row execute function ecosort_private.progress_after_campaign();

-- Honor backfill uses accepted server evidence. Daily schedules begin at deployment.
do $$
declare actor uuid;
begin
  perform ecosort_private.ensure_daily_schedule(ecosort_private.reward_day(now()));
  for actor in select distinct player_id from ecosort_private.campaign_sessions
    where ecosort_private.eco_eligible(player_id) loop
    perform ecosort_private.honor_reconcile(actor,ecosort_private.honor_metrics(actor),true);
  end loop;
end;
$$;

create function ecosort_private.daily_board(actor uuid, board_day date, server_time timestamptz)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'day',board_day,'reset',(board_day+1)::timestamp at time zone 'Asia/Manila',
    'expired',server_time >= (board_day+3)::timestamp at time zone 'Asia/Manila',
    'bonusClaimed',exists(select 1 from ecosort_private.progress_reward_claims where player_id=actor and claim_key='daily-bonus:'||board_day),
    'bonusEligible',count(*)=3 and count(c.claim_key)=3 and server_time < (board_day+3)::timestamp at time zone 'Asia/Manila',
    'tasks',coalesce(jsonb_agg(s.definition || jsonb_build_object(
      'current',least((s.definition->>'target')::integer,p.units),
      'state',case when c.claim_key is not null then 'claimed'
        when server_time>=s.claim_until then 'expired'
        when p.units>=(s.definition->>'target')::integer then 'claimable'
        when p.units>0 then 'inProgress' else 'notStarted' end
    ) order by s.mode),'[]'::jsonb)
  )
  from ecosort_private.daily_schedule s
  cross join lateral (select ecosort_private.daily_units(actor,board_day,s.mode,s.definition->>'objective') units) p
  left join ecosort_private.progress_reward_claims c
    on c.player_id=actor and c.claim_key='daily:'||board_day||':'||s.mode
  where s.day=board_day;
$$;

create function public.ecosort_daily_state(expected_player uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := ecosort_private.require_eco_player(expected_player);
  server_time timestamptz := clock_timestamp();
  today date := ecosort_private.reward_day(server_time);
begin
  perform ecosort_private.ensure_daily_schedule(today);
  return jsonb_build_object(
    'now',server_time,'active',ecosort_private.daily_board(actor,today,server_time),
    'history',coalesce((
      select jsonb_agg(ecosort_private.daily_board(actor,h.day,server_time) order by h.day desc)
      from (select distinct day from ecosort_private.daily_contributions where player_id=actor and day<today order by day desc limit 14) h
    ),'[]'::jsonb)
  );
end;
$$;

create function public.ecosort_honors_state(expected_player uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := ecosort_private.require_eco_player(expected_player);
  metrics jsonb;
begin
  perform ecosort_private.eco_lock(actor);
  metrics := ecosort_private.honor_metrics(actor);
  perform ecosort_private.honor_reconcile(actor,metrics);
  return jsonb_build_object(
    'featured',(select honor_id from ecosort_private.honor_featured where player_id=actor),
    'items',coalesce((select jsonb_agg(
      coalesce(u.definition,to_jsonb(d)) || jsonb_build_object(
        'current',case when u.honor_id is not null then (u.definition->>'target')::integer
          else least(d.target,ecosort_private.honor_value(metrics,d.rule,d.parameter)) end,
        'unlockedAt',u.unlocked_at,'acknowledged',u.acknowledged_at is not null,'claimedAt',c.claimed_at
      ) order by d.id)
      from ecosort_private.honor_definitions d
      left join ecosort_private.honor_unlocks u on u.player_id=actor and u.honor_id=d.id
      left join ecosort_private.progress_reward_claims c on c.player_id=actor and c.claim_key='honor:'||d.id
      where d.status='published' or u.honor_id is not null
    ),'[]'::jsonb)
  );
end;
$$;

create function public.ecosort_honors_feature(expected_player uuid, honor text) returns void
language plpgsql security definer set search_path = '' as $$
declare actor uuid := ecosort_private.require_eco_player(expected_player);
begin
  if honor is null then
    delete from ecosort_private.honor_featured where player_id=actor;
  elsif exists(select 1 from ecosort_private.honor_unlocks where player_id=actor and honor_id=honor) then
    insert into ecosort_private.honor_featured values(actor,honor)
    on conflict (player_id) do update set honor_id=excluded.honor_id;
  else raise exception 'Unlock this honor before featuring it' using errcode='22023';
  end if;
end;
$$;

create function public.ecosort_honors_ack(expected_player uuid, honor_ids text[]) returns void
language plpgsql security definer set search_path = '' as $$
declare actor uuid := ecosort_private.require_eco_player(expected_player);
begin
  if coalesce(cardinality(honor_ids),0)>100 then raise exception 'Too many honors' using errcode='22023'; end if;
  update ecosort_private.honor_unlocks set acknowledged_at=clock_timestamp()
    where player_id=actor and honor_id=any(honor_ids) and acknowledged_at is null;
end;
$$;

create function public.ecosort_progress_claim(
  expected_player uuid, reward_kind text, source_id text, expected_revision integer,
  challenge_day date default null
) returns text language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := ecosort_private.require_eco_player(expected_player);
  server_time timestamptz;
  claim text;
  schedule ecosort_private.daily_schedule;
  award jsonb;
  amount integer;
  revision integer;
  source text;
  description text;
  item_ids text[];
begin
  perform ecosort_private.eco_lock(actor);
  server_time := clock_timestamp();
  if reward_kind='daily' and source_id in ('catcher','maze','quiz') and challenge_day is not null then
    claim := 'daily:'||challenge_day||':'||source_id;
    select * into schedule from ecosort_private.daily_schedule where day=challenge_day and mode=source_id;
    if not found then return 'unavailable'; end if;
    award := schedule.definition;
    if exists(select 1 from ecosort_private.progress_reward_claims where player_id=actor and claim_key=claim) then return 'alreadyClaimed'; end if;
    if server_time>=schedule.claim_until or server_time<schedule.starts_at then return 'expired'; end if;
    if ecosort_private.daily_units(actor,challenge_day,source_id,award->>'objective')<(award->>'target')::integer then return 'incomplete'; end if;
    source := award->>'id';
    description := award->>'title';
  elsif reward_kind='bonus' and challenge_day is not null then
    claim := 'daily-bonus:'||challenge_day;
    if exists(select 1 from ecosort_private.progress_reward_claims where player_id=actor and claim_key=claim) then return 'alreadyClaimed'; end if;
    if server_time>=(challenge_day+3)::timestamp at time zone 'Asia/Manila'
       or server_time<challenge_day::timestamp at time zone 'Asia/Manila' then return 'expired'; end if;
    if (select count(*) from ecosort_private.progress_reward_claims c
      where c.player_id=actor and c.kind='daily'
       and c.claim_key=any(array['daily:'||challenge_day||':catcher','daily:'||challenge_day||':maze','daily:'||challenge_day||':quiz']))<>3 then return 'incomplete'; end if;
    award := '{"revision":1,"coins":150}'::jsonb;
    source := challenge_day::text;
    description := 'Daily completion bonus';
  elsif reward_kind='achievement' and challenge_day is null then
    claim := 'honor:'||source_id;
    select definition into award from ecosort_private.honor_unlocks where player_id=actor and honor_id=source_id;
    if not found or award->>'reward_id' is null then return 'unavailable'; end if;
    source := source_id;
    description := award->>'title';
    item_ids := case source_id when 'B06' then array['title-sorter'] when 'C06' then array['title-pathfinder']
      when 'D03' then array['title-scholar'] when 'H03' then array['title-master','avatar-ecologist'] else array[]::text[] end;
  else
    return 'unavailable';
  end if;
  if exists(select 1 from ecosort_private.progress_reward_claims where player_id=actor and claim_key=claim) then return 'alreadyClaimed'; end if;
  revision := (award->>'revision')::integer;
  amount := (award->>'coins')::integer;
  if revision is distinct from expected_revision then return 'versionChanged'; end if;
  if not ecosort_private.eco_post(actor,claim,reward_kind,amount,source,description,claim) then return 'alreadyClaimed'; end if;
  insert into ecosort_private.progress_reward_claims(player_id,claim_key,kind,source,revision,amount)
    values(actor,claim,reward_kind,source,revision,amount);
  insert into ecosort_private.eco_ownership(player_id,item_id,source,evidence)
    select actor,item,description,claim from unnest(item_ids) item on conflict do nothing;
  return 'success';
end;
$$;

create function public.ecosort_progress_admin() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  return jsonb_build_object(
    'today',ecosort_private.reward_day(now()),
    'levels',(select jsonb_agg(jsonb_build_object('id',level_id,'mode',mode,'title',title)
      order by mode,level_number) from ecosort_private.campaign_levels),
    'templates',(select jsonb_agg(to_jsonb(t) order by mode,title,id) from ecosort_private.daily_templates t),
    'honors',(select jsonb_agg(to_jsonb(h) || jsonb_build_object(
      'unlocked',(select count(*) from ecosort_private.honor_unlocks u where u.honor_id=h.id),
      'claimed',(select count(*) from ecosort_private.progress_reward_claims c where c.claim_key='honor:'||h.id)
    ) order by h.id) from ecosort_private.honor_definitions h),
    'schedule',coalesce((select jsonb_agg(to_jsonb(s) || jsonb_build_object(
      'participants',(select count(distinct player_id) from ecosort_private.daily_contributions c where c.day=s.day and c.mode=s.mode),
      'completed',(select count(*) from (
        select distinct player_id from ecosort_private.daily_contributions c where c.day=s.day and c.mode=s.mode
      ) players where ecosort_private.daily_units(player_id,s.day,s.mode,s.definition->>'objective')>=(s.definition->>'target')::integer),
      'claimed',(select count(*) from ecosort_private.progress_reward_claims c where c.claim_key='daily:'||s.day||':'||s.mode)
    ) order by s.day desc,s.mode) from (select * from ecosort_private.daily_schedule order by day desc,mode limit 180) s),'[]'::jsonb),
    'unlocks',coalesce((select jsonb_agg(jsonb_build_object('player_id',player_id,'honor_id',honor_id,'unlocked_at',unlocked_at)
      order by unlocked_at desc,player_id,honor_id) from (
        select * from ecosort_private.honor_unlocks order by unlocked_at desc,player_id,honor_id limit 200
      ) u),'[]'::jsonb),
    'progress',coalesce((select jsonb_agg(to_jsonb(p) order by p.day desc,p.mode,p.player_id) from (
      select distinct c.player_id,c.day,c.mode,(s.definition->>'target')::integer target,
        ecosort_private.daily_units(c.player_id,c.day,c.mode,s.definition->>'objective') current
      from ecosort_private.daily_contributions c join ecosort_private.daily_schedule s using(day,mode)
      order by c.day desc,c.mode,c.player_id limit 200
    ) p),'[]'::jsonb),
    'claims',coalesce((select jsonb_agg(to_jsonb(c) order by claimed_at desc,player_id,claim_key)
      from (select * from ecosort_private.progress_reward_claims order by claimed_at desc,player_id,claim_key limit 200) c),'[]'::jsonb)
  );
end;
$$;

create function public.ecosort_daily_admin_template(template_id text, expected_revision integer, config jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare saved integer; chosen ecosort_private.daily_templates;
begin
  perform ecosort_private.require_player_admin();
  if config->>'objective'='stars' and (config->>'target')::integer >
      3*(select count(*) from ecosort_private.campaign_levels where mode=config->>'mode') then
    raise exception 'Star target exceeds the campaign mode total' using errcode='22023';
  end if;
  if config->>'objective'='level' and not exists (
    select 1 from ecosort_private.campaign_levels where level_id=config->>'level_id' and mode=config->>'mode'
  ) then raise exception 'Select a campaign level in this mode' using errcode='22023'; end if;
  if expected_revision is null then
    insert into ecosort_private.daily_templates(id,title,description,objective,mode,target,level_id,min_accuracy,coins,status)
    values(template_id,btrim(config->>'title'),coalesce(config->>'description',''),config->>'objective',
      config->>'mode',(config->>'target')::integer,nullif(config->>'level_id',''),
      (config->>'min_accuracy')::integer,(config->>'coins')::integer,config->>'status')
    on conflict do nothing returning revision into saved;
  else
    select * into chosen from ecosort_private.daily_templates where id=template_id for update;
    if chosen.mode is distinct from config->>'mode' and chosen.rotation_order is not null then
      raise exception 'Bundled rotation templates retain their mode' using errcode='22023';
    end if;
    update ecosort_private.daily_templates set title=btrim(config->>'title'),description=coalesce(config->>'description',''),
      objective=config->>'objective',mode=config->>'mode',target=(config->>'target')::integer,
      level_id=nullif(config->>'level_id',''),min_accuracy=(config->>'min_accuracy')::integer,
      coins=(config->>'coins')::integer,status=config->>'status',revision=revision+1
    where id=template_id and revision=expected_revision returning revision into saved;
  end if;
  if saved is null then raise exception 'Refresh before saving this template' using errcode='40001'; end if;
  return saved;
end;
$$;

create function public.ecosort_daily_admin_schedule(template_id text, expected_revision integer, board_day date)
returns void language plpgsql security definer set search_path = '' as $$
declare template ecosort_private.daily_templates;
begin
  perform ecosort_private.require_player_admin();
  if board_day is null or board_day<=ecosort_private.reward_day(clock_timestamp()) or board_day>ecosort_private.reward_day(clock_timestamp())+365
    then raise exception 'Choose a future Manila date within one year' using errcode='22023'; end if;
  select * into template from ecosort_private.daily_templates t where t.id=template_id and t.status='published' and t.revision=expected_revision for share;
  if not found then raise exception 'Refresh and choose a published template' using errcode='40001'; end if;
  perform ecosort_private.daily_schedule_template(board_day,template,true);
end;
$$;

create function public.ecosort_daily_admin_unschedule(board_day date, station text, expected_template text, expected_revision integer)
returns boolean language plpgsql security definer set search_path = '' as $$
begin
  perform ecosort_private.require_player_admin();
  if board_day<=ecosort_private.reward_day(clock_timestamp()) then
    raise exception 'Only future dates can be unscheduled' using errcode='22023'; end if;
  delete from ecosort_private.daily_schedule where day=board_day and mode=station and template_id=expected_template
    and (definition->>'revision')::integer=expected_revision;
  return found;
end;
$$;

create function public.ecosort_honors_admin_save(honor text, expected_revision integer, config jsonb)
returns integer language plpgsql security definer set search_path = '' as $$
declare saved integer; definition ecosort_private.honor_definitions; maximum integer; actor uuid;
begin
  perform ecosort_private.require_player_admin();
  select * into definition from ecosort_private.honor_definitions where id=honor for update;
  maximum := case definition.rule
    when 'campaignLevelsCompleted' then 60 when 'modeLevelsCompleted' then 20
    when 'campaignStarsEarned' then 180 when 'allCampaignStars' then 180
    when 'catcherPerfectRun' then 1 when 'mazeCleanRun' then 1 when 'quizPerfectRun' then 1
    when 'mazeAllMaterials' then 5 when 'quizAllQuestionTypes' then 6
    when 'allStationsCompleted' then 3 when 'outpostLegend' then 3 else 10000 end;
  if (config->>'target')::integer > maximum then
    raise exception 'Target exceeds the supported rule limit' using errcode='22023'; end if;
  update ecosort_private.honor_definitions set title=btrim(config->>'title'),description=coalesce(config->>'description',''),
    target=(config->>'target')::integer, coins=(config->>'coins')::integer,status=config->>'status',revision=revision+1
  where id=honor and revision=expected_revision returning revision into saved;
  if saved is null then raise exception 'Refresh before saving this honor' using errcode='40001'; end if;
  if config->>'status'='published' then
    for actor in select distinct player_id from ecosort_private.campaign_sessions
      where ecosort_private.eco_eligible(player_id) loop
      perform ecosort_private.honor_reconcile(actor,ecosort_private.honor_metrics(actor));
    end loop;
  end if;
  return saved;
end;
$$;

revoke all on function public.ecosort_daily_state(uuid), public.ecosort_honors_state(uuid),
  public.ecosort_honors_feature(uuid,text), public.ecosort_honors_ack(uuid,text[]),
  public.ecosort_progress_claim(uuid,text,text,integer,date), public.ecosort_progress_admin(),
  public.ecosort_daily_admin_template(text,integer,jsonb), public.ecosort_daily_admin_schedule(text,integer,date),
  public.ecosort_daily_admin_unschedule(date,text,text,integer), public.ecosort_honors_admin_save(text,integer,jsonb)
from public, anon, authenticated;
grant execute on function public.ecosort_daily_state(uuid), public.ecosort_honors_state(uuid),
  public.ecosort_honors_feature(uuid,text), public.ecosort_honors_ack(uuid,text[]),
  public.ecosort_progress_claim(uuid,text,text,integer,date), public.ecosort_progress_admin(),
  public.ecosort_daily_admin_template(text,integer,jsonb), public.ecosort_daily_admin_schedule(text,integer,date),
  public.ecosort_daily_admin_unschedule(date,text,text,integer), public.ecosort_honors_admin_save(text,integer,jsonb)
to authenticated;

commit;
