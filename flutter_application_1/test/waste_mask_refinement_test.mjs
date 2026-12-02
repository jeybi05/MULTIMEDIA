import assert from 'node:assert/strict';
import test from 'node:test';
import { refineWasteRegion } from '../web/waste-mask-refinement.mjs';

function specimen(confidence) {
  const width = 44;
  const height = 28;
  const scores = new Float32Array(width * height);
  const labels = new Int32Array(scores.length);
  const indices = [];
  function paint(left, top, w, h, score) {
    for (let y = top; y < top + h; y++) {
      for (let x = left; x < left + w; x++) {
        const index = y * width + x;
        if (!labels[index]) indices.push(index);
        labels[index] = 1;
        scores[index] = score;
      }
    }
  }
  paint(4, 5, 20, 14, .97);
  paint(24, 11, 8, 3, confidence);
  paint(32, 8, 6, 9, .91);
  return refineWasteRegion(scores, labels, { label: 1, indices }, width, height);
}

test('retains a confidently connected narrow feature', () => {
  assert.equal(specimen(.93), null);
});

test('removes a high-confidence island separated by a weak bridge', () => {
  const result = specimen(.62);
  assert.equal(result[12 * 44 + 15], 255);
  assert.equal(result[12 * 44 + 35], 0);
  assert.equal(result[12 * 44 + 29], 0);
});
