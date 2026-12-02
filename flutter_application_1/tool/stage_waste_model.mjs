import { createHash } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const runtime = 'https://cdn.jsdelivr.net/npm/onnxruntime-web@1.22.0/dist/';
const upstream = 'https://cdn.jsdelivr.net/gh/microsoft/onnxruntime@v1.22.0/';
const files = [
  ['ort.wasm.min.mjs', runtime + 'ort.wasm.min.mjs',
    '6ef726f355b791129f7ddf3f62e7877a16b9b777abe87004b8ab306e6b9cf265'],
  ['ort-wasm-simd-threaded.mjs', runtime + 'ort-wasm-simd-threaded.mjs',
    '30dd851d9c00622940500f71ddd2ff8820c5cb65270816080175b958705385a8'],
  ['ort-wasm-simd-threaded.wasm', runtime + 'ort-wasm-simd-threaded.wasm',
    '71aef04959c5c1b6de461b6538e2058e306610034a85aad2742d0c7fd4533fe4'],
  ['u2netp.onnx', 'https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2netp.onnx',
    '309c8469258dda742793dce0ebea8e6dd393174f89934733ecc8b14c76f4ddd8'],
  ['ORT-LICENSE', upstream + 'LICENSE',
    '2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c'],
  ['ORT-ThirdPartyNotices.txt', upstream + 'ThirdPartyNotices.txt',
    'e9e90971a8e75a9a8ac0c6412e29c1202d079998389915aa485f46c816c3b4cc'],
  ['U2NET-LICENSE', 'https://raw.githubusercontent.com/xuebinqin/U-2-Net/master/LICENSE',
    'c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4'],
];

const digest = bytes => createHash('sha256').update(bytes).digest('hex');

export async function stageWasteModel(directory) {
  await mkdir(directory, { recursive: true });
  for (const [name, url, expected] of files) {
    const target = resolve(directory, name);
    const existing = await readFile(target).catch(error => {
      if (error.code !== 'ENOENT') throw error;
    });
    if (existing && digest(existing) === expected) continue;
    const cache = process.env.ECOSORT_WASTE_MODEL_CACHE;
    let bytes;
    if (cache) {
      bytes = await readFile(resolve(cache, name));
    } else {
      const response = await fetch(url, { signal: AbortSignal.timeout(45000) });
      if (!response.ok) throw new Error(`Cannot download ${name} (HTTP ${response.status}).`);
      bytes = Buffer.from(await response.arrayBuffer());
    }
    if (digest(bytes) !== expected) throw new Error(`Checksum mismatch for ${name}.`);
    await writeFile(target, bytes);
  }
}

if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) {
  if (!process.argv[2]) throw new Error('Specify the waste-model output folder.');
  await stageWasteModel(resolve(process.argv[2]));
}
