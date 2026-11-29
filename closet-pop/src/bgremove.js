/* ───────────────────────────────────────────────────────────
   Background removal
   1. "Smart cut": U²-Net (u2netp, 4.5 MB) running on-device via
      onnxruntime-web (wasm).
   2. "Clean backdrop": colour flood-fill from the photo's edges,
      sharp on product shots and plain walls / floors / beds.
   Auto mode picks the clean-backdrop cut when the edges are uniform.
   ─────────────────────────────────────────────────────────── */
const BG = (() => {
  const ORT_VER = '1.17.3';
  const ORT_URL = `https://cdn.jsdelivr.net/npm/onnxruntime-web@${ORT_VER}/dist/ort.min.js`;
  const WASM_CDN = `https://cdn.jsdelivr.net/npm/onnxruntime-web@${ORT_VER}/dist/`;
  // the same model file under two names: hosts that won't serve .onnx get the .wasm-named copy
  const MODEL_URLS = ['models/u2netp.onnx', 'models/u2netp-onnx.wasm'];
  const S = 320;

  let sessionP = null;
  let mlBroken = false;
  let backend = null;

  const canvas = (w, h) => {
    const c = document.createElement('canvas');
    c.width = Math.max(1, Math.round(w));
    c.height = Math.max(1, Math.round(h));
    return c;
  };
  const ctx2d = (c) => c.getContext('2d', { willReadFrequently: true });

  function loadScript(src) {
    return new Promise((res, rej) => {
      const s = document.createElement('script');
      s.src = src; s.async = true; s.crossOrigin = 'anonymous';
      s.onload = res; s.onerror = () => rej(new Error('script failed: ' + src));
      document.head.appendChild(s);
    });
  }

  async function exists(url) {
    try {
      const r = await fetch(url, { cache: 'force-cache' });
      if (r.body && r.body.cancel) r.body.cancel().catch(() => {});
      return r.ok;
    } catch { return false; }
  }

  function getSession() {
    if (mlBroken) return Promise.reject(new Error('ml unavailable'));
    if (sessionP) return sessionP;
    sessionP = (async () => {
      if (!window.ort) await loadScript(ORT_URL);
      const ort = window.ort;
      ort.env.wasm.numThreads = 1;
      ort.env.wasm.proxy = false;
      ort.env.wasm.wasmPaths = (await exists('ort/ort-wasm-simd.wasm')) ? 'ort/' : WASM_CDN;
      let buf = null;
      for (const u of MODEL_URLS) {
        try { const r = await fetch(u); if (r.ok) { buf = new Uint8Array(await r.arrayBuffer()); if (buf.length > 1e6) break; buf = null; } } catch { /* try next */ }
      }
      if (!buf) throw new Error('model missing');
      // webgl can't run U²-Net (MaxPool ceil_mode), so wasm only; the
      // clean-backdrop cut covers browsers where wasm is unavailable.
      const s = await ort.InferenceSession.create(buf, { executionProviders: ['wasm'], graphOptimizationLevel: 'all' });
      backend = 'wasm';
      return s;
    })();
    sessionP.catch((e) => { console.warn('[bg] smart cut unavailable', e); mlBroken = true; sessionP = null; });
    return sessionP;
  }

  /* preload quietly (call when the scan sheet opens) */
  function warmup() { getSession().catch(() => {}); }

  /* soft probability map → alpha. lo: lower = keep more */
  function fromProb(prob, lo = 0.18) {
    const a = new Uint8Array(prob.length); const span = 0.6;
    for (let i = 0; i < a.length; i++) {
      let t = (prob[i] / 255 - lo) / span;
      t = t < 0 ? 0 : t > 1 ? 1 : t;
      a[i] = Math.round(t * t * (3 - 2 * t) * 255);
    }
    return a;
  }

  /* ── U²-Net saliency → probability map (Uint8Array, w*h) ── */
  async function mlProb(src) {
    const session = await getSession();
    const ort = window.ort;
    const c = canvas(S, S); const g = ctx2d(c);
    g.drawImage(src, 0, 0, S, S);
    const d = g.getImageData(0, 0, S, S).data;
    let max = 1;
    for (let i = 0; i < d.length; i += 4) { if (d[i] > max) max = d[i]; if (d[i + 1] > max) max = d[i + 1]; if (d[i + 2] > max) max = d[i + 2]; }
    const mean = [0.485, 0.456, 0.406], std = [0.229, 0.224, 0.225];
    const N = S * S; const f = new Float32Array(3 * N);
    for (let p = 0; p < N; p++) {
      f[p] = (d[p * 4] / max - mean[0]) / std[0];
      f[N + p] = (d[p * 4 + 1] / max - mean[1]) / std[1];
      f[2 * N + p] = (d[p * 4 + 2] / max - mean[2]) / std[2];
    }
    const feeds = {}; feeds[session.inputNames[0]] = new ort.Tensor('float32', f, [1, 3, S, S]);
    const out = await session.run(feeds);
    const o = out[session.outputNames[0]].data;
    let lo = Infinity, hi = -Infinity;
    for (let i = 0; i < N; i++) { if (o[i] < lo) lo = o[i]; if (o[i] > hi) hi = o[i]; }
    const span = hi - lo || 1;
    // small mask → upscale with smoothing
    const m = canvas(S, S); const mg = ctx2d(m); const md = mg.createImageData(S, S);
    for (let i = 0; i < N; i++) { const v = ((o[i] - lo) / span) * 255; md.data[i * 4] = md.data[i * 4 + 1] = md.data[i * 4 + 2] = 255; md.data[i * 4 + 3] = v; }
    mg.putImageData(md, 0, 0);
    const W = src.width, H = src.height;
    const big = canvas(W, H); const bg = ctx2d(big);
    bg.imageSmoothingEnabled = true; bg.imageSmoothingQuality = 'high';
    bg.drawImage(m, 0, 0, W, H);
    const bd = bg.getImageData(0, 0, W, H).data;
    const prob = new Uint8Array(W * H);
    for (let i = 0; i < prob.length; i++) prob[i] = bd[i * 4 + 3];
    return prob;
  }

  /* ── colour helpers (sRGB → Lab) ── */
  const lin = (c) => { c /= 255; return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); };
  const LUT = new Float32Array(256); for (let i = 0; i < 256; i++) LUT[i] = lin(i);
  function lab(r, g, b) {
    const R = LUT[r], G = LUT[g], B = LUT[b];
    let x = (R * 0.4124 + G * 0.3576 + B * 0.1805) / 0.95047;
    let y = (R * 0.2126 + G * 0.7152 + B * 0.0722);
    let z = (R * 0.0193 + G * 0.1192 + B * 0.9505) / 1.08883;
    const fx = (t) => t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116;
    x = fx(x); y = fx(y); z = fx(z);
    return [116 * y - 16, 500 * (x - y), 200 * (y - z)];
  }

  function kmeans(pts, k, iters = 8) {
    if (!pts.length) return [];
    const cs = [];
    for (let i = 0; i < k; i++) cs.push(pts[Math.floor((i + 0.5) * pts.length / k)].slice());
    const asg = new Int32Array(pts.length);
    for (let it = 0; it < iters; it++) {
      const sum = cs.map(() => [0, 0, 0, 0]);
      for (let i = 0; i < pts.length; i++) {
        let bi = 0, bd = Infinity; const p = pts[i];
        for (let j = 0; j < cs.length; j++) { const c = cs[j]; const dd = (p[0] - c[0]) ** 2 + (p[1] - c[1]) ** 2 + (p[2] - c[2]) ** 2; if (dd < bd) { bd = dd; bi = j; } }
        asg[i] = bi; const s = sum[bi]; s[0] += p[0]; s[1] += p[1]; s[2] += p[2]; s[3]++;
      }
      for (let j = 0; j < cs.length; j++) if (sum[j][3]) cs[j] = [sum[j][0] / sum[j][3], sum[j][1] / sum[j][3], sum[j][2] / sum[j][3]];
    }
    const counts = new Array(cs.length).fill(0);
    for (let i = 0; i < pts.length; i++) counts[asg[i]]++;
    return cs.map((c, j) => ({ c, n: counts[j], w: counts[j] / pts.length }));
  }

  /* analyse the photo's border: how uniform is the backdrop? */
  function borderStats(labArr, W, H) {
    const pts = []; const band = Math.max(2, Math.round(Math.min(W, H) * 0.012));
    const step = Math.max(1, Math.round((W + H) / 900));
    for (let y = 0; y < H; y += step) for (let x = 0; x < W; x += step) {
      if (x < band || y < band || x >= W - band || y >= H - band) { const i = y * W + x; pts.push([labArr[i * 3], labArr[i * 3 + 1], labArr[i * 3 + 2]]); }
    }
    const cl = kmeans(pts, 3).filter((c) => c.w > 0.08);
    // uniformity: share of border pixels within 10 ΔE of a backdrop cluster
    let near = 0;
    for (const p of pts) { for (const c of cl) { if (Math.hypot(p[0] - c.c[0], p[1] - c.c[1], p[2] - c.c[2]) < 10) { near++; break; } } }
    return { clusters: cl, uniform: pts.length ? near / pts.length : 0 };
  }

  /* ── clean-backdrop cut: flood fill from the edges ── */
  function solidAlpha(src, tolerance = 1) {
    const W0 = src.width, H0 = src.height;
    const sc = Math.min(1, 640 / Math.max(W0, H0));
    const W = Math.round(W0 * sc), H = Math.round(H0 * sc);
    const c = canvas(W, H); const g = ctx2d(c); g.drawImage(src, 0, 0, W, H);
    const d = g.getImageData(0, 0, W, H).data;
    const N = W * H; const L = new Float32Array(N * 3);
    for (let i = 0; i < N; i++) { const v = lab(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]); L[i * 3] = v[0]; L[i * 3 + 1] = v[1]; L[i * 3 + 2] = v[2]; }
    const st = borderStats(L, W, H);
    const cl = st.clusters.length ? st.clusters : [{ c: [L[0], L[1], L[2]], w: 1 }];
    const T = (14 + (1 - st.uniform) * 6) * tolerance;
    const dist = new Float32Array(N);
    for (let i = 0; i < N; i++) {
      let best = Infinity;
      for (const k of cl) { const dd = Math.hypot(L[i * 3] - k.c[0], L[i * 3 + 1] - k.c[1], L[i * 3 + 2] - k.c[2]); if (dd < best) best = dd; }
      dist[i] = best;
    }
    const bgm = new Uint8Array(N); const q = new Int32Array(N); let qh = 0, qt = 0;
    const push = (i) => { if (!bgm[i] && dist[i] < T) { bgm[i] = 1; q[qt++] = i; } };
    for (let x = 0; x < W; x++) { push(x); push((H - 1) * W + x); }
    for (let y = 0; y < H; y++) { push(y * W); push(y * W + W - 1); }
    const G = 9 * tolerance; // max local step, stops leaks through soft edges
    while (qh < qt) {
      const i = q[qh++]; const x = i % W, y = (i / W) | 0;
      const nb = [x > 0 ? i - 1 : -1, x < W - 1 ? i + 1 : -1, y > 0 ? i - W : -1, y < H - 1 ? i + W : -1];
      for (const j of nb) {
        if (j < 0 || bgm[j] || dist[j] >= T) continue;
        const step = Math.hypot(L[i * 3] - L[j * 3], L[i * 3 + 1] - L[j * 3 + 1], L[i * 3 + 2] - L[j * 3 + 2]);
        if (step < G) { bgm[j] = 1; q[qt++] = j; }
      }
    }
    // enclosed gaps that are clearly backdrop (bag handles, arm gaps)
    const seen = new Uint8Array(N);
    for (let s = 0; s < N; s++) {
      if (bgm[s] || seen[s] || dist[s] >= T * 0.55) continue;
      const comp = []; qh = qt = 0; q[qt++] = s; seen[s] = 1;
      while (qh < qt) {
        const i = q[qh++]; comp.push(i); const x = i % W, y = (i / W) | 0;
        const nb = [x > 0 ? i - 1 : -1, x < W - 1 ? i + 1 : -1, y > 0 ? i - W : -1, y < H - 1 ? i + W : -1];
        for (const j of nb) if (j >= 0 && !seen[j] && !bgm[j] && dist[j] < T * 0.55) { seen[j] = 1; q[qt++] = j; }
      }
      if (comp.length > N * 0.004) for (const i of comp) bgm[i] = 1;
    }
    const a = new Uint8Array(N);
    for (let i = 0; i < N; i++) a[i] = bgm[i] ? 0 : 255;
    keepMainBlobs(a, W, H);
    // back to full size with smooth edges
    const m = canvas(W, H); const mg = ctx2d(m); const md = mg.createImageData(W, H);
    for (let i = 0; i < N; i++) { md.data[i * 4] = md.data[i * 4 + 1] = md.data[i * 4 + 2] = 255; md.data[i * 4 + 3] = a[i]; }
    mg.putImageData(md, 0, 0);
    const big = canvas(W0, H0); const bgc = ctx2d(big);
    bgc.imageSmoothingEnabled = true; bgc.imageSmoothingQuality = 'high';
    bgc.filter = 'blur(' + Math.max(0.6, 0.8 / sc) + 'px)';
    bgc.drawImage(m, 0, 0, W0, H0);
    const bd = bgc.getImageData(0, 0, W0, H0).data;
    const out = new Uint8Array(W0 * H0);
    for (let i = 0; i < out.length; i++) { let t = (bd[i * 4 + 3] / 255 - 0.25) / 0.5; t = t < 0 ? 0 : t > 1 ? 1 : t; out[i] = Math.round(t * 255); }
    return { alpha: out, uniform: st.uniform };
  }

  /* drop specks: keep connected components ≥ 6% of the largest */
  function keepMainBlobs(a, W, H) {
    const N = W * H; const lab = new Int32Array(N).fill(-1); const q = new Int32Array(N); const sizes = [];
    for (let s = 0; s < N; s++) {
      if (a[s] < 128 || lab[s] >= 0) continue;
      const id = sizes.length; let qh = 0, qt = 0; q[qt++] = s; lab[s] = id; let n = 0;
      while (qh < qt) {
        const i = q[qh++]; n++; const x = i % W, y = (i / W) | 0;
        if (x > 0 && a[i - 1] >= 128 && lab[i - 1] < 0) { lab[i - 1] = id; q[qt++] = i - 1; }
        if (x < W - 1 && a[i + 1] >= 128 && lab[i + 1] < 0) { lab[i + 1] = id; q[qt++] = i + 1; }
        if (y > 0 && a[i - W] >= 128 && lab[i - W] < 0) { lab[i - W] = id; q[qt++] = i - W; }
        if (y < H - 1 && a[i + W] >= 128 && lab[i + W] < 0) { lab[i + W] = id; q[qt++] = i + W; }
      }
      sizes.push(n);
    }
    if (!sizes.length) return;
    const big = Math.max(...sizes);
    for (let i = 0; i < N; i++) if (lab[i] >= 0 && sizes[lab[i]] < big * 0.06) a[i] = 0;
  }

  function cleanSpecks(alpha, W, H) {
    // operate at reduced resolution for speed, then gate full-res alpha
    const sc = Math.min(1, 480 / Math.max(W, H));
    const w = Math.max(1, Math.round(W * sc)), h = Math.max(1, Math.round(H * sc));
    const small = new Uint8Array(w * h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) small[y * w + x] = alpha[Math.min(H - 1, Math.floor(y / sc)) * W + Math.min(W - 1, Math.floor(x / sc))];
    const keep = small.slice(); keepMainBlobs(keep, w, h);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const sx = Math.min(w - 1, Math.floor(x * sc)), sy = Math.min(h - 1, Math.floor(y * sc));
      const si = sy * w + sx; if (small[si] >= 128 && keep[si] < 128) alpha[y * W + x] = 0;
    }
  }

  /* public: photo/screenshot → {alpha, method, W, H} */
  async function cut(src, mode = 'auto', onStage = () => {}) {
    const W = src.width, H = src.height;
    let solid = null;
    if (mode === 'auto' || mode === 'solid') {
      onStage('Reading the backdrop');
      await new Promise((r) => setTimeout(r, 16));
      solid = solidAlpha(src);
      const fg = solid.alpha.reduce((s, v) => s + (v > 127), 0) / solid.alpha.length;
      // smart cut handles textured floors and beds better; the flood fill wins on
      // near-perfect plain backdrops (product shots, screenshots) or when wasm is unavailable
      if (mode === 'solid' || (solid.uniform > 0.975 && fg > 0.03 && fg < 0.92) || (mlBroken && fg > 0.01)) {
        return { alpha: solid.alpha, method: 'solid', W, H };
      }
    }
    try {
      onStage('Smart cut is thinking');
      const prob = await mlProb(src);
      const a = fromProb(prob);
      cleanSpecks(a, W, H);
      const fg = a.reduce((s, v) => s + (v > 127), 0) / a.length;
      if (fg > 0.01) return { alpha: a, prob, method: 'smart', W, H };
    } catch (e) { console.warn('[bg] smart cut failed', e); }
    if (!solid) solid = solidAlpha(src);
    return { alpha: solid.alpha, method: 'solid', W, H };
  }

  /* magic wand: remove the region connected to (x,y) that matches its colour */
  function wand(src, alpha, x0, y0, tol = 16) {
    const W = src.width, H = src.height;
    const d = ctx2d(src).getImageData(0, 0, W, H).data;
    const i0 = (y0 | 0) * W + (x0 | 0);
    const ref = lab(d[i0 * 4], d[i0 * 4 + 1], d[i0 * 4 + 2]);
    const seen = new Uint8Array(W * H); const q = new Int32Array(W * H); let qh = 0, qt = 0;
    q[qt++] = i0; seen[i0] = 1; let n = 0;
    while (qh < qt) {
      const i = q[qh++]; alpha[i] = 0; n++;
      const x = i % W, y = (i / W) | 0;
      const nb = [x > 0 ? i - 1 : -1, x < W - 1 ? i + 1 : -1, y > 0 ? i - W : -1, y < H - 1 ? i + W : -1];
      for (const j of nb) {
        if (j < 0 || seen[j]) continue; seen[j] = 1;
        const v = lab(d[j * 4], d[j * 4 + 1], d[j * 4 + 2]);
        if (Math.hypot(v[0] - ref[0], v[1] - ref[1], v[2] - ref[2]) < tol) q[qt++] = j;
      }
    }
    return n;
  }

  /* re-cut with a sensitivity (0 = tight … 1 = loose) */
  function recut(src, res, k) {
    if (res.method === 'smart' && res.prob) {
      const a = fromProb(res.prob, 0.42 - k * 0.4); cleanSpecks(a, res.W, res.H); return a;
    }
    return solidAlpha(src, 0.55 + k * 0.9).alpha;
  }

  return { cut, recut, warmup, wand, lab, kmeans, get backend() { return backend; }, get mlBroken() { return mlBroken; } };
})();
