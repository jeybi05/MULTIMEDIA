// Keep decoding and inference off the Flutter rendering thread.
globalThis.ecosortFindWasteObjects = function (source) {
  return new Promise((resolve, reject) => {
    const worker = new Worker(
      new URL('./waste-segmentation-worker.mjs', import.meta.url),
      { type: 'module' },
    );
    const finish = (callback, value) => {
      clearTimeout(deadline);
      worker.terminate();
      callback(value);
    };
    const deadline = setTimeout(
      () => finish(reject, new Error('Object detection timed out.')),
      45000,
    );
    worker.onmessage = ({ data }) => {
      if (data.error) finish(reject, new Error(data.error));
      else finish(resolve, data.objects);
    };
    worker.onerror = () => finish(reject, new Error('Object detection is unavailable.'));
    worker.postMessage(source);
  });
};
