/* ───────────────────────────────────────────────────────────
   Colour: palette extraction, fashion colour names, harmony.
   ─────────────────────────────────────────────────────────── */
const Color = (() => {
  const hex2rgb = (h) => { h = h.replace('#', ''); if (h.length === 3) h = h.split('').map((c) => c + c).join(''); const n = parseInt(h, 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; };
  const rgb2hex = (r, g, b) => '#' + [r, g, b].map((v) => Math.max(0, Math.min(255, Math.round(v))).toString(16).padStart(2, '0')).join('').toUpperCase();
  const labOf = (hex) => { const [r, g, b] = hex2rgb(hex); return BG.lab(r, g, b); };
  const dE = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
  const lch = (hex) => { const [L, a, b] = labOf(hex); return { L, C: Math.hypot(a, b), H: (Math.atan2(b, a) * 180 / Math.PI + 360) % 360 }; };

  // [name, hex, neutral?]
  const NAMES = [
    ['black', '#141316', 1], ['charcoal', '#38373D', 1], ['grey', '#8B8A90', 1], ['silver', '#C4C4C8', 1], ['white', '#F7F7F4', 1],
    ['ivory', '#F4EFE2', 1], ['cream', '#EDE3CC', 1], ['oatmeal', '#D9CBB0', 1], ['beige', '#D2BC98', 1], ['camel', '#C0975F', 1],
    ['tan', '#A9814F', 1], ['brown', '#6E4B30', 1], ['chocolate', '#3E2A1F', 1], ['navy', '#1E2A4C', 1], ['denim', '#4C6C9E', 1],
    ['light denim', '#93ADD0', 1], ['olive', '#6A6A38', 1], ['khaki', '#A79E6C', 1],
    ['red', '#D3222E', 0], ['cherry', '#B0102A', 0], ['burgundy', '#6A1A2B', 0], ['rust', '#B4542A', 0], ['terracotta', '#C8694A', 0],
    ['orange', '#F27A20', 0], ['coral', '#F7786B', 0], ['peach', '#F8C09E', 0], ['mustard', '#D3A52A', 0], ['yellow', '#F6D22A', 0],
    ['butter', '#F6E6A0', 0], ['lime', '#A9D33A', 0], ['sage', '#A2B08A', 0], ['mint', '#A8E4CC', 0], ['green', '#2F8A55', 0],
    ['emerald', '#0F8A5F', 0], ['forest', '#24452F', 0], ['teal', '#1E7878', 0], ['turquoise', '#38C4BE', 0], ['sky blue', '#87BEE6', 0],
    ['baby blue', '#BCD8F1', 0], ['cobalt', '#2A4FD5', 0], ['royal blue', '#2A44A3', 0], ['lavender', '#C4B2E1', 0], ['lilac', '#B48FC9', 0],
    ['purple', '#6A3C99', 0], ['plum', '#5A2A4A', 0], ['magenta', '#C3195C', 0], ['hot pink', '#FF3E99', 0], ['pink', '#F4A5C1', 0],
    ['blush', '#F2D0D2', 0], ['gold', '#C8A447', 0],
  ].map(([n, h, neu]) => ({ name: n, hex: h, neutral: !!neu, lab: labOf(h) }));

  function nameOf(hex) {
    const l = labOf(hex); let best = NAMES[0], bd = Infinity;
    for (const c of NAMES) { const d = dE(l, c.lab); if (d < bd) { bd = d; best = c; } }
    const { C } = lch(hex);
    return { name: best.name, neutral: best.neutral || C < 10 };
  }

  /* palette from an RGBA canvas (alpha = cut-out) */
  function extract(cnv) {
    const g = cnv.getContext('2d', { willReadFrequently: true });
    const { width: W, height: H } = cnv; const d = g.getImageData(0, 0, W, H).data;
    const pts = []; const total = W * H; const step = Math.max(1, Math.floor(Math.sqrt(total / 5000)));
    for (let y = 0; y < H; y += step) for (let x = 0; x < W; x += step) {
      const i = (y * W + x) * 4; if (d[i + 3] < 200) continue;
      pts.push([d[i], d[i + 1], d[i + 2]]);
    }
    if (pts.length < 10) return [];
    const labs = pts.map((p) => BG.lab(p[0], p[1], p[2]));
    const cl = BG.kmeans(labs, 5, 10);
    // average RGB per cluster
    const sums = cl.map(() => [0, 0, 0, 0]);
    labs.forEach((l, i) => { let bi = 0, bd = Infinity; cl.forEach((c, j) => { const dd = dE(l, c.c); if (dd < bd) { bd = dd; bi = j; } }); const s = sums[bi]; s[0] += pts[i][0]; s[1] += pts[i][1]; s[2] += pts[i][2]; s[3]++; });
    let out = sums.filter((s) => s[3]).map((s) => ({ hex: rgb2hex(s[0] / s[3], s[1] / s[3], s[2] / s[3]), pct: s[3] / pts.length }));
    // merge near-duplicates
    out.sort((a, b) => b.pct - a.pct);
    const merged = [];
    for (const c of out) {
      const m = merged.find((x) => dE(labOf(x.hex), labOf(c.hex)) < 14);
      if (m) m.pct += c.pct; else merged.push({ ...c });
    }
    const named = [];
    for (const c of merged.filter((x) => x.pct >= 0.06).map((x) => ({ ...x, ...nameOf(x.hex) }))) {
      const same = named.find((n) => n.name === c.name);
      if (same) same.pct += c.pct; else named.push(c);
    }
    return named.slice(0, 4).map((c) => ({ ...c, pct: Math.round(c.pct * 100) / 100 }));
  }

  /* soft tint for card backgrounds */
  function tint(item) { return item?.colors?.[0]?.hex || '#B99CFF'; }

  const WEIGHT = { top: 1, dress: 1.3, outerwear: 1.1, bottom: 0.9, shoes: 0.35, bag: 0.3, accessory: 0.15 };
  const hueDiff = (a, b) => { const d = Math.abs(a - b) % 360; return d > 180 ? 360 - d : d; };

  /* harmony of an outfit → {score 0-10, type, note, palette} */
  function harmony(items) {
    const sw = [];
    for (const it of items) {
      const w = WEIGHT[it.category] ?? 0.5;
      (it.colors || []).slice(0, 2).forEach((c, k) => sw.push({ hex: c.hex, w: w * (k ? 0.35 : 1) * (c.pct || 0.6), neutral: c.neutral ?? nameOf(c.hex).neutral, name: c.name || nameOf(c.hex).name, item: it }));
    }
    const palette = [];
    for (const s of [...sw].sort((a, b) => b.w - a.w)) if (!palette.some((p) => dE(labOf(p), labOf(s.hex)) < 12)) palette.push(s.hex);
    // tiny accents (a logo, a heel tab) don't count as part of the colour story
    const colours = sw.filter((s) => !s.neutral && lch(s.hex).C > 18 && s.w >= 0.05);
    const fams = [];
    for (const c of colours) {
      const h = lch(c.hex).H; const f = fams.find((x) => hueDiff(x.h, h) < 28);
      if (f) { f.w += c.w; f.names.add(c.name); } else fams.push({ h, w: c.w, names: new Set([c.name]), C: lch(c.hex).C });
    }
    fams.sort((a, b) => b.w - a.w);
    let score, type, note;
    const neutralNames = [...new Set(sw.filter((s) => s.neutral).map((s) => s.name))];
    if (!fams.length) {
      const Ls = sw.map((s) => lch(s.hex).L); const spread = Math.max(...Ls) - Math.min(...Ls);
      type = 'Neutral palette'; score = spread > 25 ? 8.4 : 7.6;
      note = `All neutrals (${neutralNames.slice(0, 3).join(', ')}): calm and easy, with ${spread > 25 ? 'good light-dark contrast keeping it crisp' : 'low contrast, so texture does the talking'}.`;
    } else if (fams.length === 1) {
      const f = fams[0]; const share = f.w / sw.reduce((s, x) => s + x.w, 0);
      if (share > 0.7) { type = 'Tonal'; score = 8.8; note = `Head-to-toe ${[...f.names].join(' and ')} in different depths reads polished and intentional.`; }
      else { type = 'Neutral + one pop'; score = 9.1; note = `${cap([...f.names][0])} is the single pop against ${neutralNames.slice(0, 2).join(' and ') || 'neutrals'}, the classic 60-30-10 balance.`; }
    } else {
      const a = fams[0], b = fams[1]; const d = hueDiff(a.h, b.h);
      const loud = a.C > 55 && b.C > 55;
      if (fams.length >= 3) {
        const d2 = hueDiff(a.h, fams[2].h);
        if (Math.abs(d - 120) < 25 && Math.abs(d2 - 120) < 30) { type = 'Triadic'; score = 7.2; note = 'Three evenly spaced hues: playful and bold, best kept to small doses.'; }
        else { type = 'Colour mix'; score = loud ? 5 : 6.2; note = 'Lots of colours at once. Swap one piece for a neutral to calm it down.'; }
      } else if (d < 60) { type = 'Analogous'; score = 8.6; note = `${cap([...a.names][0])} and ${[...b.names][0]} sit side by side on the colour wheel, so they blend smoothly.`; }
      else if (d > 145) { type = 'Complementary'; score = loud ? 7.4 : 8.7; note = `${cap([...a.names][0])} and ${[...b.names][0]} are opposites, so each makes the other glow${loud ? '. Both are loud, so let one lead' : ''}.`; }
      else if (Math.abs(d - 120) < 25) { type = 'Split-complementary'; score = 7.6; note = `${cap([...a.names][0])} with ${[...b.names][0]} is a bright, balanced contrast.`; }
      else { type = 'Clash risk'; score = loud ? 4.6 : 6; note = `${cap([...a.names][0])} and ${[...b.names][0]} fight a little. A neutral layer between them helps.`; }
    }
    // pattern rule
    const patterned = items.filter((i) => i.pattern && !/solid|plain|none/i.test(i.pattern));
    if (patterned.length > 1) { score -= 1.2; note += ' Two patterns compete for attention.'; }
    return { score: Math.max(1, Math.min(10, Math.round(score * 10) / 10)), type, note, palette: palette.slice(0, 5) };
  }

  const cap = (s) => (s ? s[0].toUpperCase() + s.slice(1) : s);

  /* closet-wide colour distribution for the palette bar */
  function closetPalette(items) {
    const buckets = new Map();
    for (const it of items) for (const c of (it.colors || []).slice(0, 2)) {
      const n = c.name || nameOf(c.hex).name; const b = buckets.get(n) || { name: n, hex: c.hex, w: 0 };
      b.w += c.pct || 0.5; buckets.set(n, b);
    }
    return [...buckets.values()].sort((a, b) => lch(a.hex).H - lch(b.hex).H).sort((a, b) => (nameOf(a.hex).neutral - nameOf(b.hex).neutral));
  }

  return { extract, nameOf, harmony, tint, closetPalette, hex2rgb, rgb2hex, lch, cap };
})();
