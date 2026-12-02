import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {deflateSync} from 'node:zlib';
import {test} from 'node:test';
import {validateArtwork, validateStoredManifest} from '../functions/validate-cosmetic/png.mjs';

function chunk(type, data = Buffer.alloc(0)) {
  const bytes = Buffer.concat([Buffer.from(type), data]);
  let crc = 0xffffffff;
  for (const byte of bytes) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  }
  const bounds = Buffer.alloc(8);
  bounds.writeUInt32BE(data.length);
  bounds.writeUInt32BE((crc ^ 0xffffffff) >>> 0, 4);
  return Buffer.concat([bounds.subarray(0,4), bytes, bounds.subarray(4)]);
}

export function fixturePng(w, h, alpha, inflated = null) {
  const head = Buffer.alloc(13);
  head.writeUInt32BE(w); head.writeUInt32BE(h,4); head[8]=8; head[9]=6;
  const pixels = inflated ?? Buffer.alloc(h * (w*4+1));
  if (!inflated) for (let y=0; y<h; y++) for (let x=0; x<w; x++) {
    const offset = y*(w*4+1)+1+x*4;
    pixels[offset]=22; pixels[offset+1]=156; pixels[offset+2]=108;
    pixels[offset+3]=alpha(x/w,y/h);
  }
  return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',head),
    chunk('IDAT',deflateSync(pixels)),chunk('IEND')]);
}

const opaque = () => 255;
const centered = (x,y) => x>.21 && x<.79 && y>.25 && y<.84 ? 255 : 0;
const rim = (x,y) => x<.15 || x>.85 || y<.15 || y>.85 ? 255 : 0;
const outfit = (x,y) => x>.21 && x<.79 && y>.44 && y<.84 ? 255 : 0;

const reference = (bytes,w,h,path='fixture.png') => ({
  path, byte_size:bytes.length, sha256:createHash('sha256').update(bytes).digest('hex'),
  mime_type:'image/png', processed:{width:w,height:h},
});

test('trusted visual assets accept the expected processed geometry for every image mode', async () => {
  for (const [mode,w,h,alpha] of [
    ['binsSingle',320,320,centered],['binsFull',320,320,centered],
    ['catcherScenery',400,650,opaque],['mazeScenery',590,370,opaque],
    ['mascotSprite',980,1220,centered],['mascotOverlay',980,1220,outfit],
    ['portrait',360,360,opaque],['frame',384,384,rim],['banner',650,400,opaque],
    ['thumbnail',384,384,opaque],
  ]) {
    const bytes = fixturePng(w,h,alpha);
    await validateArtwork(bytes,reference(bytes,w,h),mode);
  }
  let downloads = 0;
  await validateStoredManifest({runtime:{},mode:'titleText'},() => { downloads++; });
  assert.equal(downloads,0);
});

test('trusted validation rejects incorrect hash, bad CRC, decompression overrun and obscured frames', async () => {
  const valid = fixturePng(320,320,centered);
  const ref = reference(valid,320,320);
  await assert.rejects(validateArtwork(valid,{...ref,sha256:'0'.repeat(64)},'binsSingle'),/checksum/);
  await assert.rejects(validateArtwork(valid,{...ref,processed:{width:321,height:320}},'binsSingle'),/decoded image size/);
  const corrupt = Buffer.from(valid); corrupt[29] ^= 1;
  await assert.rejects(validateArtwork(corrupt,reference(corrupt,320,320),'binsSingle'),/corrupt/);
  const bad = fixturePng(320,320,opaque,Buffer.alloc(320*1281+1));
  await assert.rejects(validateArtwork(bad,reference(bad,320,320),'binsSingle'),/limit/);
  await assert.rejects(validateArtwork(valid,ref,'frame'),/center/);
  await assert.rejects(validateStoredManifest({mode:'binsSingle',runtime:{green:ref},thumbnail:ref},() => valid),/separate/);
  await assert.rejects(validateStoredManifest({mode:'binsSingle',runtime:{green:ref}},() => valid),/thumbnail/);
});

test('Edge handler reads only the authorized saved draft and records its exact manifest', async () => {
  const priorFetch = globalThis.fetch;
  let handler;
  const calls = [];
  const admin = 'cccccccc-cccc-cccc-cccc-cccccccccccc';
  const id = 'custom-aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
  const bytes = fixturePng(320,320,opaque);
  const portrait = reference(bytes,320,320,admin+'/11111111-1111-1111-1111-111111111111.png');
  const thumbnail = reference(bytes,320,320,admin+'/22222222-2222-2222-2222-222222222222.png');
  const manifest = {mode:'portrait',runtime:{portrait},thumbnail};
  globalThis.Deno = {
    env:{get:key => ({
      SUPABASE_URL:'https://fixture.test',
      SUPABASE_ANON_KEY:'fixture-anon',
      SUPABASE_SERVICE_ROLE_KEY:'fixture-service',
    })[key]},
    serve:callback => { handler = callback; },
  };
  globalThis.fetch = async (url, options) => {
    const route = url.replace('https://fixture.test','');
    calls.push({route,options});
    if (route.endsWith('validation_candidate')) {
      return options.headers.Authorization === 'Bearer admin'
        ? Response.json({manifest,reviewer:admin})
        : Response.json({code:'42501'},{status:403});
    }
    if (route.startsWith('/storage/v1/object/public/eco-shop-art/')) return new Response(bytes);
    if (route.endsWith('record_asset_validation')) return new Response(null,{status:204});
    return new Response(null,{status:404});
  };
  try {
    await import('../functions/validate-cosmetic/index.ts');
    const invoke = token => handler(new Request('https://fixture.test/validate-cosmetic',{
      method:'POST', headers:{Authorization:'Bearer '+token},
      body:JSON.stringify({cosmetic_id:id,expected_revision:4,manifest:{untrusted:true}}),
    }));
    assert.equal((await invoke('player')).status,403);
    assert.equal(calls.length,1);
    assert.equal((await invoke('admin')).status,200);
    assert.equal(calls.length,5);
    assert.equal(calls[4].options.headers.Authorization,'Bearer fixture-service');
    assert.deepEqual(JSON.parse(calls[4].options.body),{
      cosmetic_id:id,expected_revision:4,checked_manifest:manifest,reviewer:admin,
    });
  } finally {
    globalThis.fetch = priorFetch;
    delete globalThis.Deno;
  }
});
