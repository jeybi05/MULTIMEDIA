(() => {
  const assets = new URL('assets/assets/expedition/public/', document.baseURI);
  const videoRevision = 'smooth-thumbs-up';
  const thumbsUpTime = 8.29;
  const keyframes = [
    .150, .195, .244, .280, .275, .263, .278, .348, .410,
    .391, .390, .534, .684, .750, .726, .719, .705,
  ];

  // Track Shelly's path in the supplied shot while retaining some lateral
  // movement. Interpolate the measured positions without stepping the camera.
  function cameraOffset(time) {
    const sample = Math.max(0, Math.min(time * 2, keyframes.length - 1));
    const index = Math.floor(sample);
    const t = sample - index;
    const at = i => keyframes[Math.max(0, Math.min(i, keyframes.length - 1))];
    const [a, b, c, d] = [at(index - 1), at(index), at(index + 1), at(index + 2)];
    const x = b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d +
      t * (3 * b - a - 3 * c + d)));
    // Ease out the remaining lateral drift as the wordmark comes together.
    const ending = Math.max(0, Math.min(1, (time - thumbsUpTime) / .52));
    const centered = ending * ending * (3 - 2 * ending);
    return (keyframes[0] - x) * (88 + 12 * centered);
  }

  function waitForLoader(signal) {
    const loader = document.getElementById('ecosort-web-loader');
    if (!loader || signal.aborted) return Promise.resolve();
    return new Promise(resolve => {
      const finish = () => {
        observer.disconnect();
        signal.removeEventListener('abort', finish);
        resolve();
      };
      const observer = new MutationObserver(() => {
        if (!loader.isConnected) finish();
      });
      observer.observe(loader.parentNode, { childList: true });
      signal.addEventListener('abort', finish, { once: true });
    });
  }

  function loadFrame(video, file, signal) {
    if (signal.aborted) return Promise.resolve(false);
    return new Promise(resolve => {
      const finish = available => {
        clearTimeout(timeout);
        video.removeEventListener('loadeddata', loaded);
        video.removeEventListener('error', failed);
        signal.removeEventListener('abort', failed);
        resolve(available);
      };
      const loaded = () => finish(true);
      const failed = () => finish(false);
      const timeout = setTimeout(failed, 12000);
      video.addEventListener('loadeddata', loaded, { once: true });
      video.addEventListener('error', failed, { once: true });
      signal.addEventListener('abort', failed, { once: true });
      const source = new URL(file, assets);
      source.searchParams.set('v', videoRevision);
      video.src = source;
      video.load();
    });
  }

  function hasDecodedAlpha(video) {
    const sample = document.createElement('canvas');
    sample.width = sample.height = 1;
    const ctx = sample.getContext('2d', { willReadFrequently: true });
    if (!ctx) return false;
    // The top-left corner is keyed out in the first source frame.
    try {
      ctx.drawImage(video, 0, 0, 8, 8, 0, 0, 1, 1);
      return ctx.getImageData(0, 0, 1, 1).data[3] < 16;
    } catch (_) {
      return false;
    }
  }

  // The H.264 fallback carries RGB in the upper half and the same keyed
  // matte in the lower half. Only the composited canvas is ever shown.
  function matteCanvas(video) {
    const canvas = document.createElement('canvas');
    canvas.width = video.videoWidth;
    canvas.height = video.videoHeight / 2;
    const gl = canvas.getContext('webgl', { alpha: true, preserveDrawingBuffer: true });
    if (!gl) return null;

    const compile = (kind, source) => {
      const shader = gl.createShader(kind);
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      return shader;
    };
    const vertex = compile(gl.VERTEX_SHADER, `
      attribute vec2 position;
      varying vec2 uv;
      void main() {
        gl_Position = vec4(position, 0., 1.);
        uv = vec2(position.x + 1., 1. - position.y) * .5;
      }
    `);
    const fragment = compile(gl.FRAGMENT_SHADER, `
      precision mediump float;
      varying vec2 uv;
      uniform sampler2D frame;
      void main() {
        vec2 rgb = vec2(uv.x, uv.y * .5);
        float a = texture2D(frame, rgb + vec2(0., .5)).r;
        a = smoothstep(.008, .992, a);
        gl_FragColor = vec4(texture2D(frame, rgb).rgb * a, a);
      }
    `);
    const program = gl.createProgram();
    gl.attachShader(program, vertex);
    gl.attachShader(program, fragment);
    gl.linkProgram(program);
    gl.deleteShader(vertex);
    gl.deleteShader(fragment);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
      gl.deleteProgram(program);
      return null;
    }
    gl.useProgram(program);
    const quad = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, quad);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
    const position = gl.getAttribLocation(program, 'position');
    gl.enableVertexAttribArray(position);
    gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);
    const texture = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, texture);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
    gl.viewport(0, 0, canvas.width, canvas.height);

    return {
      canvas,
      draw() {
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, video);
        gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
      },
      dispose() {
        gl.deleteTexture(texture);
        gl.deleteBuffer(quad);
        gl.deleteProgram(program);
      },
    };
  }

  window.createEcoSortHeroVideo = (host, onFailure, onThumbsUp) => {
    const lifecycle = new AbortController();
    const { signal } = lifecycle;
    const video = document.createElement('video');
    video.preload = 'auto';
    video.muted = video.defaultMuted = true;
    video.playsInline = true;
    video.disablePictureInPicture = true;
    video.tabIndex = -1;
    host.setAttribute('aria-hidden', 'true');
    Object.assign(host.style, { pointerEvents: 'none', visibility: 'hidden' });
    host.dataset.ecosortHeroVideo = '';
    Object.assign(video.style, { width: '1px', height: '1px', opacity: '0', position: 'absolute' });
    host.append(video);

    let surface;
    let matte;
    let frame;
    let thumbsUp = false;
    const nativeFrames = typeof video.requestVideoFrameCallback === 'function';
    const fail = () => {
      if (signal.aborted) return;
      host.style.visibility = 'hidden';
      video.pause();
      onFailure();
    };
    const render = time => {
      matte?.draw();
      surface.style.transform = `translate3d(${cameraOffset(time)}%, 0, 0)`;
      // Keep the wordmark synced to the raised thumb in the revised cut.
      if (!thumbsUp && (time >= thumbsUpTime || video.ended)) {
        thumbsUp = true;
        onThumbsUp();
      }
    };
    const tick = (_, info) => {
      if (signal.aborted || video.paused || video.ended) return;
      try {
        render(info?.mediaTime ?? video.currentTime);
        scheduleFrame();
      } catch (_) {
        fail();
      }
    };
    const scheduleFrame = () => {
      frame = nativeFrames ? video.requestVideoFrameCallback(tick) : requestAnimationFrame(tick);
    };

    const prepare = async () => {
      if (video.canPlayType('video/webm; codecs="vp9"') &&
          await loadFrame(video, 'shelly-collection.webm', signal) &&
          hasDecodedAlpha(video)) {
        surface = video;
        host.dataset.ecosortHeroVideo = 'webm';
      } else {
        if (!await loadFrame(video, 'shelly-collection-matte.mp4', signal)) return false;
        matte = matteCanvas(video);
        if (!matte) return false;
        surface = matte.canvas;
        surface.addEventListener('webglcontextlost', fail, { signal });
        host.append(surface);
        host.dataset.ecosortHeroVideo = 'matte';
      }
      Object.assign(surface.style, {
        display: 'block', objectFit: 'contain', width: '100%', height: '100%',
        opacity: '1', position: 'absolute', inset: '0',
      });
      render(0);
      video.addEventListener('error', fail, { signal });
      video.addEventListener('ended', () => render(video.duration), { signal });
      return true;
    };

    return {
      ready: Promise.all([prepare(), waitForLoader(signal)])
        .then(([ready]) => ready && !signal.aborted)
        .catch(() => false),
      reveal() {
        if (surface && !signal.aborted) host.style.visibility = 'visible';
      },
      async play() {
        if (!surface || signal.aborted) return false;
        try {
          await video.play();
          if (signal.aborted) return false;
          scheduleFrame();
          return true;
        } catch (_) {
          return false;
        }
      },
      dispose() {
        lifecycle.abort();
        if (frame != null) {
          if (nativeFrames) video.cancelVideoFrameCallback(frame);
          else cancelAnimationFrame(frame);
        }
        video.pause();
        video.removeAttribute('src');
        video.load();
        matte?.dispose();
        host.replaceChildren();
      },
    };
  };
})();
