import assert from 'node:assert/strict';
import {readFile,readdir} from 'node:fs/promises';
import {createRequire} from 'node:module';

const {PGlite} = createRequire(import.meta.url)('@electric-sql/pglite');
const db = new PGlite();
const [p,q,a] = ['a','b','c'].map(x=>x.repeat(8)+'-'+x.repeat(4)+'-'+x.repeat(4)+'-'+x.repeat(4)+'-'+x.repeat(12));
const sid='dd111111-dd11-dd11-dd11-dd1111111111';
try {
await db.exec(`
  create role anon; create role authenticated;
  create schema auth; create schema storage;
  create table auth.users(id uuid primary key,email text,raw_user_meta_data jsonb, banned_until timestamptz,email_confirmed_at timestamptz,created_at timestamptz default now(),last_sign_in_at timestamptz,is_anonymous boolean default false);
  create table auth.sessions(id uuid,user_id uuid,not_after timestamptz);
  create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
  create function auth.jwt() returns jsonb language sql stable as $$select jsonb_build_object('session_id',current_setting('request.jwt.claim.session',true))$$;
  create table storage.buckets(id text primary key,name text,public boolean,file_size_limit int,allowed_mime_types text[]);
  create table storage.objects(bucket_id text,name text,metadata jsonb,owner_id text);
  create function storage.allow_any_operation(allowed text[]) returns boolean language sql stable
    as $$select current_setting('storage.operation',true) = any(allowed)$$;
  alter table storage.objects enable row level security;
  grant usage on schema storage to anon, authenticated;
  grant select, insert, delete, update on storage.objects to anon, authenticated;
`);
for (const f of (await readdir('supabase/migrations')).sort()) await db.exec((await readFile('supabase/migrations/'+f,'utf8')).replace(/^\uFEFF/,''));
const run=(sql,params=[])=>db.query(sql,params);
const rpc=async (name,...args)=>(await run('select public.'+name+'('+args.map((_,i)=>'$'+(i+1)).join(',')+') result',args)).rows[0].result;
for(const id of [p,q,a]) {
 await run('insert into auth.users(id,email,email_confirmed_at) values ($1,$2,now())',[id,id+'@example.test']);
 await run('insert into auth.sessions values ($1,$2)',[sid,id]);
}
await run('insert into ecosort_private.admins values ($1)',[a]);
await run("insert into ecosort_private.campaign_quiz_releases(questions,plans) values ($1,$2)",
  [JSON.stringify({'qa-question':{answer:'test answer'}}),JSON.stringify({'quiz-l1':['qa-question']})]);
const role=async id=>{
 await db.exec('set role authenticated');
 await run("select set_config('request.jwt.claim.sub',$1,false), set_config('request.jwt.claim.session',$2,false)",[id,sid]);
};
const admin = async () => role(a);
const status = () => rpc('ecosort_operations_status');
const audit = (group=null,search=null,offset=0) => rpc('ecosort_security_audit',group,search,offset);
const save = (rev, enabled, reason='Scheduled service') =>
  rpc('ecosort_operations_save',rev,enabled,'Service pause.',null,reason);
const anon = async () => {
  await db.exec('set role anon');
  await run("select set_config('request.jwt.claim.sub','',false), set_config('request.jwt.claim.session','',false)");
};
const assertCode = (promise,code) => assert.rejects(promise, error => error.code===code);
const uploadWaste = (name) => run(
  "insert into storage.objects(bucket_id,name) values ('waste-catalog-images',$1)", [name]);

await anon();
assert.deepEqual(await status(),{maintenance:false,message:null,minimumVersion:null,releaseVersion:null});
await assertCode(audit(),'42501');
await assertCode(rpc('ecosort_eco_state',p),'42501');
await assertCode(rpc('ecosort_content_admin'),'42501');
await assertCode(rpc('ecosort_operations_admin'),'42501');
await assertCode(rpc('ecosort_waste_admin_history',null),'42501');
assert.equal((await rpc('ecosort_rankings','overall','all_time',1,20,'')).currentPlayer,null);
assert.equal((await rpc('ecosort_campaign_config','quiz-l1')).questions,null);

await role(p);
assert.deepEqual((await rpc('ecosort_campaign_config','quiz-l1')).questions,{'qa-question':{answer:'test answer'}});
await assertCode(rpc('ecosort_campaign_read',q,0),'42501');
await assertCode(rpc('ecosort_eco_state',q),'42501');
await assertCode(rpc('ecosort_personal_records',q),'42501');
await assertCode(rpc('ecosort_eco_admin_adjust',p,sid,100,'Forged adjustment'),'42501');
await assertCode(rpc('ecosort_admin_role',p,true,'Forged role'),'42501');
await assertCode(rpc('ecosort_content_save','announcement',null,null,'publish',{}),'42501');
await assertCode(rpc('ecosort_operations_save',0,true,'Pause',null,'Forged setting'),'42501');
await assertCode(rpc('ecosort_level_rollback','wc-sorting-basics',3,2,'Forged rollback'),'42501');
await assertCode(rpc('ecosort_waste_admin_restore',2,1,'Forged catalog restore'),'42501');
await assertCode(uploadWaste(p+'/'+sid+'.webp'),'42501');
await assertCode(run('select * from ecosort_private.operations_audit'),'42501');
await assertCode(run('update ecosort_private.operations_audit set action=\'fake\''),'42501');
assert.equal((await rpc('ecosort_eco_buy',p,'missing-sku',50)).status,'unavailable');
assert.equal((await rpc('ecosort_eco_buy',p,'bins-nature',1)).status,'priceChanged');
assert.equal(await rpc('ecosort_progress_claim',p,'achievement','A01',1,null),'unavailable');
await assertCode(rpc('ecosort_progress_claim',q,'achievement','A01',1,null),'42501');

await admin();
await assertCode(rpc('ecosort_admin_role',p,true,'Requires owner'),'42501');
await assertCode(rpc('ecosort_operations_save',0,true,'Pause','abc','Invalid version'),'22023');
await assertCode(save(0,true,''),'22023');
assert.equal(await rpc('ecosort_admin_session'),true);
assert.equal(await rpc('ecosort_admin_session'),true);
assert.equal((await audit('admin')).events.filter(e=>e.action==='admin.sign_in').length,1);
assert.equal((await save(0,true)).revision,1);
await assertCode(save(0,false),'40001');
await role(p);
assert.equal((await status()).message,'Service pause.');
await assertCode(rpc('ecosort_quiz_start','claim-source'),'55000');
await assertCode(rpc('ecosort_campaign_submit',p,{}),'55000');
await assertCode(rpc('ecosort_eco_buy',p,'bins-nature',500),'55000');
await assertCode(rpc('ecosort_progress_claim',p,'achievement','A01',1,null),'55000');
assert.ok(await rpc('ecosort_campaign_read',p,0));
assert.equal((await rpc('ecosort_eco_state',p)).balance,0);
await admin();
assert.equal((await audit('maintenance')).events[0].after_state.maintenance,true);
assert.equal((await save(1,false,'Reopen operations')).revision,2);
await role(p);
assert.equal((await rpc('ecosort_eco_buy',p,'bins-nature',500)).status,'insufficient');

await admin();
await rpc('ecosort_players_admin_action',p,'11111111-2222-4333-8444-555555555555','suspend',{reason:'Account QA suspension'});
await role(p);
await assertCode(rpc('ecosort_eco_state',p),'42501');
await assertCode(rpc('ecosort_campaign_read',p,0),'42501');
await admin();
assert.equal((await audit('player','qa suspension')).events[0].action,'player.suspend');

await db.exec('reset role');
await run('insert into ecosort_private.admin_owners values ($1)',[a]);
await run("insert into ecosort_private.level_settings(level_id,version) values ('wc-sorting-basics',3)");
await run("insert into ecosort_private.level_releases(level_id,version,campaign,rules,xp) values ('wc-sorting-basics',2,'{}','{}',80),('wc-sorting-basics',3,'{}','{}',90)");
const presentation = {title:'Catalog walk',difficulty:'Easy',available:false};
await run("update ecosort_private.level_releases set campaign=$1 where level_id='wc-sorting-basics' and version=2",
  [JSON.stringify({title:presentation.title,settings:{difficulty:presentation.difficulty},mobileAvailable:false})]);
await assertCode(run("insert into ecosort_private.level_releases(level_id,version,campaign,rules,xp) values ('wc-sorting-basics',999,$1,'{}',90)",
  [JSON.stringify({mobileAvailable:'false'})]),'22023');
await admin();
assert.equal(await rpc('ecosort_level_rollback','wc-sorting-basics',3,2,'Restore tested rules'),4);
assert.equal((await rpc('ecosort_campaign_config','wc-sorting-basics')).xp,80);
assert.equal((await audit('configuration','restore tested')).events[0].after_state.restoredFrom,2);
await anon();
assert.deepEqual(await rpc('ecosort_campaign_presentation'),{schema:1,levels:{'wc-sorting-basics':presentation}});
assert.deepEqual((await rpc('ecosort_campaign_config','wc-sorting-basics')).presentation,presentation);
await db.exec('reset role');
await run("update ecosort_private.level_releases set rules=$1 where level_id='wc-sorting-basics' and version=2",
  [JSON.stringify({configuredItems:['unpublished-fixture']})]);
await admin();
await assertCode(rpc('ecosort_level_rollback','wc-sorting-basics',4,2,'Restore incompatible pool'),'22023');
assert.equal((await rpc('ecosort_campaign_config','wc-sorting-basics')).version,4);
const seedCatalog = await rpc('ecosort_waste_catalog');
await assertCode(uploadWaste(p+'/'+sid+'.webp'),'42501');
await assertCode(uploadWaste(a+'/'+sid+'.svg'),'42501');
await uploadWaste(a+'/'+sid+'.webp');
const testWaste = {
  name:'Catalog QA peel',description:'Organic food waste',guidance:'Use the organic bin',
  category:'biodegradable',material:'organic',difficulty:1,catcher:true,maze:false,guide:true,
  image:'https://assets.example.test/peel.webp',levelIds:['wc-sorting-basics'],
};
const draft = await rpc('ecosort_waste_admin_save','catalog-qa',null,testWaste,'draft');
assert.equal((await rpc('ecosort_waste_catalog')).items['catalog-qa'],undefined);
assert.equal((await rpc('ecosort_archive_content')).specimenCatalog['catalog-qa'],undefined);
const created = (await rpc('ecosort_waste_admin_library')).items['catalog-qa'].createdAt;
assert.ok(created);
const published = await rpc('ecosort_waste_admin_save','catalog-qa',draft.revision,testWaste,'publish');
assert.equal((await rpc('ecosort_waste_catalog')).items['catalog-qa'].name,testWaste.name);
assert.equal((await rpc('ecosort_archive_content')).specimenCatalog['catalog-qa'].name,testWaste.name);
const archive = await rpc('ecosort_waste_admin_save','catalog-qa',published.revision,
  {...testWaste,name:'Preserved draft name'},'archive');
assert.equal((await rpc('ecosort_waste_catalog')).items['catalog-qa'],undefined);
assert.equal((await rpc('ecosort_archive_content')).specimenCatalog['catalog-qa'],undefined);
await assertCode(rpc('ecosort_waste_admin_restore',published.catalogVersion,seedCatalog.version,'Stale restore'),'40001');
const restoredCatalog = await rpc('ecosort_waste_admin_restore',archive.catalogVersion,published.catalogVersion,'Restore catalog QA');
const restoredWaste = (await rpc('ecosort_waste_admin_library')).items['catalog-qa'];
assert.equal(restoredWaste.name,'Preserved draft name');
assert.equal(restoredWaste.live,true);
assert.equal(restoredWaste.createdAt,created);
assert.ok(restoredWaste.updatedAt);
assert.equal((await rpc('ecosort_waste_catalog')).items['catalog-qa'].name,testWaste.name);
assert.equal((await rpc('ecosort_archive_content')).specimenCatalog['catalog-qa'].name,testWaste.name);
assert.deepEqual((await rpc('ecosort_waste_admin_history',restoredCatalog)).map(r=>r.version),
  [archive.catalogVersion,published.catalogVersion,seedCatalog.version]);
assert.equal((await audit('configuration','restore catalog qa')).events[0].after_state.restoredFrom,published.catalogVersion);
await db.exec('reset role');
assert.equal((await run("select snapshot->'items'->'catalog-qa'->>'name' name from ecosort_private.waste_catalog_releases where version=$1",[published.catalogVersion])).rows[0].name,testWaste.name);
await run("update ecosort_private.level_releases set rules='{\"configuredItems\":[\"catalog-qa\"]}' where level_id='wc-sorting-basics' and version=4");
await admin();
await assertCode(rpc('ecosort_waste_admin_restore',restoredCatalog,seedCatalog.version,'Incompatible active pool'),'22023');
assert.equal((await rpc('ecosort_waste_catalog')).version,restoredCatalog);
await rpc('ecosort_admin_role',q,true,'QA approval');
await role(q);
await assertCode(rpc('ecosort_admin_session'),'42501');
await db.exec('reset role');
await run('insert into auth.sessions values ($1,$2)',[sid,q]);
await role(q);
assert.equal((await rpc('ecosort_admin_accounts')).canManage,false);
await admin();
await rpc('ecosort_admin_role',q,false,'QA completed');
await role(q);
await assertCode(rpc('ecosort_admin_accounts'),'42501');
await admin();
assert.equal((await audit('admin','qa')).events.filter(e=>e.action==='admin.permission').length,2);
assert.ok((await audit(null,null,1)).events.length>0);
await db.exec('reset role');
await run('update auth.sessions set not_after=now()-interval \'1 second\' where user_id=$1',[a]);
await admin();
await assertCode(rpc('ecosort_operations_admin'),'42501');
await assertCode(rpc('ecosort_quiz_admin_bank'),'42501');
await db.exec('reset role');
const tables=(await run("select relname,relrowsecurity from pg_class c join pg_namespace n on n.oid=c.relnamespace where nspname='ecosort_private' and relkind='r'")).rows;
assert.ok(tables.every(t=>t.relrowsecurity),JSON.stringify(tables.filter(t=>!t.relrowsecurity)));
const bad=(await run("select proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where nspname='public' and proname like 'ecosort_%' and prosecdef and not coalesce(array_to_string(proconfig,' ') like '%search_path=%',false)")).rows;
assert.deepEqual(bad,[]);
const publicRpcs=(await run(`select proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
  where nspname='public' and proname like 'ecosort_%' and has_function_privilege('anon',p.oid,'EXECUTE')
  order by proname`)).rows.map(row=>row.proname);
assert.deepEqual(publicRpcs,[
  'ecosort_archive_content','ecosort_archive_guidance','ecosort_campaign_config',
  'ecosort_campaign_presentation',
  'ecosort_content_media_access','ecosort_content_read','ecosort_operations_status',
  'ecosort_rankings','ecosort_waste_catalog',
]);
console.log('Operational security smoke passed: isolation, unauthorized mutations, maintenance, audit integrity, rollback and role changes.');
} finally { await db.close(); }
