// Split a probable foreground only when a stronger mask exposes a separate
// island behind a weak bridge. A single confident silhouette keeps its edges.
export function refineWasteRegion(scores, labels, region, width, height) {
  const count = width * height;
  const visited = new Uint8Array(count);
  const queue = new Int32Array(count);
  let head = 0;
  let tail = 0;
  function neighbors(at, visit) {
    const x = at % width;
    if (x > 0) visit(at - 1);
    if (x + 1 < width) visit(at + 1);
    if (at >= width) visit(at - width);
    if (at + width < count) visit(at + width);
  }

  function visitCore(at) {
    if (visited[at] || labels[at] !== region.label || scores[at] < .84) return;
    visited[at] = 1;
    queue[tail++] = at;
  }
  const cores = [];
  for (const at of region.indices) {
    const start = tail;
    visitCore(at);
    while (head < tail) neighbors(queue[head++], visitCore);
    const size = tail - start;
    if (size >= Math.max(12, region.indices.length * .017)) {
      cores.push(queue.slice(start, tail));
    }
  }
  cores.sort((a, b) => b.length - a.length);
  const main = cores[0];
  if (cores.length < 2 || main.length < region.indices.length * .43) return null;

  const distance = new Uint8Array(count);
  const opacity = new Uint8ClampedArray(count);
  head = 0;
  tail = main.length;
  queue.set(main);
  for (const at of main) distance[at] = 1;
  for (const core of cores.slice(1)) {
    for (const at of core) distance[at] = 255;
  }
  const radius = Math.max(3, Math.min(7, Math.round(Math.sqrt(main.length) * .10)));
  let remaining = 0;
  while (head < tail) {
    const at = queue[head++];
    const step = distance[at];
    if (labels[at] === region.label) remaining++;
    opacity[at] = step > radius ? 96 : 255;
    if (step > radius) continue;
    neighbors(at, next => {
      const label = labels[next];
      if (distance[next] || (label !== region.label && label !== 0) || scores[next] < .33) return;
      distance[next] = step + 1;
      queue[tail++] = next;
    });
  }
  // Low-confidence detours and thin, genuine details can look alike. Keep
  // the original candidate whenever the split would remove much of its area.
  return remaining >= region.indices.length * .62 ? opacity : null;
}
