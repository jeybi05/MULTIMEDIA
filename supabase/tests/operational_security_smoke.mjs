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
await assertCode(rpc('ecosort_player_presence',true),'42501');

const categoryPublish = (id, fields, revision = null) =>
  rpc('ecosort_archive_publish_content','classification',id,JSON.stringify(fields),revision);
await role(p);
await assertCode(categoryPublish('recyclable',{description:'Unauthorized'}),'42501');
await admin();
await assertCode(categoryPublish('plastic',{description:'Invalid category'}),'22023');
const image = 'cccccccc-cccc-cccc-cccc-cccccccccccc/dd111111-dd11-dd11-dd11-dddddddddddd.webp';
await assertCode(categoryPublish('recyclable',{artwork:image,thumbnail:image}),'22023');
await db.exec('reset role');
await run("insert into storage.objects(bucket_id,name,metadata) values ('waste-catalog-images',$1,'{\"mimetype\":\"image/webp\",\"size\":1200}')",[image]);
await admin();
assert.equal(await categoryPublish('recyclable',{description:'QA guidance',preparation:'QA preparation',artwork:image,thumbnail:image}),1);
await assertCode(categoryPublish('recyclable',{description:'Stale edit'}),'40001');
await anon();
const publishedCategory = (await rpc('ecosort_archive_content')).classifications.recyclable;
assert.equal(publishedCategory.preparation,'QA preparation');
assert.equal(publishedCategory.artwork,image);
assert.equal(publishedCategory.revision,1);
await db.exec('reset role');
assert.equal((await run("select count(*)::int as n from ecosort_private.operations_audit where action='content.archive_published' and entity='recyclable' and actor=$1",[a])).rows[0].n,1);

const playerOnline = async () => (await rpc('ecosort_players_admin_roster'))
  .players.find(player => player.id === p).online;
const secondPresenceSession = 'dd222222-dd22-dd22-dd22-dddddddddddd';
await db.exec('reset role');
await run('insert into auth.sessions(id,user_id) values ($1,$2)',[secondPresenceSession,p]);
await role(p);
await assertCode(rpc('ecosort_players_admin_roster'),'42501');
await rpc('ecosort_player_presence',true);
await run("select set_config('request.jwt.claim.session',$1,false)",[secondPresenceSession]);
await rpc('ecosort_player_presence',true);
await rpc('ecosort_player_presence',false);
await admin();
assert.equal(await playerOnline(),true);
await db.exec('reset role');
await run("update auth.users set banned_until=now()+interval '1 hour' where id=$1",[p]);
await admin();
assert.equal(await playerOnline(),false);
await role(p);
await assertCode(rpc('ecosort_player_presence',true),'42501');
await db.exec('reset role');
await run('update auth.users set banned_until=null where id=$1',[p]);
await run("update ecosort_private.player_presence set online_until=now()-interval '1 second' where player_id=$1",[p]);
await admin();
assert.equal(await playerOnline(),false);
await assertCode(rpc('ecosort_player_presence',true),'42501');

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

const shopOffer = {
  name: 'Master Ecologist Portrait', description: 'Shop test item',
  price: 100, available: true, status: 'published', min_level: 1,
};
const shopPath = `${a}/eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee.png`;
const wrongMime = `${a}/ffffffff-ffff-ffff-ffff-ffffffffffff.png`;
const otherOwner = `${q}/eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee.png`;
const saveShopOffer = (offer) => rpc('ecosort_eco_admin_offer','avatar-ecologist',1,offer);
await assertCode(saveShopOffer(shopOffer),'42501');
await admin();
await assertCode(saveShopOffer(shopOffer),'22023');
await assertCode(saveShopOffer({...shopOffer,status:'draft',price:null}),'22023');
await assertCode(saveShopOffer({...shopOffer,art:shopPath}),'22023');
await db.exec('reset role');
for (const [path, type] of [[shopPath,'image/png'],[wrongMime,'image/jpeg'],[otherOwner,'image/png']]) {
  await run("insert into storage.objects(bucket_id,name,metadata) values ('eco-shop-art',$1,$2)",
    [path, {size: 256, mimetype: type}]);
}
await admin();
await assertCode(saveShopOffer({...shopOffer,art:wrongMime}),'22023');
await assertCode(saveShopOffer({...shopOffer,art:otherOwner}),'22023');
assert.equal(await saveShopOffer({...shopOffer,art:shopPath}),2);
await role(p);
const mobileOffer = (await rpc('ecosort_eco_state',p)).catalog
  .find((item) => item.id === 'avatar-ecologist');
assert.equal(mobileOffer.art,shopPath);
assert.equal(mobileOffer.price,100);

const customBase = {...shopOffer, art:shopPath, price:10};
const customKey = (index) => `40000000-0000-4000-8000-${String(index).padStart(12,'0')}`;
const saveCustom = (index, revision, offer) =>
  rpc('ecosort_eco_admin_custom_item',customKey(index),revision,offer);
await assertCode(saveCustom(1,0,{...customBase,category:'playerAvatar'}),'42501');
await admin();
await assertCode(saveCustom(1,0,{...customBase,category:'not-a-slot'}),'22023');
await assertCode(saveCustom(1,0,{...customBase,art:null,category:'playerAvatar'}),'22023');
await assertCode(saveCustom(1,0,{...customBase,category:'mazeTheme',equipment_art:{reviewed:true,accent:'red'}}),'22023');
await assertCode(saveCustom(1,0,{...customBase,category:'playerAvatar'}),'22023');
await assertCode(saveCustom(1,0,{...customBase,category:'catcherBinSkin',
  equipment_art:{reviewed:true,green:shopPath,blue:shopPath}}),'22023');
await assertCode(saveCustom(1,0,{...customBase,category:'mascotOutfit',
  equipment_art:{reviewed:true,mascot_mode:'unknown'}}),'22023');
const slots = ['playerAvatar','avatarBorder','profileBanner','playerTitle','catcherBinSkin',
  'catcherBackground','mazeTheme','mascotOutfit'];
const customOffer = (category) => ({
  ...customBase, name: `Custom ${category}`, category,
  equipment_art: {
    reviewed:true,
    ...(category === 'catcherBinSkin'
      ? Object.fromEntries(['green','blue','amber','red'].map(key => [key,shopPath]))
      : category === 'mazeTheme' ? {accent:'#507659'}
      : category === 'mascotOutfit' ? {mascot_mode:'sprite'} : {}),
  },
});
for (const [i, category] of slots.entries()) {
  assert.equal(await saveCustom(i+1,0,customOffer(category)),1);
}
assert.equal(await saveCustom(1,0,customOffer('playerAvatar')),1);
await assertCode(saveCustom(1,1,customOffer('profileBanner')),'40001');
assert.equal(await saveCustom(9,0,{...customOffer('playerAvatar'),status:'draft'}),1);
assert.equal(await saveCustom(10,0,{...customOffer('catcherBinSkin'),status:'draft',
  equipment_art:{blue:shopPath}}),1);
await assertCode(saveCustom(10,1,{...customOffer('catcherBinSkin'),
  equipment_art:{reviewed:true,blue:shopPath}}),'22023');
assert.equal(await saveCustom(11,0,{...customOffer('mascotOutfit'),status:'draft',
  equipment_art:{mascot_mode:'overlay'}}),1);
await assertCode(saveCustom(11,1,{...customOffer('mascotOutfit'),
  equipment_art:{reviewed:true,mascot_mode:'overlay'}}),'22023');
const saveSlotManifest = (index, category, mode, runtime) =>
  rpc('ecosort_eco_admin_save_asset_manifest','custom-'+customKey(index),1,{
    schema_version:1, cosmetic_id:'custom-'+customKey(index), category,
    asset_revision:1, mode, required_capability:`cosmetic.${mode}.v1`, runtime,
  });
await assertCode(saveSlotManifest(10,'catcherBinSkin','binsSingle',{
  blue:{path:shopPath}, green:{path:shopPath},
}),'22023');
assert.equal(await saveSlotManifest(10,'catcherBinSkin','binsSingle',{blue:{path:shopPath}}),2);
await assertCode(saveSlotManifest(11,'mascotOutfit','mascotOverlay',{overlay:{path:shopPath}}),'22023');
assert.equal(await saveSlotManifest(11,'mascotOutfit','mascotOverlay',{
  overlay:{path:shopPath,processed:{width:980,height:1220}},
}),2);
const draftId = 'custom-'+customKey(9);
const textId = 'custom-'+customKey(12);
const textManifest = {
  schema_version:1, cosmetic_id:textId, category:'playerTitle', asset_revision:1,
  mode:'titleText', required_capability:'cosmetic.titleText.v1', runtime:{},
};
const draftMetadata = {name:'Text-only workbench draft',description:'',min_level:1};
const saveText = (revision, manifest=textManifest, draft=draftMetadata) =>
  rpc('ecosort_eco_admin_save_asset_manifest',textId,revision,manifest,draft);
assert.equal(await saveText(0),1);
assert.equal(await saveText(0),1);
await assertCode(saveText(0,textManifest,{...draftMetadata,name:'Changed after an ambiguous save'}),'40001');
assert.equal(await saveText(1,textManifest,{...draftMetadata,price:50}),2);
assert.equal(await saveText(1,textManifest,{...draftMetadata,price:50}),2);
const textDraft = (await rpc('ecosort_eco_admin_catalog')).find(row=>row.id===textId);
assert.equal(textDraft.art,null);
assert.equal(textDraft.available,false);
assert.deepEqual(textDraft.asset_manifest.runtime,{});
await assertCode(saveText(2,textManifest,{...draftMetadata,status:'published'}),'22023');
await assertCode(saveCustom(12,2,customOffer('playerTitle')),'22023');
const titleCaps = ['cosmetic.titleText.v1'];
const attest = (rev, manifest = textManifest) =>
  rpc('ecosort_eco_record_asset_validation', textId, rev, manifest, a);
const promote = rev => rpc('ecosort_eco_admin_publish_manifest', textId, rev);
await assertCode(promote(2),'22023');
await assertCode(attest(2),'42501');
assert.equal((await rpc('ecosort_eco_admin_validation_candidate',textId,2)).reviewer,a);
await db.exec('set role service_role');
await attest(2);
await admin();
assert.equal(await saveText(2,textManifest,{...draftMetadata,price:51}),3);
await assertCode(promote(3),'22023');
await db.exec('set role service_role');
await assertCode(attest(2),'40001');
await assertCode(attest(3,{...textManifest,asset_revision:2}),'40001');
await attest(3);
await role(q);
await assertCode(promote(3),'42501');
await admin();
assert.equal(await promote(3),4);
assert.equal((await rpc('ecosort_eco_admin_catalog')).find(row=>row.id===textId).status,'published');
const portraitManifest = {
  schema_version:1, cosmetic_id:draftId, category:'playerAvatar', asset_revision:1,
  mode:'portrait', required_capability:'cosmetic.portrait.v1', config:{},
  runtime:{portrait:{path:shopPath,mime_type:'image/png',byte_size:256}},
};
const saveManifest = (revision, manifest) =>
  rpc('ecosort_eco_admin_save_asset_manifest',draftId,revision,manifest);
await assertCode(saveManifest(1,{...portraitManifest,schema_version:2}),'22023');
await assertCode(saveManifest(1,{...portraitManifest,runtime:{frame:{path:shopPath}}}),'22023');
await assertCode(saveManifest(1,{...portraitManifest,validation:'trusted'}),'22023');
assert.equal(await saveManifest(1,portraitManifest),2);
await assertCode(saveManifest(1,portraitManifest),'40001');
assert.equal(await saveManifest(2,{...portraitManifest,review_revision:1}),3);
await assertCode(saveManifest(3,{...portraitManifest,thumbnail:{path:shopPath},review_revision:1}),'22023');
await assertCode(saveManifest(3,{...portraitManifest,asset_revision:2,thumbnail:{path:shopPath},review_revision:2}),'22023');
assert.equal(await saveManifest(3,{...portraitManifest,asset_revision:2,thumbnail:{path:shopPath}}),4);
const adminDraft = (await rpc('ecosort_eco_admin_catalog')).find(row => row.id === draftId);
assert.equal(adminDraft.asset_manifest.thumbnail.path,shopPath);
assert.equal(adminDraft.asset_manifest.review_revision,undefined);
await assertCode(saveCustom(9,4,customOffer('playerAvatar')),'22023');
await db.exec('reset role');
await run("select ecosort_private.eco_post($1,'custom-shop-fixture','adjustment',100,'test','Test wallet credit','custom-shop-fixture')",[p]);
await role(p);
const avatarItem = 'custom-'+customKey(1);
assert.equal(await rpc('ecosort_eco_equip',p,'playerAvatar',avatarItem),'notOwned');
assert.equal((await rpc('ecosort_eco_buy',p,avatarItem,1)).status,'priceChanged');
assert.equal((await rpc('ecosort_eco_buy',p,'custom-'+customKey(9),10)).status,'unavailable');
await assertCode(saveManifest(4,portraitManifest),'42501');
await assertCode(saveText(2),'42501');
assert.equal((await rpc('ecosort_eco_buy',p,textId,50)).status,'unavailable');
assert.ok(!(await rpc('ecosort_eco_state',p)).catalog.some(row=>row.id===textId));
await assertCode(rpc('ecosort_eco_state_v2',q,titleCaps),'42501');
assert.ok((await rpc('ecosort_eco_state_v2',p,titleCaps)).catalog.some(row=>row.id===textId));
assert.equal((await rpc('ecosort_eco_buy_v2',p,textId,51,['cosmetic.portrait.v1'])).status,'unavailable');
for (const [i, category] of slots.entries()) {
  const itemId = 'custom-'+customKey(i+1);
  assert.equal((await rpc('ecosort_eco_buy',p,itemId,10)).status,'success');
  assert.equal((await rpc('ecosort_eco_buy',p,itemId,10)).status,'alreadyOwned');
  assert.equal(await rpc('ecosort_eco_equip',p,category,itemId),'success');
}
const customState = await rpc('ecosort_eco_state',p);
assert.equal(customState.balance,20);
for (const [i, category] of slots.entries()) {
  const itemId = 'custom-'+customKey(i+1);
  assert.equal(customState.equipped[category],itemId);
  assert.equal(customState.catalog.find(row => row.id === itemId).art,shopPath);
}
assert.equal(customState.catalog.find(row => row.id === 'custom-'+customKey(5)).equipment_art.blue,shopPath);
assert.equal(customState.catalog.find(row => row.id === 'custom-'+customKey(7)).equipment_art.accent,'#507659');
for (const index of [9,10,11]) {
  assert.ok(!customState.catalog.some(row => row.id === 'custom-'+customKey(index)));
}
await admin();
assert.equal(await saveCustom(1,1,{...customOffer('playerAvatar'),status:'retired'}),2);
await role(p);
assert.ok((await rpc('ecosort_eco_state',p)).catalog.some(row => row.id === avatarItem));
await role(q);
assert.ok(!(await rpc('ecosort_eco_state',q)).catalog.some(row => row.id === avatarItem));
console.log('Custom Shop item checks passed for eight types, wallet, equipment, and retirement.');

await db.exec('reset role');
await run("select ecosort_private.eco_post($1,'versioned-fixture','adjustment',60,'test','Versioned cosmetic test','versioned-fixture')",[p]);
await role(p);
assert.equal((await rpc('ecosort_eco_buy_v2',p,textId,50,titleCaps)).status,'priceChanged');
assert.equal((await rpc('ecosort_eco_buy_v2',p,textId,51,titleCaps)).status,'success');
assert.equal((await rpc('ecosort_eco_buy_v2',p,textId,51,titleCaps)).status,'alreadyOwned');
assert.equal(await rpc('ecosort_eco_equip',p,'playerAvatar',textId),'wrongSlot');
assert.equal(await rpc('ecosort_eco_equip',p,'playerTitle',textId),'success');
const afterTitlePurchase = await rpc('ecosort_eco_state_v2',p,titleCaps);
assert.equal(afterTitlePurchase.balance,29);
assert.equal(afterTitlePurchase.ledger.filter(entry=>entry.key==='purchase:'+textId).length,1);
assert.equal(afterTitlePurchase.equipped.playerTitle,textId);
assert.equal(afterTitlePurchase.owned[textId].source,'Eco Shop');
await admin();
assert.equal(await rpc('ecosort_eco_admin_manage_manifest',textId,4,
  {...draftMetadata,price:51,available:false,status:'retired'}),5);
await role(p);
assert.ok((await rpc('ecosort_eco_state',p)).catalog.some(row=>row.id===textId));
await role(q);
assert.ok(!(await rpc('ecosort_eco_state_v2',q,titleCaps)).catalog.some(row=>row.id===textId));
console.log('Versioned publish, capability checks, atomic purchase, equipment and retirement passed.');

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
const enabledModes = {catcher:true,maze:true,quiz:true};
assert.deepEqual(await rpc('ecosort_campaign_presentation'),{
  schema:1,modes:enabledModes,levels:{'wc-sorting-basics':presentation},
});
assert.deepEqual((await rpc('ecosort_campaign_config','wc-sorting-basics')).presentation,presentation);
const campaignModeLevels = {catcher:'wc-recycling-rush',maze:'maze-l1',quiz:'quiz-l1'};
for (const [mode, level] of Object.entries(campaignModeLevels)) {
  const original = await rpc('ecosort_campaign_config',level);
  await assertCode(rpc('ecosort_game_admin_save',mode,{general:{available:false}}),'42501');
  await admin();
  await rpc('ecosort_game_admin_save',mode,{general:{available:false}});
  await anon();
  const disabled = await rpc('ecosort_campaign_presentation');
  assert.deepEqual(disabled.modes,{...enabledModes,[mode]:false});
  assert.equal(disabled.levels[level].available,false);
  assert.deepEqual(await rpc('ecosort_campaign_config',level),{
    ...original,presentation:{...original.presentation,available:false},
  });
  await admin();
  await rpc('ecosort_game_admin_save',mode,{general:{available:true}});
  await anon();
  assert.deepEqual(await rpc('ecosort_campaign_presentation'),{
    schema:1,modes:enabledModes,levels:{'wc-sorting-basics':presentation},
  });
  assert.deepEqual(await rpc('ecosort_campaign_config',level),original);
}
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
const supportTitle = 'Maze controls stop responding';
const supportDetails = 'Touch controls stopped after resuming the campaign level.';
const feedbackKey = '10000000-0000-4000-8000-000000000002';
await role(q);
await assertCode(rpc('ecosort_support_submit',p,sid,'bug',supportTitle,supportDetails,'maze','1.0.0'),'42501');
await assertCode(rpc('ecosort_support_submit',q,sid,'bug','x',supportDetails,'maze',null),'22023');
const bugId = await rpc('ecosort_support_submit',q,sid,'bug',supportTitle,supportDetails,'maze','1.0.0');
assert.equal(await rpc('ecosort_support_submit',q,sid,'bug',supportTitle,supportDetails,'maze','1.0.0'),bugId);
await assertCode(rpc('ecosort_support_submit',q,sid,'bug',supportTitle,supportDetails,'quiz','1.0.0'),'23505');
await rpc('ecosort_support_submit',q,feedbackKey,'feedback','Practice idea','Show a hint when a specimen is difficult to classify.',null,null);
await assertCode(rpc('ecosort_support_admin_queue','bug',null,null,0),'42501');
await assertCode(rpc('ecosort_support_admin_detail',bugId),'42501');
await assertCode(rpc('ecosort_support_admin_review',bugId,1,'reviewing','Attempted player review'),'42501');
await assertCode(run('select * from ecosort_private.support_reports'),'42501');
for (const i of [3,4,5]) {
  await rpc('ecosort_support_submit',q,`10000000-0000-4000-8000-00000000000${i}`,
    'feedback',`Usability feedback ${i}`,'Feedback about the published learning guide.',null,null);
}
await assertCode(rpc('ecosort_support_submit',q,'10000000-0000-4000-8000-000000000006',
  'feedback','One more report','This report should exceed the hourly submission limit.',null,null),'54000');
assert.equal(await rpc('ecosort_support_submit',q,sid,'bug',supportTitle,supportDetails,'maze','1.0.0'),bugId);
await anon();
await assertCode(rpc('ecosort_support_admin_queue','bug',null,null,0),'42501');
await assertCode(rpc('ecosort_support_submit',q,sid,'bug',supportTitle,supportDetails,'maze',null),'42501');
await admin();
assert.equal((await rpc('ecosort_support_admin_queue','feedback',null,null,0)).rows.length,4);
const bugQueue = await rpc('ecosort_support_admin_queue','bug','new','stop responding',0);
assert.equal(bugQueue.rows.length,1);
assert.equal(bugQueue.rows[0].id,bugId);
assert.ok(!JSON.stringify(bugQueue).includes('@example.test'));
await assertCode(rpc('ecosort_support_admin_review',bugId,1,'resolved','Invalid transition'),'22023');
assert.equal(await rpc('ecosort_support_admin_review',bugId,1,'reviewing','Reproduced on a test device.'),2);
await assertCode(rpc('ecosort_support_admin_review',bugId,1,'closed','Outdated admin review'),'40001');
assert.equal(await rpc('ecosort_support_admin_review',bugId,2,'resolved','Confirmed the issue was resolved.'),3);
const reviewed = await rpc('ecosort_support_admin_detail',bugId);
assert.equal(reviewed.report.details,supportDetails);
assert.equal(reviewed.report.status,'resolved');
assert.deepEqual(reviewed.history.map(r=>[r.from_status,r.to_status,r.actor]),[
  ['reviewing','resolved',a],['new','reviewing',a],
]);
assert.equal((await rpc('ecosort_support_admin_queue','bug','new',null,0)).rows.length,0);
const replyKey = '70000000-0000-4000-8000-000000000001';
const reply2 = '70000000-0000-4000-8000-000000000002';
await role(q);
assert.ok((await rpc('ecosort_support_my_reports',0)).rows.some(r=>r.id===bugId));
assert.deepEqual((await rpc('ecosort_support_thread',bugId,null)).messages,[]);
const playerReply = await rpc('ecosort_support_reply',bugId,replyKey,'It also happens on the next level.');
assert.equal(await rpc('ecosort_support_reply',bugId,replyKey,'It also happens on the next level.'),playerReply);
await assertCode(rpc('ecosort_support_reply',bugId,replyKey,'Different reply'),'23505');
await admin();
assert.equal((await rpc('ecosort_support_admin_queue','bug',null,null,0)).rows[0].last_sender,'player');
await rpc('ecosort_support_reply',bugId,reply2,'Thanks, we are checking the next level.');
const adminAlerts = await rpc('ecosort_notifications','admin');
const incoming = adminAlerts.find(n=>n.report_id===bugId&&n.title==='Player replied');
assert.ok(incoming && !incoming.is_read);
await rpc('ecosort_notification_read','admin',incoming.id);
assert.equal((await rpc('ecosort_notifications','admin')).find(n=>n.id===incoming.id).is_read,true);
const directed = await rpc('ecosort_notify_players',q,replyKey,'Test message','A private message for the tester.');
assert.equal(await rpc('ecosort_notify_players',q,replyKey,'Test message','A private message for the tester.'),directed);
await rpc('ecosort_notify_players',null,reply2,'Test broadcast','A message for all players.');
await assertCode(rpc('ecosort_notify_players',p,replyKey,'Test message','A private message for the tester.'),'23505');
await role(q);
await rpc('ecosort_player_access_event','sign_in','Android');
await rpc('ecosort_player_access_event','sign_in','Android');
await rpc('ecosort_player_access_event','sign_out','Android');
await rpc('ecosort_player_onboarding_skipped');
await rpc('ecosort_player_onboarding_skipped');
assert.equal((await rpc('ecosort_player_identity',q)).guideFinished,false);
await rpc('ecosort_player_identity_save',q,0,'QA Player','mika');
assert.equal((await rpc('ecosort_player_identity',q)).guideFinished,true);
await assertCode(rpc('ecosort_player_identity',p),'42501');
await rpc('ecosort_player_onboarding_completed');
await rpc('ecosort_player_onboarding_completed');
await assertCode(rpc('ecosort_player_access_event','purchase','Android'),'22023');
await assertCode(rpc('ecosort_notifications','admin'),'42501');
await assertCode(rpc('ecosort_notify_players',null,replyKey,'Test message','Not allowed for players.'),'42501');
const personal = await rpc('ecosort_notifications','player');
assert.equal(personal.filter(n=>n.id===`notice:${directed}`).length,1);
assert.ok(personal.some(n=>n.report_id===bugId&&n.title==='EcoSort Support replied'));
await rpc('ecosort_notification_read','player',`notice:${directed}`);
assert.equal((await rpc('ecosort_notifications','player')).find(n=>n.id===`notice:${directed}`).is_read,true);
await assertCode(rpc('ecosort_notifications_clear','admin'),'42501');
assert.deepEqual(await rpc('ecosort_notifications_clear','player'),[]);
assert.deepEqual(await rpc('ecosort_notifications','player'),[]);
const conversation = await rpc('ecosort_support_thread',bugId,null);
assert.deepEqual(conversation.messages.map(r=>r.sender),['player','support']);
assert.equal(conversation.report.details,supportDetails);
assert.ok(!JSON.stringify(conversation).includes('Reproduced on a test device.'));
assert.ok(!JSON.stringify(conversation).includes('request_key'));
await role(p);
await assertCode(rpc('ecosort_notification_read','player',`notice:${directed}`),'42501');
await assertCode(rpc('ecosort_support_thread',bugId,null),'42501');
await assertCode(rpc('ecosort_support_reply',bugId,reply2,'Cross-account reply'),'42501');
await anon();
await assertCode(rpc('ecosort_notifications_clear','player'),'42501');
await assertCode(rpc('ecosort_support_my_reports',0),'42501');
await assertCode(rpc('ecosort_support_thread',bugId,null),'42501');
await assertCode(rpc('ecosort_player_onboarding_skipped'),'42501');
await assertCode(rpc('ecosort_player_onboarding_completed'),'42501');
await admin();
const accessEvents = (await audit('access',q)).events;
assert.deepEqual(accessEvents.map(e=>e.action),['access.sign_out','access.sign_in']);
const playerEvents = (await audit('player',q)).events;
assert.equal(playerEvents.filter(e=>e.action==='player.onboarding_skipped').length,1);
assert.equal(playerEvents.filter(e=>e.action==='player.onboarding_completed').length,1);
assert.ok(playerEvents.some(e=>e.action==='player.account_created'));
assert.equal((await audit('content','notification_sent')).events.length,2);
assert.ok((await rpc('ecosort_notifications','admin')).length>0);
assert.deepEqual(await rpc('ecosort_notifications_clear','admin'),[]);
assert.ok((await audit('support',bugId)).events.length>0);
await rpc('ecosort_notify_players',q,'ab09178a-be7f-4a01-b314-e5413358afdf','After clear','New unread message.');
await role(q);
assert.deepEqual((await rpc('ecosort_notifications','player')).map(n=>[n.title,n.is_read]),[['After clear',false]]);
await db.exec('reset role');
assert.ok((await run("select title from ecosort_private.inbox_rows('player',$1)",[p])).rows.some(n=>n.title==='Test broadcast'));
assert.deepEqual((await run("select account_id from ecosort_private.notification_clears where inbox='player'")).rows,[{account_id:q}]);
await admin();
assert.ok(!(await audit('support',bugId)).events.some(e=>JSON.stringify(e).includes('It also happens')));
await rpc('ecosort_support_admin_review',bugId,3,'closed','The player has been updated.');
await role(q);
assert.equal((await rpc('ecosort_support_thread',bugId,null)).report.status,'closed');
await assertCode(rpc('ecosort_support_reply',bugId,reply2,'Trying to reply after closure'),'55000');
assert.equal(await rpc('ecosort_support_reply',bugId,replyKey,'It also happens on the next level.'),playerReply);
await admin();
console.log('Support conversation checks passed: two-way replies, ownership, private notes, retry and closure.');
console.log('Support smoke passed: Auth, separate queues, duplicate prevention, rate limit, review transitions, and history.');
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
