import { readBounded, validateStoredManifest } from './png.mjs';

const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Content-Type': 'application/json',
};
const response = (value: unknown, status = 200) => new Response(JSON.stringify(value), { headers, status });
const maxAssetBytes = 3 * 1024 * 1024;

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response(null, { headers, status: 204 });
  if (req.method !== 'POST') return response({message:'Method is not supported.'}, 405);
  const authorization = req.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) return response({message:'Sign in as an administrator.'}, 401);
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_ANON_KEY');
  const service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key || !service) return response({message:'The artwork validator is not configured.'}, 503);
  const signal = AbortSignal.timeout(28_000);
  const rpc = (name: string, body: unknown, authorized: string, apiKey: string) =>
    fetch(`${url}/rest/v1/rpc/${name}`, {
      method: 'POST', signal,
      headers: {'Content-Type':'application/json', Authorization:authorized, apikey:apiKey},
      body: JSON.stringify(body),
    });
  let args;
  try {
    const data = JSON.parse(new TextDecoder().decode(await readBounded(req.body, 4096)));
    if (typeof data.cosmetic_id !== 'string' ||
        !/^custom-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/.test(data.cosmetic_id) ||
        !Number.isInteger(data.expected_revision) || data.expected_revision < 1 || data.expected_revision > 2147483647) throw new Error();
    args = {cosmetic_id:data.cosmetic_id, expected_revision:data.expected_revision};
  } catch {
    return response({message:'Open a saved cosmetic draft before validating.'},400);
  }
  try {
    const candidate = await rpc('ecosort_eco_admin_validation_candidate', args, authorization, key);
    if (!candidate.ok) {
      const issue = await candidate.json().catch(() => null);
      if (issue?.code === '40001') return response({message:'The saved draft changed. Reopen it and retry.'},409);
      if (issue?.code === '22023') return response({message:'Use a single-line player title of up to 36 characters.'},422);
      return response({message:'Administrator access is required.'},403);
    }
    const {manifest, reviewer} = await candidate.json();
    try {
      await validateStoredManifest(manifest, async (path: string) => {
        if (!/^[0-9a-f-]{36}\/[0-9a-f-]{36}\.(png|jpg|webp)$/.test(path)) throw new Error('Invalid Shop asset reference.');
        const asset = await fetch(`${url}/storage/v1/object/public/eco-shop-art/${path}`, {signal,redirect:'error'});
        if (!asset.ok) throw new Error('A saved asset is unavailable. Replace it and save again.');
        return readBounded(asset.body, maxAssetBytes);
      });
    } catch (error) {
      return response({message: error instanceof Error ? error.message : 'Artwork validation failed.'}, 422);
    }
    const recorded = await rpc('ecosort_eco_record_asset_validation', {
      ...args, checked_manifest:manifest, reviewer,
    }, `Bearer ${service}`, service);
    if (!recorded.ok) return response({message:'The draft could not be confirmed. Reopen it and retry.'},409);
    return response({validated:true});
  } catch {
    return response({message:'Trusted artwork validation is temporarily unavailable.'},503);
  }
});
