import assert from 'node:assert/strict';
import {readFile,readdir} from 'node:fs/promises';
import {createRequire} from 'node:module';

const {PGlite} = createRequire(import.meta.url)('@electric-sql/pglite');
const db = new PGlite();
const [p,q,a] = ['a','b','c'].map(x=>x.repeat(8)+'-'+x.repeat(4)+'-'+x.repeat(4)+'-'+x.repeat(4)+'-'+x.repeat(12));
const sid='dd111111-dd11-dd11-dd11-dd1111111111';
try {
await db.exec(`
  create role anon; create role authenticated; create role service_role;
  create schema auth; create schema storage;
  create table auth.users(id uuid primary key,email text,raw_user_meta_data jsonb, banned_until timestamptz,email_confirmed_at timestamptz,created_at timestamptz default now(),last_sign_in_at timestamptz,is_anonymous boolean default false);
  create table auth.sessions(id uuid,user_id uuid);
  create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
  create function auth.jwt() returns jsonb language sql stable as $$select jsonb_build_object('session_id',current_setting('request.jwt.claim.session',true))$$;
  create table storage.buckets(id text primary key,name text,public boolean,file_size_limit int,allowed_mime_types text[]);
  create table storage.objects(bucket_id text,name text);
  create function storage.allow_any_operation(text[]) returns boolean language sql stable as $$select false$$;
  alter table storage.objects enable row level security;
`);
for (const f of (await readdir('supabase/migrations')).sort()) await db.exec((await readFile('supabase/migrations/'+f,'utf8')).replace(/^\uFEFF/,''));
const run=(sql,params=[])=>db.query(sql,params);
const rpc=async (name,...args)=>(await run('select public.'+name+'('+args.map((_,i)=>'$'+(i+1)).join(',')+') result',args)).rows[0].result;
for(const id of [p,q,a]) {
 await run('insert into auth.users(id,email,email_confirmed_at) values ($1,$2,now())',[id,id+'@example.test']);
 await run('insert into auth.sessions values ($1,$2)',[sid,id]);
}
await run('insert into ecosort_private.admins values ($1)',[a]);
const role=async id=>{
 await db.exec('set role authenticated');
 await run("select set_config('request.jwt.claim.sub',$1,false), set_config('request.jwt.claim.session',$2,false)",[id,sid]);
};
await db.exec('reset role');
await run("update auth.users set raw_user_meta_data=jsonb_build_object('username',case id when $1 then 'reef_one' else 'reef_two' end,'full_name','Private name')",[p]);
await role(p);
const at=new Date();
const receipt={id:'18f-catcher-proof',levelId:'wc-sorting-basics',completed:true,score:800,stars:3,at:at.toISOString(),result:{
 gameModeId:'catcher',stageId:'depot',startedAt:new Date(at.getTime()-20000).toISOString(),
 durationMs:20000,correct:8,incorrect:0,missed:0,remainingLives:5,
 events:Array.from({length:8},(_,i)=>({runtimeId:String(i+1),itemId:'banana',selected:'biodegradable',outcome:'correct',scoreChange:100,elapsedMs:i*2300}))
}};

const openingWave = count => ({
  ...receipt, id: 'catcher-opening-wave', completed: false, score: count * 100, stars: 0,
  result: {
    ...receipt.result, durationMs: 1000, correct: count,
    events: receipt.result.events.slice(0, count).map((event, i) => ({
      ...event, elapsedMs: (i + 1) * 200,
    })),
  },
});
// Three early drops pass the count check, and still need a valid terminal result.
await assert.rejects(rpc('ecosort_campaign_submit',p,openingWave(3)), /Session ended before a terminal result/);
await assert.rejects(rpc('ecosort_campaign_submit',p,openingWave(4)), /Invalid session evidence count/);

await rpc('ecosort_campaign_submit',p,receipt);
await rpc('ecosort_campaign_submit',p,receipt);
await rpc('ecosort_campaign_submit',p,{...receipt,id:'ranking-practice-proof',result:{...receipt.result,practice:true}});
const lower={...receipt,id:'ranking-lower-proof',score:685,stars:2,result:{...receipt.result,correct:7,missed:1,events:receipt.result.events.map((e,i)=>i===7?{...e,selected:null,outcome:'missed',scoreChange:-15}:e)}};
await rpc('ecosort_campaign_submit',p,lower);
const restored = await rpc('ecosort_campaign_read',p,0);
assert.equal(restored.receipts.filter(row=>row.id===receipt.id).length,1);
assert.equal(restored.receipts.find(row=>row.id===receipt.id).score,800);
const incremental = await rpc('ecosort_campaign_read',p,restored.cursor);
assert.deepEqual(incremental.receipts,[]);
await assert.rejects(rpc('ecosort_campaign_submit',p,{...receipt,score:801}), /Session identifier already used/);
await new Promise(resolve=>setTimeout(resolve,10));
await role(q);
await rpc('ecosort_campaign_submit',q,{...receipt,id:'ranking-other-proof'});
const day = at.toISOString().slice(0,10);
await assert.rejects(rpc('ecosort_admin_report','games',{},0),/Administrator access/);
await role(a);
const dashboard = await rpc('ecosort_admin_dashboard',day,day);
assert.equal(dashboard.summary.totalGameSessions,3);
assert.equal(dashboard.summary.averageAccuracy,95.8);
assert.equal(dashboard.summary.completedLevels,2);
assert.equal(dashboard.summary.totalRegisteredPlayers,2);
assert.equal(dashboard.summary.activePlayers,2);
assert.equal(dashboard.summary.publishedLevels,60);
assert.equal(dashboard.charts.gamesPlayed[0].value,3);
const report = (name,filters={}) => rpc('ecosort_admin_report',name,filters,0);
for (const name of ['games','levels','players','registrations','participation','ranks','items','selections','quiz','archive','coverage','transactions','cosmetics','ownership','economyTrend']) {
 const data=await report(name);
 assert.ok(Array.isArray(data.rows));
}
assert.equal((await report('items',{game:'catcher',category:'biodegradable'})).rows[0][5],1);
assert.equal((await report('games',{game:'quiz'})).metrics[0],0);
assert.equal((await report('games',{from:'2000-01-01',to:'2000-01-01'})).rows.length,0);
assert.equal((await report('transactions')).metrics[0],dashboard.summary.totalEcoCoinsIssued);
await assert.rejects(report('games',{completion:'unrecognized'}),/Invalid report filters/);
const narrow={from:day,to:day,game:'catcher',stage:'depot',level:'wc-sorting-basics',player:'reef_one',completion:'cleared'};
const narrowed=await report('levels',narrow);
assert.deepEqual(narrowed.metrics,[2,1,2,93.8]);
assert.equal(narrowed.rows[0][2],'Sorting Basics');
assert.equal((await report('ranks')).rows[0][0],'Eco Rookie');
assert.equal((await report('coverage',{category:'biodegradable'})).rows[0][0],'Biodegradable');
assert.equal((await report('participation')).rows[0][1],2);
const old = await rpc('ecosort_admin_dashboard','2000-01-01','2000-01-01');
assert.equal(old.summary.totalGameSessions,0);
assert.equal(old.summary.averageAccuracy,null);
assert.deepEqual(old.charts.gamesPlayed,[]);
assert.deepEqual(old.activity.completedSessions,[]);
await db.exec('reset role');
await db.exec('set role anon');
await assert.rejects(report('games'), /permission denied/);
await assert.rejects(rpc('ecosort_admin_dashboard',day,day), /permission denied/);
await db.exec('reset role');
const offer=(await run("select id,price,category from ecosort_private.eco_catalog where price is not null and min_level <= 1 and not included order by price,id limit 1")).rows[0];
await role(a);
await rpc('ecosort_eco_admin_adjust',p,sid,offer.price,'Analytics QA');
await role(p);
assert.equal((await rpc('ecosort_eco_buy',p,offer.id,offer.price+1)).status,'priceChanged');
assert.equal((await rpc('ecosort_eco_buy',p,offer.id,offer.price)).status,'success');
assert.equal((await rpc('ecosort_eco_buy',p,offer.id,offer.price)).status,'alreadyOwned');
assert.equal(await rpc('ecosort_eco_equip',p,offer.category,offer.id),'success');
assert.equal(await rpc('ecosort_progress_claim',p,'achievement','A01',1,null),'success');
assert.equal(await rpc('ecosort_progress_claim',p,'achievement','A01',1,null),'alreadyClaimed');
assert.equal((await rpc('ecosort_player_identity',p)).revision,0);
await assert.rejects(rpc('ecosort_player_identity',q),error=>error.code==='42501');
await assert.rejects(rpc('ecosort_player_identity_save',p,0,'Reef Explorer','avatar-ecologist'),
  /Avatar is unavailable/);
const identity = await rpc('ecosort_player_identity_save',p,0,'Reef Explorer','lin');
assert.deepEqual(identity,{displayName:'Reef Explorer',avatarId:'lin',username:'reef_one',revision:1,guideFinished:true});
assert.deepEqual(await rpc('ecosort_player_identity_save',p,0,'Reef Explorer','lin'),identity);
await assert.rejects(rpc('ecosort_player_identity_save',p,0,'Stale edit','kai'),error=>error.code==='40001');
await assert.rejects(rpc('ecosort_players_admin_full_profile',p),error=>error.code==='42501');
await role(a);
const playerProfile = await rpc('ecosort_players_admin_full_profile',p);
assert.equal(playerProfile.player.displayName,'Reef Explorer');
assert.equal(playerProfile.player.avatarId,'lin');
assert.equal(playerProfile.player.walletSpent,offer.price);
assert.equal(playerProfile.sections.wallet.filter(row=>row.fields.Type==='purchase').length,1);
assert.ok(playerProfile.sections.collection.some(row=>row.fields['Cosmetic ID']===offer.id));
assert.ok(playerProfile.sections.achievements.some(row=>row.fields['Achievement ID']==='A01'&&row.fields.Status==='Claimed'));
assert.ok(playerProfile.sections.dailyChallenges.some(row=>row.fields['Date (Manila)']));
assert.ok(playerProfile.sections.equipment.some(row=>row.fields['Cosmetic ID']===offer.id));
assert.equal((await rpc('ecosort_players_admin_full_profile',q)).sections.wallet
  .filter(row=>row.fields.Type==='purchase').length,0);
assert.ok((await rpc('ecosort_players_admin_roster')).players.some(player=>player.id===p&&player.displayName==='Reef Explorer'));
const purchases = await report('transactions',{transaction:'purchase',player:'reef_one'});
assert.deepEqual(purchases.metrics,[0,offer.price,1,0]);
assert.equal(purchases.rows[0][3],-offer.price);
assert.deepEqual((await report('cosmetics',{player:'reef_one'})).metrics.slice(1,3),[offer.price,1]);
const achievement = await report('transactions',{transaction:'achievement',player:'reef_one'});
assert.deepEqual(achievement.metrics,[50,0,0,50]);
assert.equal((await report('ownership',{player:'reef_one'})).rows.some(r=>r[1]===1),true);
const allLedger = await report('transactions');
const after = await rpc('ecosort_admin_dashboard',day,day);
assert.equal(after.summary.totalEcoCoinsIssued,allLedger.metrics[0]);
assert.equal(after.summary.totalEcoCoinsSpent,allLedger.metrics[1]);
assert.equal(after.charts.cosmeticPurchases[0].value,1);
assert.ok(after.activity.achievementUnlocks.length > 0);
assert.equal(after.activity.cosmeticPurchases.length,1);
await db.exec('reset role');
const questions=(await run("select question_id,rules from ecosort_private.campaign_questions where version=1 and (rules->>'difficulty')::int <= 2 order by question_id")).rows;
const chosen=new Set();
const outcomes=['visual','truth','visual','scenario','truth'].map((kind,i)=>{
 const q=questions.find(x=>x.rules.kind===kind&&!chosen.has(x.question_id));
 chosen.add(q.question_id);
 return {questionId:q.question_id,version:1,elapsedMs:i*2000,mark:'correct',response:q.rules.answer,points:100};
});
await role(p);
await assert.rejects(rpc('ecosort_game_statistics','catcher'), error=>error.code==='42501');
const fixed = {at: at.toISOString(), completed:false, score:0, stars:0};
await rpc('ecosort_campaign_submit',p,{
 ...fixed,id:'analytics-maze-proof',levelId:'maze-l1',result:{
   gameModeId:'maze',stageId:'maze-garden',startedAt:new Date(at.getTime()-60000).toISOString(),
   durationMs:60000,correct:0,incorrect:1,unfinished:0,remainingLives:4,
   deliveries:[{itemId:'banana',selected:'paper',outcome:'incorrect',elapsedMs:1000,scoreChange:0}],
 }
});
await rpc('ecosort_campaign_submit',p,{
 ...fixed,id:'analytics-quiz-proof',levelId:'quiz-l1',completed:true,score:500,stars:3,result:{
   gameModeId:'quiz',stageId:'quiz-foundations',startedAt:new Date(at.getTime()-20000).toISOString(),
   durationMs:20000,energy:5,outcomes,
 }
});
await role(a);
const gameStatistics = mode => rpc('ecosort_game_statistics',mode);
await assert.rejects(gameStatistics('unknown'), error=>error.code==='22023');
for (const [mode, attempts, completed, latest] of [
  ['catcher',3,3,'Sorting Basics'],
  ['maze',1,0,'First Garden Path'],
  ['quiz',1,1,'First Research Mission'],
]) {
  const stats=await gameStatistics(mode);
  assert.equal(stats.totalAttempts,attempts);
  assert.equal(stats.completedSessions,completed);
  assert.equal(stats.failedSessions,attempts-completed);
  assert.ok(stats.averageDurationSeconds>0);
  assert.equal(stats.popularLevels[0].count,attempts);
  assert.equal(stats.recentActivity.length,attempts);
  assert.equal(stats.recentActivity[0].title,latest);
  assert.ok(!JSON.stringify(stats).includes('@example.test'));
}
assert.equal((await gameStatistics('maze')).commonMistakes[0].count,1);
assert.equal((await gameStatistics('quiz')).averageScore,500);
const allGames = await report('games',{from:day,to:day});
assert.equal(allGames.rows.length,3);
assert.deepEqual(allGames.metrics,[5,2,4,77.5]);
assert.equal((await report('games',{game:'maze',completion:'failed'})).rows[0][8],100);
assert.deepEqual((await report('selections',{game:'maze',category:'organic'})).rows,[['Maze Waste Sorting','organic','paper',1]]);
assert.equal((await report('quiz',{game:'quiz'})).rows.length,5);
assert.ok((await report('quiz',{game:'quiz'})).rows.every(r=>r[0]==='Campaign'&&r[4]===1&&r[7]===100));
assert.ok(!JSON.stringify(allGames).includes('@example.test'));
const gameAudit = (await rpc('ecosort_security_audit','game','reef_one',0)).events;
assert.equal(gameAudit.filter(e=>e.action==='game.level_cleared').length,3);
assert.ok(gameAudit.some(e=>e.action==='game.level_attempted'&&e.after_state.mode==='maze'));
const shopAudit = (await rpc('ecosort_security_audit','shop','reef_one',0)).events;
assert.equal(shopAudit.filter(e=>e.action==='shop.purchase').length,1);
assert.ok(shopAudit.some(e=>e.action==='shop.equipment'));
assert.ok((await rpc('ecosort_security_audit','rewards','reef_one',0)).events.some(e=>e.action==='rewards.achievement_claimed'));
const learning = filters => rpc('ecosort_learning_admin_report',filters);
const historyBefore = await rpc('ecosort_learning_admin_profile',p,null);
assert.deepEqual((await learning({game:'catcher',category:'biodegradable',player:'reef_one',from:day,to:day})).summary,
  {attempts:15,correct:15,incorrect:0,accuracy:100,status:'mastered',players:1});
assert.deepEqual((await learning({game:'maze',material:'organic',level:'maze-l1'})).summary,
  {attempts:1,correct:0,incorrect:1,accuracy:0,status:'insufficient',players:1});
assert.equal((await learning({game:'quiz'})).summary.attempts,2);
assert.equal((await learning({from:'2000-01-01',to:'2000-01-01'})).summary.accuracy,null);
await assert.rejects(learning({game:'quiz',level:'maze-l1'}),error=>error.code==='22023');
assert.equal(historyBefore.recommendations.length,0);
await role(q);
const repeatedWrong={...receipt,id:'learning-repeated-misses',completed:false,score:0,stars:0,result:{
 ...receipt.result,correct:0,incorrect:5,remainingLives:0,
 events:receipt.result.events.slice(0,5).map(e=>({...e,selected:'recyclable',outcome:'incorrect',scoreChange:0}))
}};
await rpc('ecosort_campaign_submit',q,repeatedWrong);
await rpc('ecosort_campaign_submit',q,repeatedWrong);
const self = await rpc('ecosort_learning_me');
assert.equal(self.summary.attempts,13);
assert.equal(self.summary.incorrect,5);
assert.deepEqual(self.recommendations.map(r=>r.kind),['category','level','specimen']);
assert.ok(self.recommendations.every(r=>r.reason.includes('5 incorrect')&&r.revision===1));
await assert.rejects(learning({}),error=>error.code==='42501');
await assert.rejects(rpc('ecosort_learning_admin_profile',p,null),error=>error.code==='42501');
await assert.rejects(rpc('ecosort_learning_admin_policy'),error=>error.code==='42501');
await assert.rejects(rpc('ecosort_learning_admin_publish',1,{}),error=>error.code==='42501');
await assert.rejects(run('select * from ecosort_private.learning_evidence'),error=>error.code==='42501');
await role(a);
assert.deepEqual((await learning({})).practicePlayers.map(r=>r.id),[q]);
const config=(await rpc('ecosort_learning_admin_policy')).history[0].configuration;
const preview = {...config,rules:['article'],articles:{biodegradable:'test-organics'}};
await assert.rejects(rpc('ecosort_learning_admin_profile',q,preview),error=>error.code==='22023');
await rpc('ecosort_archive_publish_content','article','test-organics',{title:'Composting guide',body:'Separate food scraps for composting.'},null);
const draft=await rpc('ecosort_learning_admin_profile',q,preview);
assert.equal(draft.preview,true);
assert.equal(draft.recommendations[0].targetId,'test-organics');
assert.equal(draft.recommendations[0].revision,null);
assert.equal((await rpc('ecosort_learning_admin_policy')).history.length,1);
await assert.rejects(rpc('ecosort_learning_admin_publish',1,{...config,minimumAttempts:2}),error=>error.code==='22023');
assert.equal(await rpc('ecosort_learning_admin_publish',1,preview),2);
await assert.rejects(rpc('ecosort_learning_admin_publish',1,config),error=>error.code==='40001');
assert.deepEqual((await rpc('ecosort_learning_admin_policy')).history.map(r=>r.revision),[2,1]);
assert.deepEqual((await rpc('ecosort_learning_admin_profile',p,null)).assessments,historyBefore.assessments);
await role(q);
assert.deepEqual((await rpc('ecosort_learning_me')).recommendations.map(r=>r.kind),['article']);
await role(p);
assert.equal((await rpc('ecosort_learning_me')).summary.incorrect,1);
await assert.rejects(rpc('ecosort_eco_admin_rules'),/Administrator access/);
await assert.rejects(rpc('ecosort_eco_admin_reward_rules_save',0,{},'Denied update'),/Administrator access/);
const savedWallet = await rpc('ecosort_eco_state',p);
await role(a);
const rules = await rpc('ecosort_eco_admin_rules');
assert.equal(rules.xpPerLevel,500);
assert.equal(rules.ranks.at(-1).name,'Eco Legend');
assert.ok(rules.milestones.some(row=>row.level===21));
const change = {...rules.rewards, first_clear:65, star:25, replays_per_day:0};
await assert.rejects(rpc('ecosort_eco_admin_reward_rules_save',0,{...change,star:-1},'Invalid test amount'),error=>error.code==='23514');
assert.equal(await rpc('ecosort_eco_admin_reward_rules_save',0,change,'Adjust campaign QA rewards'),1);
await assert.rejects(rpc('ecosort_eco_admin_reward_rules_save',0,change,'Stale edit from QA'),error=>error.code==='40001');
await db.exec('reset role');
const audit = (await run("select reason,actor from ecosort_private.operations_audit where action='economy.reward_rules'")).rows;
assert.deepEqual(audit,[{reason:'Adjust campaign QA rewards',actor:a}]);
const freshPlayer='eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee';
await run('insert into auth.users(id,email,email_confirmed_at) values ($1,$2,now())',[freshPlayer,'new@example.test']);
await run('insert into auth.sessions values ($1,$2)',[sid,freshPlayer]);
await role(freshPlayer);
await rpc('ecosort_campaign_submit',freshPlayer,{...receipt,id:'changed-rule-first-clear'});
const freshWallet = await rpc('ecosort_eco_state',freshPlayer);
assert.equal(freshWallet.ledger.find(row=>row.type==='firstClear').amount,65);
assert.deepEqual(freshWallet.ledger.filter(row=>row.type==='star').map(row=>row.amount),[25,25,25]);
await rpc('ecosort_campaign_submit',freshPlayer,{...receipt,id:'changed-rule-replay'});
assert.equal((await rpc('ecosort_eco_state',freshPlayer)).balance,freshWallet.balance);
await role(p);
assert.equal((await rpc('ecosort_eco_state',p)).balance,savedWallet.balance);
await assert.rejects(
  rpc('ecosort_eco_admin_rank_name_save',1,0,'Eco Beginner','Unauthorized rename'),
  /Administrator access/
);
assert.equal((await rpc('ecosort_eco_state',p)).rankNames['1'],'Eco Rookie');
await role(a);
const oldRankRows=(await rpc('ecosort_admin_report','ranks',{},0)).rows;
await assert.rejects(rpc('ecosort_eco_admin_rank_name_save',2,0,'Eco Novice','Invalid tier'),error=>error.code==='40001');
await assert.rejects(rpc('ecosort_eco_admin_rank_name_save',1,0,'eco explorer','Duplicate label'),error=>error.code==='23505');
await assert.rejects(rpc('ecosort_eco_admin_rank_name_save',1,0,'<bad>','Invalid label'),error=>error.code==='22023');
assert.equal(await rpc('ecosort_eco_admin_rank_name_save',1,0,' Eco Beginner ','Campaign branding'),1);
await assert.rejects(rpc('ecosort_eco_admin_rank_name_save',1,0,'Eco Novice','Stale rename'),error=>error.code==='40001');
const renamedRules=await rpc('ecosort_eco_admin_rules');
assert.equal(renamedRules.xpPerLevel,rules.xpPerLevel);
assert.deepEqual(renamedRules.milestones,rules.milestones);
assert.deepEqual(renamedRules.ranks.map(row=>row.level),[1,3,6,9,13,17,21]);
assert.deepEqual(renamedRules.ranks[0],{level:1,name:'Eco Beginner',revision:1});
assert.equal((await rpc('ecosort_players_admin_full_profile',p)).player.rank,'Eco Beginner');
assert.deepEqual((await rpc('ecosort_admin_report','ranks',{},0)).rows,
  oldRankRows.map(row=>row[0]==='Eco Rookie'?['Eco Beginner',...row.slice(1)]:row));
await role(p);
const renamedWallet=await rpc('ecosort_eco_state_v2',p,[]);
assert.equal(renamedWallet.rankNames['1'],'Eco Beginner');
assert.equal(renamedWallet.level,savedWallet.level);
assert.equal(renamedWallet.balance,savedWallet.balance);
await db.exec('reset role');
assert.deepEqual((await run("select reason,actor from ecosort_private.operations_audit where action='economy.rank_name'")).rows,
  [{reason:'Campaign branding',actor:a}]);
await db.exec('reset role; set role anon');
await assert.rejects(rpc('ecosort_learning_me'),error=>error.code==='42501');
await assert.rejects(learning({}),error=>error.code==='42501');
await assert.rejects(rpc('ecosort_eco_admin_rules'),error=>error.code==='42501');
console.log('Economy settings checks passed: admin access, validation, revision, audit and future campaign payouts.');
console.log('Rank naming checks passed: access, revisions, fixed thresholds, player labels, and reports.');
console.log('Phase 18M checks passed: accepted evidence, classification filters, minimum evidence, explained recommendations, policy preview and history, and access isolation.');
console.log('Analytics assertions passed: migration chain, grants, UTC date and cohort filters, deduplicated validated sessions in all three games, accuracy, item evidence, empty periods, confirmed purchases, ownership and achievement rewards.');
} finally { await db.close(); }




