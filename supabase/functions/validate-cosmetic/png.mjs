const maxBytes = 3 * 1024 * 1024;
const signature = [137,80,78,71,13,10,26,10];
const crcTable = Uint32Array.from({length:256}, (_, index) => {
  let crc = index;
  for (let bit = 0; bit < 8; bit++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  return crc >>> 0;
});

export async function readBounded(stream, limit) {
  if (!stream) throw new Error('Asset content is unavailable.');
  const reader = stream.getReader();
  const chunks = [];
  let length = 0;
  try {
    for (;;) {
      const {done, value} = await reader.read();
      if (done) break;
      length += value.length;
      if (length > limit) throw new Error('Asset exceeds the safe processing limit.');
      chunks.push(value);
    }
  } catch (error) {
    await reader.cancel().catch(() => {});
    throw error;
  } finally {
    reader.releaseLock();
  }
  const result = new Uint8Array(length);
  let offset = 0;
  for (const chunk of chunks) {
    result.set(chunk, offset);
    offset += chunk.length;
  }
  return result;
}

function paeth(left, up, diagonal) {
  const guess = left + up - diagonal;
  const a = Math.abs(guess - left), b = Math.abs(guess - up), c = Math.abs(guess - diagonal);
  return a <= b && a <= c ? left : b <= c ? up : diagonal;
}

async function decodePng(bytes) {
  if (bytes.length > maxBytes || !signature.every((v, i) => bytes[i] === v)) {
    throw new Error('Reprocess this asset as a supported PNG in the workbench.');
  }
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const compressed = new Uint8Array(bytes.length);
  let width = 0, height = 0, channels = 0, length = 0, ended = false;
  let offset = 8;
  while (offset + 12 <= bytes.length) {
    const size = view.getUint32(offset);
    const type = String.fromCharCode(...bytes.subarray(offset + 4, offset + 8));
    const start = offset + 8, end = start + size;
    if (end + 4 > bytes.length || (offset === 8 && type !== 'IHDR')) {
      throw new Error('The PNG contains an invalid chunk.');
    }
    let crc = 0xffffffff;
    for (let i = offset + 4; i < end; i++) crc = (crc >>> 8) ^ crcTable[(crc ^ bytes[i]) & 255];
    if (((crc ^ 0xffffffff) >>> 0) !== view.getUint32(end)) {
      throw new Error('The stored PNG is corrupt.');
    }
    if (type === 'IHDR') {
      if (offset !== 8 || size !== 13) throw new Error('Invalid PNG header.');
      width = view.getUint32(start);
      height = view.getUint32(start + 4);
      channels = bytes[start + 9] === 6 ? 4 : bytes[start + 9] === 2 ? 3 : 0;
      if (!channels || bytes[start + 8] !== 8 || bytes[start + 10] ||
          bytes[start + 11] || bytes[start + 12] || width < 1 || height < 1 ||
          width > 1600 || height > 1600 || width * height > 1600000) {
        throw new Error('Unsupported PNG dimensions or pixel format.');
      }
    } else if (type === 'IDAT') {
      compressed.set(bytes.subarray(start, end), length);
      length += size;
    } else if (type === 'IEND') {
      ended = size === 0 && end + 4 === bytes.length;
      break;
    } else if (/^[A-Z]/.test(type) || ['acTL','fcTL','fdAT','tRNS'].includes(type)) {
      throw new Error('Use a still RGB or RGBA PNG.');
    }
    offset = end + 4;
  }
  if (!ended || !length) throw new Error('Incomplete PNG asset.');
  const stride = width * channels + 1;
  const inflated = await readBounded(
    new Blob([compressed.subarray(0, length)]).stream().pipeThrough(new DecompressionStream('deflate')),
    height * stride,
  );
  if (inflated.length !== height * stride) throw new Error('PNG scanline length is invalid.');

  let clear = 0, visible = 0, centerClear = 0, center = 0, faceCovered = 0, face = 0;
  for (let y = 0; y < height; y++) {
    const row = y * stride, filter = inflated[row];
    if (filter > 4) throw new Error('Invalid PNG scanline filter.');
    for (let x = 0; x < width; x++) {
      for (let c = 0; c < channels; c++) {
        const pixel = row + 1 + x * channels + c;
        const left = x ? inflated[pixel - channels] : 0;
        const up = y ? inflated[pixel - stride] : 0;
        const diagonal = x && y ? inflated[pixel - stride - channels] : 0;
        inflated[pixel] += filter === 1 ? left : filter === 2 ? up :
          filter === 3 ? (left + up) >> 1 : filter === 4 ? paeth(left, up, diagonal) : 0;
      }
      const alpha = channels === 4 ? inflated[row + 4 + x * 4] : 255;
      if (alpha < 24) clear++;
      if (alpha > 128) visible++;
      if (x >= width / 4 && x < width * .75 && y >= height / 4 && y < height * .75) {
        center++;
        if (alpha < 24) centerClear++;
      }
      if (x >= width * 28 / 64 && x < width * 49 / 64 && y >= height * 11 / 64 && y < height * 23 / 64) {
        face++;
        if (alpha >= 24) faceCovered++;
      }
    }
  }
  return {width,height,clear,visible,centerClear,center,faceCovered,face};
}

export async function validateArtwork(bytes, reference, mode) {
  if (!reference || reference.mime_type !== 'image/png' || !reference.path?.endsWith('.png')) {
    throw new Error('Reopen the draft and reprocess older artwork as PNG.');
  }
  if (bytes.length !== reference.byte_size) throw new Error('The stored asset size did not match the draft.');
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
  const hash = Array.from(digest, value => value.toString(16).padStart(2, '0')).join('');
  if (hash !== reference.sha256) throw new Error('The stored asset checksum did not match the draft.');
  const image = await decodePng(bytes);
  const {width:w,height:h} = image;
  if (w !== reference.processed?.width || h !== reference.processed?.height) {
    throw new Error('The decoded image size did not match the draft.');
  }
  const fits = ({
    binsSingle: w === 320 && h === 320,
    binsFull: w === 320 && h === 320,
    catcherScenery: w >= 320 && h >= 320,
    mazeScenery: w >= 320 && h >= 320,
    banner: w >= 320 && h >= 320,
    portrait: w === h && w >= 256 && w <= 512,
    frame: w === h && w >= 256 && w <= 768,
    mascotOverlay: w === 980 && h === 1220,
    mascotSprite: w >= 256 && h >= 320 && w / h >= .55 && w / h <= 1.15,
    thumbnail: w === h && w <= 384,
  })[mode];
  if (fits !== true) throw new Error('The image does not match the selected renderer.');
  const area = w * h;
  if (image.visible === 0) throw new Error('The artwork has no visible pixels.');
  if (['binsFull','binsSingle','frame','mascotOverlay','mascotSprite'].includes(mode) &&
      (image.visible < area * .02 || image.clear < area * (mode === 'mascotOverlay' ? .25 : .05))) {
    throw new Error('This renderer requires visible artwork and actual transparency.');
  }
  if (mode === 'frame' && image.centerClear < image.center * .92) {
    throw new Error('Keep the center of the avatar frame transparent.');
  }
  if (mode === 'mascotOverlay' && image.faceCovered > image.face * .05) {
    throw new Error('Keep Shelly’s eyes and mouth visible.');
  }
}

export async function validateStoredManifest(manifest, fetchAsset) {
  const slots = Object.keys(manifest.runtime);
  const binSlots = ['green','blue','amber','red'];
  const requiredSlots = {
    catcherScenery:['scenery'],mazeScenery:['scenery'],mascotSprite:['sprite'],
    mascotOverlay:['overlay'],portrait:['portrait'],frame:['frame'],banner:['banner'],titleText:[],
  };
  const expected = Object.hasOwn(requiredSlots, manifest.mode) ? requiredSlots[manifest.mode] : null;
  const correctSlots = manifest.mode === 'binsSingle'
    ? slots.length === 1 && binSlots.includes(slots[0])
    : manifest.mode === 'binsFull'
    ? slots.length === 4 && slots.every(slot => binSlots.includes(slot))
    : expected && slots.length === expected.length && slots.every(slot => expected.includes(slot));
  if (!correctSlots || (manifest.mode !== 'titleText' && !manifest.thumbnail)) {
    throw new Error('Save all required runtime assets and a separate Shop thumbnail.');
  }
  for (const reference of Object.values(manifest.runtime)) {
    if (reference.path === manifest.thumbnail?.path) throw new Error('The Shop thumbnail must be separate.');
    await validateArtwork(await fetchAsset(reference.path), reference, manifest.mode);
  }
  if (manifest.thumbnail) {
    await validateArtwork(await fetchAsset(manifest.thumbnail.path), manifest.thumbnail, 'thumbnail');
  }
}
