/* ───────────────────────────────────────────────────────────
   Night mode: a thunderstorm rolls in, lightning strikes, and on the
   brightest flash the whole app switches to a black / blue / grey
   palette. Switching back plays a sunrise. Thunder is synthesised with
   Web Audio (no files). Flashes stay at three or fewer per second, and
   reduced-motion viewers get a calm crossfade instead.
   ─────────────────────────────────────────────────────────── */
const Storm = (() => {
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let layer, cvs, g, sky, flashEl, glowEl, dawn, app;
  let VW = 1, VH = 1, dpr = 1, busy = false, ac = null, ambientT = 0;
  const subs = new Set();
  const store = {
    get() { try { return localStorage.getItem('cp.night') === '1'; } catch { return false; } },
    set(v) { try { localStorage.setItem('cp.night', v ? '1' : '0'); } catch { /* private mode */ } },
  };
  const isNight = () => document.documentElement.dataset.night === 'on';
  function setNight(on) {
    if (on) document.documentElement.dataset.night = 'on'; else delete document.documentElement.dataset.night;
    store.set(on); subs.forEach((f) => f(on)); scheduleAmbient();
  }

  function size() {
    const r = layer.getBoundingClientRect(); VW = r.width || innerWidth; VH = r.height || innerHeight;
    dpr = Math.min(2, devicePixelRatio || 1); cvs.width = Math.round(VW * dpr); cvs.height = Math.round(VH * dpr);
  }

  /* ── lightning geometry: midpoint displacement + branches ── */
  function zig(x0, y0, x1, y1, rough, levels) {
    let pts = [[x0, y0], [x1, y1]]; let d = Math.hypot(x1 - x0, y1 - y0) * rough;
    for (let i = 0; i < levels; i++) {
      const next = [pts[0]];
      for (let j = 0; j < pts.length - 1; j++) {
        const [ax, ay] = pts[j], [bx, by] = pts[j + 1];
        next.push([(ax + bx) / 2 + (Math.random() - 0.5) * d, (ay + by) / 2 + (Math.random() - 0.5) * d * 0.3], [bx, by]);
      }
      pts = next; d *= 0.55;
    }
    return pts;
  }
  function makeBolt(x, power) {
    const y1 = VH * (0.62 + Math.random() * 0.3); const x1 = x + (Math.random() - 0.5) * VW * 0.25;
    const main = zig(x, -20, x1, y1, 0.28, 7); const paths = [[main, 2.6 * power]];
    const nb = 2 + Math.floor(Math.random() * 3 * power);
    for (let i = 0; i < nb; i++) {
      const at = main[Math.floor(main.length * (0.2 + Math.random() * 0.5))];
      const len = VH * (0.12 + Math.random() * 0.22) * power; const dir = Math.random() < 0.5 ? -1 : 1;
      paths.push([zig(at[0], at[1], at[0] + dir * len * (0.5 + Math.random()), at[1] + len, 0.3, 5), 1.2 * power]);
    }
    return { paths, end: [x1, y1], power };
  }
  function strokePts(p) { g.beginPath(); g.moveTo(p[0][0], p[0][1]); for (let i = 1; i < p.length; i++) g.lineTo(p[i][0], p[i][1]); g.stroke(); }
  function drawBolt(b, a) {
    if (a <= 0.01) return;
    g.save(); g.globalAlpha = a; g.lineJoin = 'round'; g.lineCap = 'round';
    for (const [pts, w] of b.paths) {
      g.shadowColor = '#5AA2FF'; g.shadowBlur = 34; g.strokeStyle = 'rgba(120,175,255,.55)'; g.lineWidth = w * 4.5; strokePts(pts);
      g.shadowBlur = 10; g.strokeStyle = '#F4F8FF'; g.lineWidth = w; strokePts(pts);
    }
    const [ex, ey] = b.end; const gr = g.createRadialGradient(ex, ey, 0, ex, ey, VW * 0.22 * b.power);
    gr.addColorStop(0, 'rgba(170,205,255,.45)'); gr.addColorStop(1, 'rgba(170,205,255,0)');
    g.shadowBlur = 0; g.fillStyle = gr; g.fillRect(0, 0, VW, VH);
    g.restore();
  }
  // bolt brightness over its life: strike, dip, re-strike, fade
  const boltAlpha = (ms) => (ms < 0 ? 0 : ms < 70 ? 1 : ms < 120 ? 0.25 : ms < 190 ? 1 : ms < 420 ? 1 - (ms - 190) / 230 : 0);

  /* ── thunder: noise crack + low rumble + sub boom ── */
  function audio() {
    if (ac) return ac;
    try { const A = window.AudioContext || window.webkitAudioContext; if (!A) return null; ac = new A(); } catch { ac = null; }
    return ac;
  }
  let noise = null;
  function noiseBuf(ctx) {
    if (noise) return noise;
    const len = ctx.sampleRate * 5; noise = ctx.createBuffer(2, len, ctx.sampleRate);
    for (let ch = 0; ch < 2; ch++) { const d = noise.getChannelData(ch); let last = 0; for (let i = 0; i < len; i++) { const w = Math.random() * 2 - 1; last = (last + 0.02 * w) / 1.02; d[i] = last * 3.2 + w * 0.04; } }
    return noise;
  }
  function thunder(intensity = 1, delay = 0) {
    const ctx = audio(); if (!ctx) return;
    if (ctx.state === 'suspended') ctx.resume().catch(() => {});
    const t = ctx.currentTime + delay + 0.02;
    const comp = ctx.createDynamicsCompressor(); comp.threshold.value = -18; comp.ratio.value = 6;
    const master = ctx.createGain(); master.gain.value = 0.75; comp.connect(master).connect(ctx.destination);
    // crack
    const c = ctx.createBufferSource(); c.buffer = noiseBuf(ctx);
    const hp = ctx.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 900;
    const cg = ctx.createGain(); cg.gain.setValueAtTime(0, t); cg.gain.linearRampToValueAtTime(1.6 * intensity, t + 0.006); cg.gain.exponentialRampToValueAtTime(0.001, t + 0.35);
    c.connect(hp).connect(cg).connect(comp); c.start(t, Math.random() * 2, 0.5);
    // rumble with a couple of swells
    const r = ctx.createBufferSource(); r.buffer = noiseBuf(ctx);
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.setValueAtTime(420, t); lp.frequency.exponentialRampToValueAtTime(110, t + 2.6);
    const rg = ctx.createGain(); const dur = 2.6 + intensity * 1.4;
    rg.gain.setValueAtTime(0.0001, t); rg.gain.exponentialRampToValueAtTime(2.4 * intensity, t + 0.09);
    rg.gain.exponentialRampToValueAtTime(0.9 * intensity, t + 0.6); rg.gain.linearRampToValueAtTime(1.5 * intensity, t + 0.95);
    rg.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    r.connect(lp).connect(rg).connect(comp); r.start(t, Math.random() * 1.5, dur + 0.1);
    // sub boom
    const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.setValueAtTime(62, t); o.frequency.exponentialRampToValueAtTime(32, t + 1.1);
    const og = ctx.createGain(); og.gain.setValueAtTime(0.0001, t); og.gain.exponentialRampToValueAtTime(0.9 * intensity, t + 0.03); og.gain.exponentialRampToValueAtTime(0.0001, t + 1.3);
    o.connect(og).connect(comp); o.start(t); o.stop(t + 1.4);
  }
  function chime() {
    const ctx = audio(); if (!ctx) return;
    if (ctx.state === 'suspended') ctx.resume().catch(() => {});
    const t = ctx.currentTime + 0.02; const out = ctx.createGain(); out.gain.value = 0.18; out.connect(ctx.destination);
    [784, 988, 1175, 1568].forEach((f, i) => {
      const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.value = f; const gn = ctx.createGain(); const s = t + i * 0.09;
      gn.gain.setValueAtTime(0.0001, s); gn.gain.exponentialRampToValueAtTime(0.9, s + 0.02); gn.gain.exponentialRampToValueAtTime(0.0001, s + 1.2);
      o.connect(gn).connect(out); o.start(s); o.stop(s + 1.3);
    });
  }

  function flash(peak, dur) { flashEl.animate([{ opacity: peak }, { opacity: 0 }], { duration: dur, easing: 'cubic-bezier(.2,.7,.3,1)' }); }
  function shake(power, dur) {
    const k = []; for (let i = 0; i <= 12; i++) { const a = (1 - i / 12) * power; k.push({ transform: i === 12 ? 'none' : `translate(${(Math.random() - 0.5) * a * 2}px, ${(Math.random() - 0.5) * a * 2}px) rotate(${(Math.random() - 0.5) * a * 0.08}deg)` }); }
    app.animate(k, { duration: dur, easing: 'linear' });
  }

  /* ── day → night ── */
  function toNight() {
    return new Promise((res) => {
      busy = true; size(); layer.classList.add('on');
      if (reduced) {
        sky.animate([{ opacity: 0 }, { opacity: 0.9 }, { opacity: 0 }], { duration: 1400, easing: 'ease-in-out' });
        thunder(0.8, 0.1); setTimeout(() => setNight(true), 650);
        setTimeout(() => { layer.classList.remove('on'); busy = false; res(); }, 1450); return;
      }
      const T = 3000;
      const strikes = [
        { at: 380, x: VW * (0.18 + Math.random() * 0.12), p: 0.75, snd: 0.55, sd: 0.05 },
        { at: 800, x: VW * (0.45 + Math.random() * 0.12), p: 1.15, snd: 1, sd: 0, big: true },
        { at: 1500, x: VW * (0.74 + Math.random() * 0.14), p: 0.6, snd: 0.4, sd: 0.4 },
      ].map((s) => ({ ...s, bolt: makeBolt(s.x, s.p), fired: false }));
      const drops = Array.from({ length: Math.round(VW / 6) }, () => ({ x: Math.random() * VW * 1.3, y: Math.random() * VH, v: 1300 + Math.random() * 900, l: 14 + Math.random() * 26 }));
      sky.animate([{ opacity: 0 }, { opacity: 0.94, offset: 0.14 }, { opacity: 0.9, offset: 0.6 }, { opacity: 0 }], { duration: T, easing: 'ease-in-out' });
      const t0 = performance.now(); let last = t0; let swapped = false;
      const step = (now) => {
        const ms = now - t0; const dt = (now - last) / 1000; last = now;
        g.setTransform(dpr, 0, 0, dpr, 0, 0); g.clearRect(0, 0, VW, VH);
        const rain = Math.min(1, ms / 500) * (ms > T - 700 ? Math.max(0, (T - ms) / 700) : 1);
        g.strokeStyle = 'rgba(170,200,240,.55)'; g.lineWidth = 1.3; g.globalAlpha = rain; g.beginPath();
        for (const d of drops) { d.y += d.v * dt; d.x -= d.v * dt * 0.22; if (d.y > VH) { d.y = -d.l; d.x = Math.random() * VW * 1.3; } g.moveTo(d.x, d.y); g.lineTo(d.x - d.l * 0.22, d.y + d.l); }
        g.stroke(); g.globalAlpha = 1;
        for (const s of strikes) {
          if (!s.fired && ms >= s.at) {
            s.fired = true; thunder(s.snd, s.sd);
            flash(s.big ? 0.95 : 0.55, s.big ? 520 : 300);
            if (s.big) { shake(16, 650); setTimeout(() => flash(0.6, 260), 140); }
          }
          drawBolt(s.bolt, boltAlpha(ms - s.at));
        }
        if (!swapped && ms >= 830) { swapped = true; setNight(true); }
        if (ms < T) requestAnimationFrame(step);
        else { g.clearRect(0, 0, VW, VH); layer.classList.remove('on'); busy = false; res(); }
      };
      requestAnimationFrame(step);
    });
  }

  /* ── night → day ── */
  function toDay() {
    return new Promise((res) => {
      busy = true; layer.classList.add('on'); chime();
      if (reduced) {
        dawn.animate([{ opacity: 0 }, { opacity: 1 }, { opacity: 0 }], { duration: 1100 });
        setTimeout(() => setNight(false), 520); setTimeout(() => { layer.classList.remove('on'); busy = false; res(); }, 1150); return;
      }
      dawn.animate([
        { opacity: 1, clipPath: 'circle(0% at 50% -10%)', transform: 'rotate(0deg)' },
        { opacity: 1, clipPath: 'circle(160% at 50% -10%)', offset: 0.42 },
        { opacity: 1, offset: 0.55 },
        { opacity: 0, clipPath: 'circle(160% at 50% -10%)', transform: 'rotate(0deg)' },
      ], { duration: 1500, easing: 'cubic-bezier(.3,.6,.3,1)' });
      setTimeout(() => setNight(false), 650);
      setTimeout(() => { layer.classList.remove('on'); busy = false; res(); }, 1520);
    });
  }

  /* distant flicker now and then while browsing the map at night */
  function scheduleAmbient() {
    clearTimeout(ambientT);
    if (!isNight() || reduced) return;
    ambientT = setTimeout(() => {
      if (isNight() && !busy && document.visibilityState === 'visible' && document.querySelector('#world-wrap:not(.away)')) {
        glowEl.animate([{ opacity: 0 }, { opacity: 0.5, offset: 0.1 }, { opacity: 0.08, offset: 0.25 }, { opacity: 0.4, offset: 0.35 }, { opacity: 0 }], { duration: 900 });
      }
      scheduleAmbient();
    }, 14000 + Math.random() * 16000);
  }

  async function toggle() {
    if (busy) return;
    // unlock audio inside the tap itself (iOS needs this)
    const ctx = audio();
    if (ctx) { try { ctx.resume(); const src = ctx.createBufferSource(); src.buffer = ctx.createBuffer(1, 1, 22050); src.connect(ctx.destination); src.start(0); } catch { /* no sound */ } }
    if (isNight()) await toDay(); else await toNight();
  }

  function init() {
    layer = document.getElementById('storm'); cvs = document.getElementById('storm-canvas'); g = cvs.getContext('2d');
    sky = layer.querySelector('.storm-sky'); flashEl = layer.querySelector('.storm-flash'); dawn = layer.querySelector('.dawn');
    glowEl = document.querySelector('.storm-glow'); app = document.getElementById('app');
    if (store.get()) setNight(true);
    addEventListener('resize', () => { if (busy) size(); });
  }

  return { init, toggle, isNight, on: (f) => { subs.add(f); return () => subs.delete(f); }, get busy() { return busy; } };
})();
