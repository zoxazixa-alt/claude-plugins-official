/* ───────────────────────────────────────────────────────────
   World: the whole app is one zoomable map of rooms.
   A camera (translate · 3D tilt · rotate · scale) flies between the
   overview and each room. Every room has its own flight choreography,
   overlay effects and title card. The real page for a room fades in at
   the end of its flight ("push-through"), and fades back into its tile
   when the camera pulls out.
   ─────────────────────────────────────────────────────────── */
const World = (() => {
  const ROOMS = [
    { key: 'tops', label: 'Tops', kind: 'cat', fx: 'swoop', title: 'slide', blurb: 'Tees, knits, shirts' },
    { key: 'bottoms', label: 'Bottoms', kind: 'cat', fx: 'drop', title: 'drop', blurb: 'Jeans, skirts, trousers' },
    { key: 'dresses', label: 'Dresses', kind: 'cat', fx: 'twirl', title: 'twirl', blurb: 'Slips, minis, maxis' },
    { key: 'outerwear', label: 'Outerwear', kind: 'cat', fx: 'door', title: 'door', blurb: 'Coats and jackets' },
    { key: 'shoes', label: 'Shoes', kind: 'cat', fx: 'stomp', title: 'stamp', blurb: 'Sneakers to heels' },
    { key: 'bags', label: 'Bags', kind: 'cat', fx: 'whip', title: 'whip', blurb: 'Totes, minis, clutches' },
    { key: 'accessories', label: 'Accessories', kind: 'cat', fx: 'iris', title: 'sparkle', blurb: 'Jewellery, belts, hats' },
    { key: 'closet', label: 'My Closet', kind: 'closet', fx: 'dolly', title: 'classic', blurb: 'Everything you own' },
    { key: 'wishlist', label: 'Wishlist', kind: 'wish', fx: 'dream', title: 'dream', blurb: 'Try before you buy' },
    { key: 'studio', label: 'Studio', kind: 'studio', fx: 'action', title: 'clapper', blurb: 'Drag outfits together' },
    { key: 'pip', label: 'Pip', kind: 'pip', fx: 'warp', title: 'warp', blurb: 'Your AI stylist' },
    { key: 'scan', label: 'Scan', kind: 'scan', fx: 'laser', title: 'typed', blurb: 'Add a piece' },
  ];
  const DEF = Object.fromEntries(ROOMS.map((r) => [r.key, r]));
  const L_ORDER = ['tops', 'bottoms', 'dresses', 'outerwear', 'scan', 'closet', 'wishlist', 'pip', 'shoes', 'bags', 'accessories', 'studio'];
  const P_ORDER = ['tops', 'bottoms', 'dresses', 'closet', 'scan', 'pip', 'outerwear', 'shoes', 'bags', 'accessories', 'wishlist', 'studio'];

  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let wrap, world, bgLayer, cvs, g, bars, flashEl, titleEl, clapEl, stage;
  let hooks = {};
  let VW = 1, VH = 1, dpr = 1, portrait = false;
  const R = new Map();
  let bounds = { x0: 0, y0: 0, x1: 1, y1: 1 };
  let cam = { cx: 0, cy: 0, s: 1, rot: 0 };
  let s0 = 1;
  let mode = 'map', current = null, busy = false, pan = 0;
  let par = { x: 0, y: 0, tx: 0, ty: 0, raf: 0 };

  /* ── maths ── */
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const seg = (k, a, b) => clamp((k - a) / (b - a), 0, 1);
  const bell = (k, a, b) => Math.sin(Math.PI * seg(k, a, b));
  const E = {
    io3: (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2),
    io5: (t) => (t < 0.5 ? 16 * Math.pow(t, 5) : 1 - Math.pow(-2 * t + 2, 5) / 2),
    out3: (t) => 1 - Math.pow(1 - t, 3),
    in3: (t) => t * t * t,
    back: (t, s = 1.70158) => 1 + (s + 1) * Math.pow(t - 1, 3) + s * Math.pow(t - 1, 2),
    bounce: (t) => { const n = 7.5625, d = 2.75; if (t < 1 / d) return n * t * t; if (t < 2 / d) return n * (t -= 1.5 / d) * t + 0.75; if (t < 2.5 / d) return n * (t -= 2.25 / d) * t + 0.9375; return n * (t -= 2.625 / d) * t + 0.984375; },
  };
  const hash = (s) => { let h = 2166136261; for (const c of s) { h ^= c.charCodeAt(0); h = Math.imul(h, 16777619); } return h >>> 0; };
  let seed = 1; const rnd = () => ((seed = Math.imul(seed ^ (seed >>> 15), 2246822507) + 0x9e3779b9 >>> 0) / 4294967296);

  /* zoom toward a point: centre moves in step with how much the view shrinks */
  function zoomPath(A, B, e) {
    const s = Math.exp(Math.log(A.s) + (Math.log(B.s) - Math.log(A.s)) * e);
    const wA = 1 / A.s, wB = 1 / B.s, w = 1 / s;
    const f = Math.abs(wA - wB) < 1e-9 ? e : (wA - w) / (wA - wB);
    return { cx: A.cx + (B.cx - A.cx) * f, cy: A.cy + (B.cy - A.cy) * f, s, rot: (A.rot || 0) + ((B.rot || 0) - (A.rot || 0)) * e };
  }
  function screenOf(px, py, c) {
    const x = (px - c.cx) * c.s, y = (py - c.cy) * c.s; const a = (c.rot || 0) * Math.PI / 180;
    return [VW / 2 + (c.ox || 0) + x * Math.cos(a) - y * Math.sin(a), VH / 2 + (c.oy || 0) + x * Math.sin(a) + y * Math.cos(a)];
  }

  function apply(c) {
    cam = c;
    let t = `translate(${(VW / 2 + (c.ox || 0)).toFixed(2)}px, ${(VH / 2 + (c.oy || 0)).toFixed(2)}px)`;
    if (c.ry || c.rx) t += ` translateX(${c.hx || 0}px) rotateY(${(c.ry || 0).toFixed(3)}deg) translateX(${-(c.hx || 0)}px) rotateX(${(c.rx || 0).toFixed(3)}deg)`;
    t += ` rotate(${(c.rot || 0).toFixed(3)}deg) scale(${c.s.toFixed(5)}) translate(${(-c.cx).toFixed(2)}px, ${(-c.cy).toFixed(2)}px)`;
    world.style.transform = t;
    world.style.filter = c.blur > 0.4 && VW > 700 && !c.rx && !c.ry ? `blur(${Math.min(9, c.blur).toFixed(1)}px)` : '';
    // background dots drift at a fraction of the camera: depth
    const k = Math.pow(c.s / s0, 0.35);
    bgLayer.style.backgroundSize = `${(24 * k).toFixed(2)}px ${(24 * k).toFixed(2)}px`;
    bgLayer.style.backgroundPosition = `${(-c.cx * c.s * 0.12 + (c.ox || 0)).toFixed(1)}px ${(-c.cy * c.s * 0.12 + (c.oy || 0)).toFixed(1)}px`;
  }

  /* ── layout ── */
  function build() {
    world.replaceChildren();
    for (const def of ROOMS) {
      const el = document.createElement('button');
      el.className = 'room'; el.dataset.room = def.key; el.type = 'button';
      el.innerHTML = '<span class="room-bg"></span><span class="room-art"></span><span class="room-label"><b></b><small></small></span>';
      el.querySelector('.room-label b').textContent = def.label;
      el.addEventListener('click', (e) => { if (wrap.dataset.panned === '1') { e.preventDefault(); return; } go(def.key); });
      world.append(el); R.set(def.key, { def, el, x: 0, y: 0, w: 1, h: 1, rot: 0 });
    }
  }
  function layout() {
    const r = wrap.getBoundingClientRect(); VW = r.width || innerWidth; VH = r.height || innerHeight;
    portrait = VH > VW * 1.05;
    const order = portrait ? P_ORDER : L_ORDER; const cols = portrait ? 3 : 4;
    const w = VW, h = VH, gx = w * (portrait ? 0.15 : 0.12), gy = h * (portrait ? 0.07 : 0.17);
    order.forEach((key, i) => {
      const room = R.get(key); const col = i % cols, row = Math.floor(i / cols); const j = hash(key);
      room.w = w; room.h = h;
      room.x = col * (w + gx) + ((j % 7) - 3) * w * 0.012;
      room.y = row * (h + gy) + (((j >> 3) % 7) - 3) * h * 0.016;
      room.rot = (((j >> 6) % 9) - 4) * 0.75;
      Object.assign(room.el.style, { left: room.x + 'px', top: room.y + 'px', width: w + 'px', height: h + 'px' });
      room.el.style.setProperty('--rot', room.rot + 'deg');
      room.el.style.setProperty('--d', (-(j % 50) / 10) + 's');
      room.el.style.setProperty('--i', i);
    });
    world.style.setProperty('--u', (w / 100) + 'px');
    world.classList.toggle('portrait', portrait);
    const rs = [...R.values()];
    bounds = { x0: Math.min(...rs.map((q) => q.x)), y0: Math.min(...rs.map((q) => q.y)), x1: Math.max(...rs.map((q) => q.x + q.w)), y1: Math.max(...rs.map((q) => q.y + q.h)) };
    dpr = Math.min(2, devicePixelRatio || 1); cvs.width = Math.round(VW * dpr); cvs.height = Math.round(VH * dpr);
    s0 = overview().s;
    if (!busy) apply(mode === 'map' ? overview() : fit(R.get(current)));
  }
  function margins() { return { top: VW < 700 ? 92 : 104, bottom: VW < 700 ? 104 : 110, side: VW < 700 ? 14 : 44 }; }
  function overview() {
    const { top, bottom, side } = margins();
    const bw = bounds.x1 - bounds.x0, bh = bounds.y1 - bounds.y0;
    const sW = (VW - side * 2) / bw, sH = (VH - top - bottom) / bh;
    const s = portrait ? sW : Math.min(sW, sH);
    const band = VH - top - bottom; const contentH = bh * s;
    pan = clamp(pan, 0, Math.max(0, contentH - band));
    const cx = (bounds.x0 + bounds.x1) / 2;
    const cy = contentH <= band ? (bounds.y0 + bounds.y1) / 2 - ((top - bottom) / 2) / s : bounds.y0 - (top - pan - VH / 2) / s;
    return { cx, cy, s, rot: 0, ox: par.x, oy: par.y };
  }
  const fit = (room) => (room ? { cx: room.x + room.w / 2, cy: room.y + room.h / 2, s: Math.min(VW / room.w, VH / room.h), rot: -room.rot, w: room.w, h: room.h } : overview());

  /* ── frame loop ── */
  function animate(dur, frame) {
    return new Promise((res) => {
      const t0 = performance.now(); let last = t0;
      const step = (now) => { const k = Math.min(1, (now - t0) / dur); const dt = Math.min(0.05, (now - last) / 1000); last = now; frame(k, dt); if (k < 1) requestAnimationFrame(step); else res(); };
      requestAnimationFrame(step);
    });
  }

  /* ── overlay drawing ── */
  const css = (n) => getComputedStyle(document.documentElement).getPropertyValue(n).trim() || '#FF3D97';
  let X = null; // per-flight context
  function newCtx(room) {
    seed = hash(room.def.key) + (Date.now() & 0xffff);
    const pal = ['--pink', '--tang', '--lemon', '--cobalt', '--mint', '--lilac'].map(css);
    X = { room, pal, lines: Array.from({ length: 70 }, () => ({ a: rnd() * Math.PI * 2, r: rnd(), sp: 0.4 + rnd(), w: 0.8 + rnd() * 2.6, y: rnd(), c: pal[Math.floor(rnd() * pal.length)] })), parts: [], fired: {} };
  }
  function clear() { g.setTransform(dpr, 0, 0, dpr, 0, 0); g.clearRect(0, 0, VW, VH); }
  function once(name) { if (X.fired[name]) return false; X.fired[name] = true; return true; }

  function vignette(a) { if (a <= 0) return; const gr = g.createRadialGradient(VW / 2, VH / 2, Math.min(VW, VH) * 0.25, VW / 2, VH / 2, Math.hypot(VW, VH) * 0.6); gr.addColorStop(0, 'rgba(10,3,16,0)'); gr.addColorStop(1, `rgba(10,3,16,${0.6 * a})`); g.fillStyle = gr; g.fillRect(0, 0, VW, VH); }
  function radial(k, amt, cx = VW / 2, cy = VH / 2, inward = false) {
    if (amt <= 0.01) return; const maxR = Math.hypot(VW, VH) * 0.7; g.lineCap = 'round';
    for (const l of X.lines) {
      let u = (l.r + k * l.sp * 2.2) % 1; if (inward) u = 1 - u;
      const r0 = maxR * (0.08 + u * 0.92); const len = maxR * (0.05 + 0.22 * amt) * (0.4 + l.sp * 0.6);
      g.strokeStyle = l.c; g.globalAlpha = Math.min(1, amt * (0.25 + u)) * 0.85; g.lineWidth = l.w * (0.6 + u);
      g.beginPath(); g.moveTo(cx + Math.cos(l.a) * r0, cy + Math.sin(l.a) * r0); g.lineTo(cx + Math.cos(l.a) * (r0 + len), cy + Math.sin(l.a) * (r0 + len)); g.stroke();
    }
    g.globalAlpha = 1;
  }
  function linear(k, amt, angle = 0, colors) {
    if (amt <= 0.01) return; const a = angle * Math.PI / 180; const D = Math.hypot(VW, VH);
    g.save(); g.translate(VW / 2, VH / 2); g.rotate(a); g.lineCap = 'round';
    for (const l of X.lines) {
      const y = (l.y - 0.5) * D; const x = (((l.r + k * l.sp * 3) % 1) - 0.5) * D * 1.4; const len = D * (0.08 + 0.35 * amt) * l.sp;
      g.strokeStyle = colors ? colors[Math.floor(l.r * colors.length)] : l.c; g.globalAlpha = amt * 0.8; g.lineWidth = l.w;
      g.beginPath(); g.moveTo(x, y); g.lineTo(x + len, y); g.stroke();
    }
    g.restore(); g.globalAlpha = 1;
  }
  function star(x, y, r, rot) { g.beginPath(); for (let i = 0; i < 8; i++) { const rr = i % 2 ? r * 0.32 : r; const a = rot + i * Math.PI / 4; g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr); } g.closePath(); g.fill(); }
  function heart(x, y, s) { g.beginPath(); g.moveTo(x, y + s * 0.35); g.bezierCurveTo(x - s * 1.1, y - s * 0.35, x - s * 0.45, y - s * 1.05, x, y - s * 0.45); g.bezierCurveTo(x + s * 0.45, y - s * 1.05, x + s * 1.1, y - s * 0.35, x, y + s * 0.35); g.fill(); }
  function spawn(n, f) { for (let i = 0; i < n; i++) X.parts.push(f(i)); }
  function parts(dt) {
    X.parts = X.parts.filter((p) => (p.life -= dt) > 0);
    for (const p of X.parts) {
      p.vx *= p.drag || 1; p.vy = p.vy * (p.drag || 1) + (p.grav || 0) * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.rot = (p.rot || 0) + (p.vr || 0) * dt;
      const a = Math.min(1, p.life / (p.fade || 0.4)); g.globalAlpha = a; g.fillStyle = p.c; g.strokeStyle = p.c;
      if (p.t === 'star') star(p.x, p.y, p.r, p.rot);
      else if (p.t === 'heart') heart(p.x, p.y, p.r);
      else if (p.t === 'ring') { p.r += p.vr2 * dt; g.lineWidth = p.lw * a; g.beginPath(); g.arc(p.x, p.y, p.r, 0, Math.PI * 2); g.stroke(); }
      else if (p.t === 'rect') { g.save(); g.translate(p.x, p.y); g.rotate(p.rot); g.fillRect(-p.r, -p.r * 0.6, p.r * 2, p.r * 1.2); g.restore(); }
      else { g.beginPath(); g.ellipse(p.x, p.y, p.r, p.r * (p.sq || 1), p.rot, 0, Math.PI * 2); g.fill(); }
    }
    g.globalAlpha = 1;
  }
  function burst(x, y, n, opt = {}) {
    spawn(n, () => { const a = rnd() * Math.PI * 2, v = (opt.v || 420) * (0.4 + rnd()); return { t: opt.t || 'rect', x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - (opt.up || 0), r: (opt.r || 7) * (0.6 + rnd()), c: X.pal[Math.floor(rnd() * X.pal.length)], life: opt.life || 1, fade: 0.5, grav: opt.grav ?? 900, drag: 0.985, vr: (rnd() - 0.5) * 12 }; });
  }
  function ring(x, y, c, v = 1400, lw = 10) { X.parts.push({ t: 'ring', x, y, r: 10, vr2: v, lw, c, life: 0.6, fade: 0.6, vx: 0, vy: 0 }); }
  function flash(color, dur = 420, peak = 0.95) { flashEl.style.background = color; flashEl.animate([{ opacity: peak }, { opacity: 0 }], { duration: dur, easing: 'cubic-bezier(.2,.7,.3,1)' }); }
  function letterbox(on) { bars.classList.toggle('on', on); }

  /* title card */
  function titleCard(style, text) {
    titleEl.className = 'title-card'; titleEl.replaceChildren();
    if (style === 'clapper') { clapper(text); return; }
    const inner = document.createElement('span'); inner.className = 'tc-in';
    if (['drop', 'sparkle', 'typed', 'classic'].includes(style)) [...text].forEach((ch, i) => { const s = document.createElement('span'); s.className = 'tc-l'; s.style.setProperty('--i', i); s.textContent = ch === ' ' ? ' ' : ch; inner.append(s); });
    else inner.textContent = text;
    if (style === 'typed') { inner.prepend('[ '); inner.append(' ]'); }
    titleEl.append(inner);
    void titleEl.offsetWidth; titleEl.className = 'title-card on tc-' + style;
  }
  function clapper(text) {
    clapEl.querySelector('[data-scene]').textContent = text.toUpperCase();
    clapEl.classList.remove('on'); void clapEl.offsetWidth; clapEl.classList.add('on');
  }

  /* ── choreographies: cam(k, A, B) → camera; fx(k, dt, c, A, B) → overlay ── */
  const C = {
    swoop: { dur: 1650, reveal: 0.84,
      cam(k, A, B) {
        const e = E.io3(k); const c = zoomPath(A, B, e);
        let dx = B.cx - A.cx, dy = B.cy - A.cy; let L = Math.hypot(dx, dy); if (L < 1) { dx = 1; dy = 0; L = 1; }
        const arc = Math.sin(Math.PI * e) * Math.max(L * 0.45, VW * 0.9);
        c.cx += (-dy / L) * arc * (1 - e); c.cy += (dx / L) * arc * (1 - e);
        c.rot += -18 * Math.sin(Math.PI * e); c.s *= 1 + 0.08 * bell(k, 0.72, 1); c.blur = 4 * bell(k, 0.2, 0.75); return c;
      },
      fx(k) { linear(k, bell(k, 0.08, 0.85), -22, [X.pal[0], '#ffffff', X.pal[2]]); vignette(bell(k, 0, 1)); } },
    drop: { dur: 1750, reveal: 0.86,
      cam(k, A, B) {
        const M = { cx: B.cx, cy: B.cy - B.h * 1.35, s: B.s * 0.5, rot: B.rot };
        if (k < 0.4) { const c = zoomPath(A, M, E.io3(k / 0.4)); c.blur = 2 * bell(k, 0, 0.4); return c; }
        const u = (k - 0.4) / 0.6; const b = E.bounce(u);
        const c = { cx: B.cx, cy: M.cy + (B.cy - M.cy) * b, s: M.s * Math.pow(B.s / M.s, E.out3(Math.min(1, u * 1.5))), rot: B.rot };
        const hit = u > 0.364 ? Math.exp(-(u - 0.364) * 14) : 0; c.oy = 26 * hit * Math.sin((u - 0.364) * 80); c.ox = 8 * hit * Math.cos((u - 0.364) * 60);
        c.blur = 6 * bell(u, 0, 0.38); return c;
      },
      fx(k) {
        const u = seg(k, 0.4, 1); linear(k, bell(u, 0, 0.4), 90, ['#ffffff', X.pal[3], X.pal[5]]); vignette(0.8);
        if (u > 0.364 && once('land')) { ring(VW / 2, VH * 0.86, X.pal[3], 1700, 12); burst(VW * 0.3, VH, 18, { up: 500, v: 300, t: 'dot', grav: 1200 }); burst(VW * 0.7, VH, 18, { up: 500, v: 300, t: 'dot', grav: 1200 }); }
      } },
    twirl: { dur: 1800, reveal: 0.85,
      cam(k, A, B) { const e = E.io3(k); const c = zoomPath(A, B, e); c.rot = (A.rot || 0) + ((B.rot || 0) - (A.rot || 0)) * e + 360 * E.io5(k); c.blur = 3 * bell(k, 0.2, 0.8); return c; },
      fx(k, dt) {
        if (k < 0.8) spawn(3, () => { const a = rnd() * Math.PI * 2, r = Math.hypot(VW, VH) * 0.5 * (0.6 + rnd() * 0.5); return { t: rnd() < 0.5 ? 'star' : 'dot', sq: 0.5, x: VW / 2 + Math.cos(a) * r, y: VH / 2 + Math.sin(a) * r, vx: -Math.sin(a) * 600 - Math.cos(a) * 260, vy: Math.cos(a) * 600 - Math.sin(a) * 260, r: 5 + rnd() * 9, c: X.pal[Math.floor(rnd() * 3)], life: 0.9, fade: 0.5, vr: 8 }; });
        parts(dt); radial(k, bell(k, 0.2, 0.9) * 0.6); vignette(bell(k, 0, 1));
      } },
    door: { dur: 1800, reveal: 0.85,
      cam(k, A, B) { const e = E.io3(k); const c = zoomPath(A, B, e); c.hx = -VW / 2; c.ry = -62 * Math.sin(Math.PI * E.io3(seg(k, 0, 0.92))); c.rx = 10 * Math.sin(Math.PI * e); return c; },
      fx(k) {
        const u = seg(k, 0.15, 0.85); if (u > 0 && u < 1) { const x = -VW * 0.6 + u * VW * 2.2; const gr = g.createLinearGradient(x - VW * 0.45, 0, x + VW * 0.45, 0); gr.addColorStop(0, 'rgba(255,255,255,0)'); gr.addColorStop(0.5, 'rgba(240,250,255,.75)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, VW, VH); }
        linear(k, bell(k, 0.2, 0.9) * 0.6, 6, ['#ffffff', X.pal[4]]); vignette(bell(k, 0, 1));
      } },
    stomp: { dur: 1500, reveal: 0.8,
      cam(k, A, B) {
        if (k < 0.52) { const e = E.in3(k / 0.52); const c = zoomPath(A, { ...B, s: B.s * 1.45 }, e); c.rot += 8 * e; c.blur = 5 * e; return c; }
        const u = (k - 0.52) / 0.48; const c = { ...B }; c.s = B.s * (1 + 0.45 * Math.exp(-5 * u) * Math.cos(14 * u));
        const sh = 30 * Math.exp(-7 * u); c.ox = sh * Math.sin(u * 95); c.oy = sh * Math.cos(u * 77); c.rot = (B.rot || 0) + 8 * Math.exp(-6 * u) * Math.cos(11 * u); return c;
      },
      fx(k, dt) {
        radial(k, seg(k, 0.15, 0.52) * 1.1, VW / 2, VH / 2, true);
        if (k > 0.52 && once('hit')) { flash(css('--lemon'), 380, 0.85); ring(VW / 2, VH / 2, '#ffffff', 2000, 16); ring(VW / 2, VH / 2, X.pal[0], 1300, 10); burst(VW / 2, VH / 2, 40, { v: 900, grav: 1400, life: 1.1 }); }
        parts(dt); vignette(0.7);
      } },
    whip: { dur: 1650, reveal: 0.86,
      cam(k, A, B) {
        const M = { cx: B.cx - B.w * 2.1, cy: B.cy, s: B.s * 0.7, rot: B.rot };
        if (k < 0.42) return zoomPath(A, M, E.io3(k / 0.42));
        const u = (k - 0.42) / 0.58; const c = { cx: M.cx + (B.cx - M.cx) * E.back(u, 1.6), cy: B.cy, s: M.s + (B.s - M.s) * E.out3(u), rot: (B.rot || 0) - 6 * Math.sin(Math.PI * seg(u, 0, 0.6)) }; c.blur = 8 * bell(u, 0, 0.45); return c;
      },
      fx(k) { const u = seg(k, 0.42, 1); linear(u, bell(u, 0, 0.5) * 1.2, 180, ['#ffffff', X.pal[3], X.pal[5]]); vignette(0.75); } },
    iris: { dur: 1800, reveal: 0.9,
      cam(k, A, B) { const e = E.io3(k); const c = zoomPath(A, B, e); c.rot += 4 * Math.sin(Math.PI * e); return c; },
      fx(k, dt, c, A, B) {
        const [x, y] = screenOf(B.cx, B.cy, c); const full = Math.hypot(VW, VH);
        const rmin = Math.min(VW, VH) * 0.2;
        const r = k < 0.5 ? full - (full - rmin) * E.io3(k / 0.5) : k < 0.66 ? rmin : rmin + (full - rmin) * E.io3(seg(k, 0.66, 0.95));
        g.fillStyle = '#0D0614'; g.fillRect(0, 0, VW, VH); g.globalCompositeOperation = 'destination-out'; g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill(); g.globalCompositeOperation = 'source-over';
        g.strokeStyle = css('--lemon'); g.lineWidth = 6; g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.stroke();
        if (k > 0.2 && k < 0.85) spawn(2, () => { const a = rnd() * Math.PI * 2; return { t: 'star', x: x + Math.cos(a) * r, y: y + Math.sin(a) * r, vx: Math.cos(a) * 60, vy: Math.sin(a) * 60 - 40, r: 4 + rnd() * 8, c: rnd() < 0.6 ? '#FFD86B' : '#ffffff', life: 0.7, fade: 0.6, vr: 6 }; });
        parts(dt);
      } },
    dolly: { dur: 1900, reveal: 0.86,
      cam(k, A, B) { const e = E.io5(k); const c = zoomPath(A, B, e); c.rot += -4 * Math.sin(Math.PI * e); c.blur = 1.5 * bell(k, 0.3, 0.8); return c; },
      fx(k, dt) {
        const a = bell(k, 0, 1); g.save(); g.translate(VW / 2, -VH * 0.25); g.rotate((k - 0.5) * 0.25);
        for (let i = 0; i < 9; i++) { const ang = -0.55 + i * 0.14; g.rotate(i ? 0.14 : ang); g.fillStyle = `rgba(255,240,200,${0.1 * a})`; g.beginPath(); g.moveTo(0, 0); g.lineTo(-VW * 0.05, VH * 1.6); g.lineTo(VW * 0.05, VH * 1.6); g.fill(); }
        g.restore();
        if (k < 0.85) spawn(1, () => ({ t: 'dot', x: rnd() * VW, y: rnd() * VH, vx: (rnd() - 0.5) * 30, vy: -20 - rnd() * 30, r: 1.5 + rnd() * 2.5, c: '#FFF3D0', life: 1.2, fade: 0.8 }));
        parts(dt); vignette(a);
      } },
    dream: { dur: 1800, reveal: 0.84,
      cam(k, A, B) { const e = E.io3(k); const c = zoomPath(A, B, e); c.blur = 14 * bell(k, 0.05, 0.9); c.rot += 5 * Math.sin(2 * Math.PI * e); return c; },
      fx(k, dt) {
        g.fillStyle = css('--pink'); g.globalAlpha = 0.28 * bell(k, 0, 1); g.fillRect(0, 0, VW, VH); g.globalAlpha = 1;
        if (k < 0.85) spawn(2, () => ({ t: 'heart', x: rnd() * VW, y: VH + 20, vx: (rnd() - 0.5) * 80, vy: -260 - rnd() * 320, r: 10 + rnd() * 18, c: rnd() < 0.5 ? '#ffffff' : css('--pink'), life: 1.6, fade: 0.6 }));
        parts(dt);
      } },
    action: { dur: 2000, reveal: 0.87,
      cam(k, A, B) { if (k < 0.24) { const c = { ...A }; c.s = A.s * (1 + 0.04 * Math.sin(k * 60) * (0.24 - k)); return c; } const u = (k - 0.24) / 0.76; const e = E.io3(u); const c = zoomPath(A, B, e); c.rx = 52 * Math.sin(Math.PI * e); return c; },
      fx(k) {
        const a = bell(k, 0, 1); g.fillStyle = `rgba(8,4,12,${0.92 * a})`; g.fillRect(0, 0, 30, VH); g.fillRect(VW - 30, 0, 30, VH);
        g.fillStyle = `rgba(255,255,255,${0.85 * a})`; const off = (k * 900) % 46;
        for (let y = -46 + off; y < VH; y += 46) { g.fillRect(8, y, 14, 24); g.fillRect(VW - 22, y, 14, 24); }
        g.globalAlpha = a; g.fillStyle = '#FF2E4D'; g.beginPath(); g.arc(58, 120, 8, 0, Math.PI * 2); if (Math.floor(k * 8) % 2 === 0) g.fill();
        g.fillStyle = '#ffffff'; g.font = '700 15px Fredoka, system-ui'; g.fillText('REC  00:00:0' + Math.floor(k * 9) + ':' + String(Math.floor(k * 1000) % 24).padStart(2, '0'), 74, 125);
        g.globalAlpha = 1; vignette(a * 0.8);
      } },
    warp: { dur: 1600, reveal: 0.86,
      cam(k, A, B) { const e = Math.pow(k, 2.3); const c = zoomPath(A, B, E.io3(e)); c.rot += 12 * Math.sin(Math.PI * k) * (1 - k); c.blur = 7 * seg(k, 0.45, 0.9); return c; },
      fx(k) {
        g.fillStyle = `rgba(14,6,26,${0.55 * bell(k, 0, 1)})`; g.fillRect(0, 0, VW, VH);
        radial(k * (1 + k * 3), 0.3 + 1.2 * k, VW / 2, VH / 2);
        if (k > 0.82 && once('pop')) flash(css('--lemon'), 520, 1);
      } },
    laser: { dur: 1800, reveal: 0.88,
      cam(k, A, B) {
        if (k < 0.48) return zoomPath(A, { ...B, s: B.s * 0.78 }, E.out3(k / 0.48));
        if (k < 0.8) { const u = (k - 0.48) / 0.32; const c = { ...B }; c.s = B.s * (0.78 + 0.14 * u + 0.07 * Math.sin(u * 22) * (1 - u)); return c; }
        const u = (k - 0.8) / 0.2; const c = { ...B }; c.s = B.s * (0.92 + 0.08 * E.back(u, 2.4)); return c;
      },
      fx(k) {
        const a = bell(k, 0, 1); g.strokeStyle = `rgba(255,61,151,${0.22 * a})`; g.lineWidth = 1;
        for (let x = 0; x < VW; x += 40) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, VH); g.stroke(); }
        for (let y = 0; y < VH; y += 40) { g.beginPath(); g.moveTo(0, y); g.lineTo(VW, y); g.stroke(); }
        const y = VH * (0.5 - 0.47 * Math.cos(k * Math.PI * 3)); const pink = css('--pink');
        const gr = g.createLinearGradient(0, y - 120, 0, y); gr.addColorStop(0, 'rgba(255,61,151,0)'); gr.addColorStop(1, 'rgba(255,61,151,.35)');
        g.globalAlpha = a; g.fillStyle = gr; g.fillRect(0, y - 120, VW, 120); g.fillStyle = pink; g.shadowColor = pink; g.shadowBlur = 24; g.fillRect(0, y - 2, VW, 4); g.shadowBlur = 0;
        const bw = VW * (0.95 - 0.3 * E.io3(seg(k, 0.2, 0.8))), bh = VH * (0.95 - 0.3 * E.io3(seg(k, 0.2, 0.8))); const x0 = (VW - bw) / 2, y0 = (VH - bh) / 2, L = 44;
        g.strokeStyle = css('--lemon'); g.lineWidth = 6; g.lineCap = 'round';
        [[x0, y0, 1, 1], [x0 + bw, y0, -1, 1], [x0, y0 + bh, 1, -1], [x0 + bw, y0 + bh, -1, -1]].forEach(([cx, cy, sx, sy]) => { g.beginPath(); g.moveTo(cx, cy + sy * L); g.lineTo(cx, cy); g.lineTo(cx + sx * L, cy); g.stroke(); });
        g.globalAlpha = 1;
        if (k > 0.84 && once('shutter')) flash('#ffffff', 300, 1);
      } },
    back: { dur: 1100,
      cam(k, P, O) { const e = E.io3(k); const c = zoomPath(P, O, e); c.rot += 7 * Math.sin(Math.PI * e) * X.dir; c.blur = 3 * bell(k, 0.1, 0.7); return c; },
      fx(k) { radial(k, bell(k, 0, 0.9) * 0.5, VW / 2, VH / 2, true); vignette(bell(k, 0, 1)); } },
  };

  /* ── navigation ── */
  async function enter(key) {
    const room = R.get(key); if (!room) return;
    const ch = C[room.def.fx];
    if (reduced) { mode = 'room'; current = key; hooks.show?.(key); showStage(true, 0); wrap.classList.add('away'); hooks.changed?.(); return; }
    busy = true; newCtx(room); wrap.classList.remove('away'); wrap.classList.add('flying');
    hooks.changed?.(key);
    letterbox(true); titleCard(room.def.title, room.def.label);
    room.el.classList.add('target');
    const A = { ...cam, ox: 0, oy: 0 }; const B = fit(room);
    let shown = false;
    await animate(ch.dur, (k, dt) => {
      const c = ch.cam(k, A, B); apply(c); clear(); ch.fx(k, dt, c, A, B);
      if (!shown && k >= ch.reveal) { shown = true; mode = 'room'; current = key; hooks.show?.(key); showStage(true); }
    });
    clear(); apply(B); room.el.classList.remove('target');
    letterbox(false); wrap.classList.remove('flying');
    setTimeout(() => { if (mode === 'room') wrap.classList.add('away'); }, 420);
    busy = false; hooks.changed?.();
  }

  async function exit(next) {
    const room = R.get(current);
    if (reduced || !room) { showStage(false, 0); mode = 'map'; current = null; wrap.classList.remove('away'); apply(overview()); hooks.hidden?.(); hooks.changed?.(); return; }
    busy = true; newCtx(room); X.dir = (hash(room.def.key) % 2) ? 1 : -1;
    const B = fit(room); const P = { ...B, s: B.s * 1.14 }; apply(P);
    wrap.classList.remove('away'); wrap.classList.add('flying'); letterbox(true);
    showStage(false); hooks.hidden?.();
    mode = 'map'; current = null; hooks.changed?.(next || 'map');
    const O = overview();
    await animate(next ? 900 : C.back.dur, (k) => { const c = C.back.cam(k, P, O); apply(c); clear(); C.back.fx(k); });
    clear(); apply(O); wrap.classList.remove('flying');
    if (!next) letterbox(false);
    busy = false; hooks.changed?.();
  }

  function showStage(on, dur = on ? 520 : 380) {
    if (on) {
      stage.hidden = false;
      if (dur) stage.animate([{ opacity: 0, transform: 'scale(1.14)', filter: 'blur(14px)' }, { opacity: 1, transform: 'none', filter: 'blur(0px)' }], { duration: dur, easing: 'cubic-bezier(.16,1,.3,1)' });
    } else if (dur) {
      const a = stage.animate([{ opacity: 1, transform: 'none', filter: 'blur(0px)' }, { opacity: 0, transform: 'scale(.86)', filter: 'blur(8px)' }], { duration: dur, easing: 'cubic-bezier(.5,0,.75,0)', fill: 'forwards' });
      a.onfinish = () => { stage.hidden = true; a.cancel(); };
    } else stage.hidden = true;
  }

  let running = null, pending = null;
  function go(key) {
    if (running) { pending = key; return running; }
    running = (async () => {
      try {
        if (key === 'map') { if (mode === 'room') await exit(); }
        else if (mode === 'room' && current === key) { /* already here */ }
        else { if (mode === 'room') await exit(key); await enter(key); }
      } catch (e) { console.error(e); busy = false; }
    })().finally(() => {
      running = null;
      if (pending && pending !== (mode === 'room' ? current : 'map')) { const k = pending; pending = null; go(k); } else pending = null;
    });
    return running;
  }

  /* ── map interaction: pan (tall maps) + parallax ── */
  function bindMap() {
    let sy = 0, p0 = 0, down = false, moved = false;
    wrap.addEventListener('pointerdown', (e) => { if (mode !== 'map' || busy) return; down = true; moved = false; sy = e.clientY; p0 = pan; wrap.dataset.panned = '0'; });
    wrap.addEventListener('pointermove', (e) => {
      if (mode === 'map' && !busy && e.pointerType === 'mouse' && !down) { par.tx = (e.clientX / VW - 0.5) * -22; par.ty = (e.clientY / VH - 0.5) * -14; idle(); }
      if (!down) return; const dy = e.clientY - sy;
      if (Math.abs(dy) > 7) { moved = true; wrap.dataset.panned = '1'; }
      if (moved) { pan = p0 - dy; apply(overview()); }
    });
    const up = () => { down = false; setTimeout(() => { wrap.dataset.panned = '0'; }, 0); };
    wrap.addEventListener('pointerup', up); wrap.addEventListener('pointercancel', up); wrap.addEventListener('pointerleave', () => { down = false; });
    wrap.addEventListener('wheel', (e) => { if (mode !== 'map' || busy) return; const before = pan; pan += e.deltaY; apply(overview()); if (pan !== before) e.preventDefault(); }, { passive: false });
  }
  function idle() {
    if (par.raf) return;
    const step = () => {
      par.x += (par.tx - par.x) * 0.08; par.y += (par.ty - par.y) * 0.08;
      if (mode === 'map' && !busy) apply(overview());
      if (Math.abs(par.tx - par.x) > 0.1 || Math.abs(par.ty - par.y) > 0.1) par.raf = requestAnimationFrame(step); else par.raf = 0;
    };
    par.raf = requestAnimationFrame(step);
  }

  /* first frame: the camera settles onto the map while rooms drop in */
  async function intro() {
    const O = overview();
    if (reduced) { apply(O); return; }
    wrap.classList.add('intro');
    const S = { ...O, s: O.s * 0.55, rot: -10, cy: O.cy + (VH * 0.25) / O.s };
    busy = true; apply(S);
    await animate(1500, (k) => { const e = E.out3(k); const c = zoomPath(S, O, e); c.rot = -10 * (1 - E.back(k, 1.2)); apply(c); });
    apply(overview()); busy = false; wrap.classList.remove('intro');
  }

  function init(opts) {
    hooks = opts; stage = opts.stage;
    wrap = document.getElementById('world-wrap'); world = document.getElementById('world'); bgLayer = document.getElementById('world-bg');
    cvs = document.getElementById('fx-canvas'); g = cvs.getContext('2d'); bars = document.querySelector('#fx .bars');
    flashEl = document.querySelector('#fx .flash'); titleEl = document.getElementById('title-card'); clapEl = document.getElementById('clapper');
    build(); layout(); bindMap();
    let rt = 0; addEventListener('resize', () => { clearTimeout(rt); rt = setTimeout(layout, 120); });
  }

  return {
    ROOMS, DEF, init, intro, go, layout,
    room: (key) => R.get(key)?.el,
    get mode() { return mode; }, get current() { return current; }, get busy() { return busy; },
  };
})();
