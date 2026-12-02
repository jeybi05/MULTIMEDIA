import { copyFileSync, readdirSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { stageWasteModel } from './stage_waste_model.mjs';

const defaultBuild = new URL('../build/ecosort-shop-release/', import.meta.url);
const build = resolve(process.argv[2] ?? fileURLToPath(defaultBuild));

for (const name of ['index.html', 'main.dart.js', 'flutter_bootstrap.js']) {
  if (!statSync(join(build, name), { throwIfNoEntry: false })?.isFile()) {
    throw new Error(`Flutter release build is missing ${name}.`);
  }
}

const entries = readdirSync(build, { recursive: true, withFileTypes: true });
for (const entry of entries) {
  if (entry.isSymbolicLink() || entry.name === 'supabase.local.json' ||
      /^\.env($|\.)/.test(entry.name)) {
    throw new Error('Remove local configuration or symbolic links from the release output.');
  }
}

if (statSync(join(build, 'waste-segmentation-worker.mjs'), { throwIfNoEntry: false })?.isFile()) {
  await stageWasteModel(join(build, 'waste-model'));
}
copyFileSync(new URL('./vercel.static.json', import.meta.url), join(build, 'vercel.json'));
console.log(build);
