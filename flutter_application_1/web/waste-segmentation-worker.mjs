import { refineWasteRegion } from './waste-mask-refinement.mjs';

const edge = 320;
const pixels = edge * edge;
const mean = [0.485, 0.456, 0.406];
const deviation = [0.229, 0.224, 0.225];

function modelInput(image) {
  const tensor = new Float32Array(pixels * 3);
  let maxValue = 1;
  for (let i = 0; i < pixels * 4; i += 4) {
    maxValue = Math.max(maxValue, image[i], image[i + 1], image[i + 2]);
  }
  for (let i = 0; i < pixels; i++) {
    for (let channel = 0; channel < 3; channel++) {
      tensor[channel * pixels + i] =
        (image[4 * i + channel] / maxValue - mean[channel]) / deviation[channel];
    }
  }
  return tensor;
}

function separateRegions(mask) {
  let low = Infinity, high = -Infinity;
  for (const value of mask) {
    low = Math.min(low, value);
    high = Math.max(high, value);
  }
  if (!Number.isFinite(high - low) || high - low < 0.15) return [];
  const scores = Float32Array.from(mask, value => (value - low) / (high - low));
  const labels = new Int32Array(pixels);
  const queue = new Int32Array(pixels);
  const regions = [];
  let label = 0;
  for (let i = 0; i < pixels; i++) {
    if (scores[i] < 0.53 || labels[i] !== 0) continue;
    label++;
    let size = 0, quality = 0;
    const visit = index => {
      if (labels[index] !== 0 || scores[index] < 0.53) return;
      labels[index] = label;
      queue[size++] = index;
    };
    visit(i);
    for (let head = 0; head < size; head++) {
      const at = queue[head], x = at % edge;
      quality += scores[at];
      if (x > 0) visit(at - 1);
      if (x < edge - 1) visit(at + 1);
      if (at >= edge) visit(at - edge);
      if (at < pixels - edge) visit(at + edge);
    }
    if (size >= pixels * 0.006 && size <= pixels * 0.80) {
      regions.push({ label, weight: quality, indices: queue.slice(0, size) });
    }
  }
  return regions.sort((a, b) => b.weight - a.weight).slice(0, 5).map(region => {
    const refinement = refineWasteRegion(scores, labels, region, edge, edge);
    const alpha = new Uint8ClampedArray(pixels);
    for (const i of region.indices) {
      if (refinement && refinement[i] === 0) continue;
      const x = i % edge, y = Math.floor(i / edge);
      for (let dy = -2; dy <= 2; dy++) {
        for (let dx = -2; dx <= 2; dx++) {
          if (x + dx < 0 || x + dx >= edge || y + dy < 0 || y + dy >= edge) continue;
          const at = i + dy * edge + dx;
          if (labels[at] !== 0 && labels[at] !== region.label) continue;
          if (refinement && refinement[at] === 0) continue;
          const opacity = Math.min(1, (scores[at] - 0.33) / 0.48);
          alpha[at] = Math.max(alpha[at], opacity * (refinement?.[at] ?? 255));
        }
      }
    }
    return alpha;
  });
}

async function cutouts(source) {
  const ort = await import('./waste-model/ort.wasm.min.mjs');
  ort.env.wasm.numThreads = 1;
  ort.env.wasm.wasmPaths = new URL('./waste-model/', import.meta.url).href;
  const session = await ort.InferenceSession.create(
    new URL('./waste-model/u2netp.onnx', import.meta.url).href,
    { executionProviders: ['wasm'] },
  );
  let bitmap;
  try {
    bitmap = await createImageBitmap(new Blob([source]));
    const scale = Math.min(1, 496 / Math.max(bitmap.width, bitmap.height));
    const width = Math.max(1, Math.round(bitmap.width * scale));
    const height = Math.max(1, Math.round(bitmap.height * scale));
    const input = new OffscreenCanvas(edge, edge);
    const inputContext = input.getContext('2d', { willReadFrequently: true });
    inputContext.fillStyle = '#ffffff';
    inputContext.fillRect(0, 0, edge, edge);
    inputContext.drawImage(bitmap, 0, 0, edge, edge);
    const tensor = new ort.Tensor(
      'float32', modelInput(inputContext.getImageData(0, 0, edge, edge).data),
      [1, 3, edge, edge],
    );
    const output = await session.run({ [session.inputNames[0]]: tensor });
    const primary = output[session.outputNames[0]];
    if (primary.data.length !== pixels) throw new Error('Invalid model output.');
    const regions = separateRegions(primary.data);
    const objects = [];
    for (const alpha of regions) {
      const mask = inputContext.createImageData(edge, edge);
      for (let i = 0; i < pixels; i++) mask.data[4 * i + 3] = alpha[i];
      inputContext.putImageData(mask, 0, 0);
      const canvas = new OffscreenCanvas(width + 8, height + 8);
      const context = canvas.getContext('2d');
      context.drawImage(bitmap, 4, 4, width, height);
      context.globalCompositeOperation = 'destination-in';
      context.drawImage(input, 4, 4, width, height);
      const png = await canvas.convertToBlob({ type: 'image/png' });
      objects.push(new Uint8Array(await png.arrayBuffer()));
    }
    return objects;
  } finally {
    bitmap?.close();
    await session.release();
  }
}

self.onmessage = async ({ data }) => {
  try {
    const objects = await cutouts(data);
    self.postMessage({ objects }, objects.map(object => object.buffer));
  } catch (error) {
    console.warn('EcoSort object detection failed:', error.message);
    self.postMessage({ error: 'Automatic detection is unavailable for this photo.' });
  }
};
