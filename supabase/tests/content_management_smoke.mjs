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
const role=async id=>{
 await db.exec('set role authenticated');
 await run("select set_config('request.jwt.claim.sub',$1,false), set_config('request.jwt.claim.session',$2,false)",[id,sid]);
};
const anon = async () => {
  await db.exec('set role anon');
  await run("select set_config('request.jwt.claim.sub','',false), set_config('request.jwt.claim.session','',false)");
};
const read = channel => rpc('ecosort_content_read',channel);
const save = (kind, entry, operation, payload = {}) =>
  rpc('ecosort_content_save',kind,entry?.id ?? null,entry?.revision ?? null,operation,payload);
const state = () => rpc('ecosort_content_admin');
const fixture = {title:'Reef cleanup',message:'Join the learning station.',platform:'both',audience:'everyone',priority:70};
const image = '11111111-1111-1111-1111-111111111111.png';
const replacement = '22222222-2222-2222-2222-222222222222.webp';
const wrongSize = '33333333-3333-3333-3333-333333333333.png';
const signedInImage = '44444444-4444-4444-4444-444444444444.jpg';
const register = (path,name,archive=false) => rpc('ecosort_content_media_save',path,name,archive);
const upload = (path, mime='image/png', size=68) => run(
  'insert into storage.objects values ($1,$2,$3,$4)',
  ['ecosort-content-images',path,{mimetype:mime,size},a]);
const visibleObjects = async () => (await run('select name from storage.objects order by name')).rows.map(row=>row.name);
await run("select set_config('storage.operation','object.get_authenticated',false)");

await anon();
assert.deepEqual((await read('website')).announcements,[]);
assert.equal((await read('website')).download,null);
await assert.rejects(state(),/permission denied/);
await role(p);
await assert.rejects(state(),/Administrator access/);
await assert.rejects(save('announcement',null,'publish',fixture),/Administrator access/);
await assert.rejects(upload(image),/row-level security/);
await role(a);
await assert.rejects(register(image,'Reef artwork'),/Upload a PNG/);
await upload(wrongSize,'image/png',3145729);
await assert.rejects(register(wrongSize,'Oversized'),/Upload a PNG/);
await upload(image);
await register(image,'Reef artwork');
assert.ok((await visibleObjects()).includes(image));
const entryId='55555555-5555-5555-5555-555555555555';
const draft=await save('announcement',{id:entryId},'draft',{...fixture,media:image});
assert.equal(draft.id,entryId);
await assert.rejects(save('announcement',{id:entryId},'draft',fixture),/already exists/);
await anon();
assert.deepEqual((await read('website')).announcements,[]);
assert.deepEqual(await visibleObjects(),[]);

await role(a);
await assert.rejects(save('announcement',null,'publish',{...fixture,title:'<script>'}),/plain-text/);
await assert.rejects(save('announcement',null,'publish',{...fixture,audience:'players'}),/schedule, target/);
await assert.rejects(save('announcement',null,'publish',{...fixture,expiresAt:'2000-01-01T00:00Z'}),/schedule, target/);
const published=await save('announcement',draft,'publish',{...fixture,media:image});
await assert.rejects(save('announcement',draft,'draft',fixture),/Refresh/);
await assert.rejects(register(image,null,true),/Unpublish or replace/);
const nextDraft=await save('announcement',published,'draft',{...fixture,title:'Pending edit',media:image});
await anon();
for (const channel of ['website','mobile']) {
  const data = await read(channel);
  assert.equal(data.announcements[0].title,'Reef cleanup');
  assert.equal(data.announcements[0].media,image);
  assert.ok(!('updated_by' in data.announcements[0]));
}
assert.deepEqual(await visibleObjects(),[image]);
await run("select set_config('storage.operation','object.sign',false)");
assert.deepEqual(await visibleObjects(),[]);
await run("select set_config('storage.operation','object.get_authenticated',false)");

await role(a);
await upload(replacement,'image/webp');
await register(replacement,'Replacement artwork');
const updated=await save('announcement',nextDraft,'publish',{...fixture,media:replacement});
await register(image,null,true);
assert.ok((await visibleObjects()).includes(image));
await run('delete from storage.objects where name=$1',[image]);
assert.ok((await visibleObjects()).includes(image));
await upload(signedInImage,'image/jpeg');
await register(signedInImage,'Signed-in artwork');
await save('announcement',null,'publish',{...fixture,title:'Player-only notice',platform:'mobile',audience:'players',media:signedInImage});
const upcoming=await save('announcement',null,'publish',{...fixture,title:'Tomorrow',startsAt:'2099-01-01T00:00Z'});
await anon();
assert.deepEqual((await read('website')).announcements.map(n=>n.title),['Reef cleanup']);
assert.deepEqual(await visibleObjects(),[replacement]);
await role(p);
assert.ok((await read('mobile')).announcements.some(n=>n.title==='Player-only notice'));
assert.ok(!(await read('website')).announcements.some(n=>n.title==='Player-only notice'));
assert.ok((await visibleObjects()).includes(signedInImage));
await role(a);
const snapshot=await state();
const website=snapshot.entries.find(e=>e.kind==='website');
const download=snapshot.entries.find(e=>e.kind==='download');
const websiteDraft=await save('website',website,'draft',{intro:'Test public introduction',education:'Recycle at the learning station.'});
await assert.rejects(save('website',websiteDraft,'publish',{linkLabel:'Unsafe',linkUrl:'javascript:alert(1)'}),/HTTPS URL/);
await assert.rejects(save('website',websiteDraft,'publish',{linkLabel:'Unsafe',linkUrl:'https://example.com@evil.example'}),/HTTPS URL/);
const webLive=await save('website',websiteDraft,'publish',{
  ...websiteDraft.draft,contactEmail:'info@example.test',linkLabel:'Resources',
  linkUrl:'https://example.test/resources',privateField:'private data'});
const release={version:'0.1.0',url:'https://example.test/ecosort.apk',sha256:'c'.repeat(64),notes:'New expedition.'};
await assert.rejects(save('download',download,'publish',release),/approved signed APK/);
const releaseDraft=await save('download',download,'draft',{...release,signedApproved:true});
await anon();
assert.equal((await read('website')).download,null);
await role(a);
const live=await save('download',releaseDraft,'publish',releaseDraft.draft);
await anon();
const publicData=await read('website');
assert.deepEqual(publicData.download,release);
assert.equal(publicData.website.intro,'Test public introduction');
assert.equal(publicData.website.privateField,undefined);
assert.equal((await read('mobile')).download,null);
await role(a);
const unpublished=await save('download',live,'unpublish');
assert.equal(unpublished.draft.version,'0.1.0');
await save('announcement',updated,'archive');
await db.exec('reset role');
// Set schedule boundaries on fixture rows so the test runs without wall-clock sleeps.
await run("update ecosort_private.content_entries set starts_at=now()-interval '1 hour', expires_at=now()+interval '1 hour' where id=$1",[upcoming.id]);
await anon();
assert.deepEqual((await read('website')).announcements.map(n=>n.title),['Tomorrow']);
await db.exec('reset role');
await run("update ecosort_private.content_entries set starts_at=now()-interval '2 hours', expires_at=now()-interval '1 hour' where id=$1",[upcoming.id]);
await anon();
assert.deepEqual((await read('website')).announcements,[]);
assert.equal((await read('website')).download,null);
assert.deepEqual(await visibleObjects(),[]);
await role(a);
assert.ok((await state()).activity.some(event=>event.action==='publish'&&event.actor===a));
assert.ok((await state()).activity.some(event=>event.action==='archive image'));
const newWebsite = {
  ...webLive.published, aboutTitle:'Our EcoSort mission', aboutBody:'Learn sustainable sorting.',
  gamesIntro:'Three island games', catcherSummary:'Practice sorting on the Catcher board.',
  faqQuestion1:'How do I start?', faqAnswer1:'Open the Android app.'
};
await assert.rejects(save('website',webLive,'publish',{...newWebsite,faqAnswer1:''}),/both a question and an answer/);
const newDraft = await save('website',webLive,'draft',newWebsite);
await anon();
assert.equal((await read('website')).website.aboutTitle,undefined);
await role(a);
await save('website',newDraft,'publish',newDraft.draft);
await anon();
assert.deepEqual((await read('website')).website,newWebsite);
assert.equal((await read('mobile')).website,null);
await role(a);
const artwork = '55555555-5555-5555-5555-555555555555.png';
await upload(artwork);
const categorize=(path,category,label=null)=>rpc('ecosort_content_media_categorize',path,category,label);
await assert.rejects(categorize(artwork,'unknown','Catalog art'),/supported media category/);
await categorize(artwork,'artwork','Catalog art');
assert.equal((await state()).media.find(asset=>asset.path===artwork).category,'artwork');
await categorize(artwork,'game_assets');
assert.equal((await state()).media.find(asset=>asset.path===artwork).category,'game_assets');
assert.ok((await state()).activity.some(event=>event.action==='categorize image'));
await role(p);
await assert.rejects(categorize(artwork,'icons'),/Administrator access/);
await anon();
assert.ok(!(await visibleObjects()).includes(artwork));
console.log('Website and media checks passed: private drafts, published sections, categories and authorization.');
console.log('Content smoke passed: authorization, Storage policies, media replacement and retention, drafts, publishing, schedule boundaries, signed-in audience, public content and download approval.');
} finally { await db.close(); }
