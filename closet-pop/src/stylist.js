/* ───────────────────────────────────────────────────────────
   Pip: the stylist.
   Vision mode: Claude sees contact sheets of the closet (each tile
   labelled with a code) plus structured notes, and answers in JSON.
   Offline mode: colour-theory engine below, same output shape.
   ─────────────────────────────────────────────────────────── */
const CATS = ['top', 'bottom', 'dress', 'outerwear', 'shoes', 'bag', 'accessory'];
const CAT_LABEL = { top: 'Top', bottom: 'Bottom', dress: 'Dress', outerwear: 'Outerwear', shoes: 'Shoes', bag: 'Bag', accessory: 'Accessory' };
const OCCASIONS = { 'Everyday': 2, 'Work': 3.4, 'Date night': 3.4, 'Party': 3.6, 'Brunch': 2.4, 'Travel': 2, 'Gym': 1, 'Formal': 4.6 };
const VIBES = ['Minimal', 'Classic', 'Street', 'Soft romantic', 'Edgy', 'Preppy', 'Boho', 'Y2K', 'Cozy', 'Glam'];
const WEATHER = { 'Hot': 1, 'Mild': 2.4, 'Cold': 4, 'Rainy': 3 };

const Pip = (() => {
  let sample = null, vision = false, maxImages = 0;
  let state = 'checking'; // checking | on | offline
  let offlineWhy = '';
  const subs = new Set();
  const emit = () => subs.forEach((f) => f(state));

  async function init() {
    const C = window.claude;
    if (!C || typeof C.use !== 'function') { state = 'offline'; offlineWhy = 'AI styling works when this page is opened inside Claude.'; emit(); return; }
    try { sample = await C.use('sample'); } catch { sample = null; }
    if (!sample) { state = 'offline'; offlineWhy = 'AI styling is not available in this view.'; emit(); return; }
    try { const lim = await sample.limits(); vision = !!lim.images; maxImages = lim.images?.maxCount || 0; } catch { vision = false; }
    state = 'on'; emit();
  }

  const HIDE = ['not_granted', 'sampling_disabled', 'not_declared', 'capability_disabled', 'capability_removed'];
  function explain(e) {
    const code = e?.code || 'upstream_error';
    if (HIDE.includes(code)) { state = 'offline'; offlineWhy = 'AI styling was not allowed, so Pip is using offline colour rules.'; emit(); return { offline: true, msg: 'Pip switched to offline styling.' }; }
    if (code === 'images_unavailable') { vision = false; return { retry: true, msg: 'Images could not be sent, so Pip will read your notes instead. Try again.' }; }
    const copy = {
      rate_limited: 'Pip needs a breather. Try again in a minute.',
      session_expired: 'Sign in to Claude again to wake Pip up.',
      image_rejected: 'That picture did not go through. Try a different photo.',
      refused: 'Pip could not help with that one. Try asking another way.',
      invalid_json: 'Pip lost the thread. Tap to try again.',
      empty_completion: 'Pip came back empty. Try again.',
      prompt_too_large: 'Your closet is too big for one go. Filter it down and try again.',
      cancelled: '',
    };
    return { msg: copy[code] ?? 'Pip could not reach Claude just now. Try again.' };
  }

  /* ── image helpers ── */
  const imgCache = new Map();
  function loadImg(src) {
    if (!src) return Promise.reject(new Error('no src'));
    if (imgCache.has(src)) return imgCache.get(src);
    const p = new Promise((res, rej) => { const im = new Image(); im.decoding = 'async'; im.onload = () => res(im); im.onerror = rej; im.src = src; });
    imgCache.set(src, p); p.catch(() => imgCache.delete(src));
    return p;
  }
  const toBlob = (c, type = 'image/jpeg', q = 0.88) => new Promise((res) => c.toBlob(res, type, q));

  function rr(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }

  async function drawContain(g, it, x, y, w, h) {
    try {
      const im = await loadImg(Store.imgSrc(it));
      const s = Math.min(w / im.naturalWidth, h / im.naturalHeight);
      const dw = im.naturalWidth * s, dh = im.naturalHeight * s;
      g.drawImage(im, x + (w - dw) / 2, y + (h - dh) / 2, dw, dh);
    } catch { /* missing image: leave tile blank */ }
  }

  /* contact sheets: ≤30 tiles each, labelled with codes */
  async function contactSheets(coded, limit) {
    const per = 30, cols = 6, T = 200; const out = [];
    for (let s = 0; s < coded.length && out.length < limit; s += per) {
      const chunk = coded.slice(s, s + per); const c = Math.min(cols, chunk.length); const rows = Math.ceil(chunk.length / cols);
      const cv = document.createElement('canvas'); cv.width = c * T; cv.height = rows * T; const g = cv.getContext('2d');
      g.fillStyle = '#FFFFFF'; g.fillRect(0, 0, cv.width, cv.height);
      for (let i = 0; i < chunk.length; i++) {
        const { code, item } = chunk[i]; const x = (i % cols) * T, y = Math.floor(i / cols) * T;
        g.fillStyle = '#F1EDF0'; rr(g, x + 5, y + 5, T - 10, T - 10, 16); g.fill();
        await drawContain(g, item, x + 18, y + 30, T - 36, T - 44);
        g.font = 'bold 24px system-ui, sans-serif'; const tw = g.measureText(code).width;
        g.fillStyle = '#111111'; rr(g, x + 10, y + 10, tw + 18, 32, 16); g.fill();
        g.fillStyle = '#FFFFFF'; g.fillText(code, x + 19, y + 34);
      }
      out.push(await toBlob(cv));
    }
    return out;
  }

  /* a single piece on light grey, for tagging */
  async function pieceOnGrey(cv) {
    const m = 640; const s = Math.min(1, m / Math.max(cv.width, cv.height));
    const c = document.createElement('canvas'); c.width = Math.round(cv.width * s) + 40; c.height = Math.round(cv.height * s) + 40;
    const g = c.getContext('2d'); g.fillStyle = '#EDEBEE'; g.fillRect(0, 0, c.width, c.height);
    g.drawImage(cv, 20, 20, c.width - 40, c.height - 40);
    return toBlob(c, 'image/jpeg', 0.9);
  }

  /* ── closet → coded text ── */
  function code(pool) {
    const coded = pool.map((item, i) => ({ code: '#' + (i + 1), item }));
    const byCode = new Map(coded.map((c) => [c.code, c.item]));
    const codeOf = new Map(coded.map((c) => [c.item.id, c.code]));
    return { coded, byCode, codeOf };
  }
  function line({ code, item: it }) {
    const cols = (it.colors || []).map((c) => `${c.name || Color.nameOf(c.hex).name} ${c.hex}${c.pct ? ' ' + Math.round(c.pct * 100) + '%' : ''}`).join(', ');
    const bits = [
      `${code} · ${(it.category || 'piece').toUpperCase()} · "${it.name || 'Untitled'}"${it.type ? ' (' + it.type + ')' : ''}`,
      cols && `colours: ${cols}`,
      it.pattern && `pattern: ${it.pattern}`, it.material && `material: ${it.material}`, it.fit && `fit: ${it.fit}`,
      it.formality != null && `formality ${it.formality}/5`, it.warmth != null && `warmth ${it.warmth}/5`,
      it.style?.length && `style: ${it.style.join(', ')}`,
      it.owned === false && 'WISHLIST (not owned yet)', it.sample && 'sample piece',
    ].filter(Boolean);
    return bits.join(' · ');
  }

  const PERSONA = `You are Pip, the stylist inside the Closet Pop app: a world-class personal stylist and colour theorist with an editor's eye. You are warm, specific and confident, never generic.`;
  const RULES = `HOW YOU STYLE
- Complete, wearable outfits: (top + bottom) or a dress/jumpsuit, plus shoes when the closet has shoes. Add outerwear when the weather calls for it or it lifts the look. At most one bag and two accessories.
- Colour: choose a deliberate harmony and name it (tonal, monochrome, analogous, complementary, split-complementary, triadic, neutral base + one pop). Keep roughly 60/30/10 proportions. Echo an accent twice when possible. Match undertones (gold with warm colours, silver with cool). Make light/dark contrast intentional.
- Proportion: balance volume (oversized top with a slim bottom, wide leg with a fitted top). Use tucks, cuffs, rolled sleeves, belting and layering.
- Texture and pattern: mix textures; at most one bold pattern unless two patterns share a colour and differ in scale. Stripes and denim count as neutrals.
- Formality must suit the occasion and warmth must suit the weather.
- Trust the photos over the text notes if they disagree about colour or shape.`;

  async function callJSON(prompt, { images = [], tier = 'default', signal, fresh = false } = {}) {
    if (state !== 'on') throw { code: 'offline' };
    const opts = { modelTier: tier, signal };
    if (fresh) opts.cache = false;
    const imgs = vision ? images.filter(Boolean).slice(0, maxImages || 1) : [];
    if (imgs.length) opts.images = imgs;
    return sample.json(prompt, opts);
  }

  /* ── tag a freshly scanned piece ── */
  async function tag(cutCanvas, palette) {
    const blob = await pieceOnGrey(cutCanvas);
    const measured = palette.map((c) => `${c.name} ${c.hex} (${Math.round(c.pct * 100)}%)`).join(', ');
    const prompt = `${PERSONA}
The image shows one clothing item or accessory cut out from its photo. The flat light grey around it is not part of the item.${vision ? '' : ' (The image could not be attached; rely on the measured colours.)'}
Measured colours of the item: ${measured || 'unknown'}.
Identify the piece precisely. Reply with only JSON:
{"name":"short natural name, 2-4 words, like 'Cream cable knit' or 'Black leather loafers'","category":"top|bottom|dress|outerwear|shoes|bag|accessory","type":"specific garment type","colors":[{"name":"fashion colour name","hex":"#RRGGBB"}],"pattern":"solid, stripe, check, floral, graphic, animal, etc.","material":"best guess","fit":"e.g. cropped, oversized, slim, wide-leg","style":["2-4 tags from: minimal, classic, casual, street, sporty, preppy, romantic, boho, edgy, y2k, cozy, glam, playful, workwear, french"],"formality":3,"warmth":2,"seasons":["spring","summer","fall","winter"],"undertone":"warm|cool|neutral","notes":"one sentence: how to style this exact piece"}
formality is 1 (gym) to 5 (black tie). warmth is 0 (no warmth, e.g. jewellery) to 5 (winter coat).`;
    return callJSON(prompt, { images: [blob], tier: 'quick' });
  }

  function briefText(b, byCodeOfId) {
    return `- Occasion: ${b.occasion}
- Vibe: ${b.vibe || 'their own taste'}
- Weather: ${b.weather}
- Build around: ${b.must ? byCodeOfId(b.must) : 'nothing specific'}
- Wishlist pieces: ${b.wishlist ? 'allowed (mark them in "why")' : 'not allowed; use only owned pieces'}`;
  }

  /* ── three outfits for a brief ── */
  async function outfits(pool, brief, signal, fresh = false) {
    const { coded, byCode, codeOf } = code(pool);
    const sheets = vision ? await contactSheets(coded, Math.max(1, maxImages)) : [];
    const desc = (id) => { const c = codeOf.get(id); const it = pool.find((x) => x.id === id); return c ? `${c} (${it?.name})` : 'nothing specific'; };
    const prompt = `${PERSONA}
${sheets.length ? `The attached image${sheets.length > 1 ? 's are contact sheets' : ' is a contact sheet'} of the user's closet. Each tile is labelled with the piece's code.` : 'No photos are attached; work from the notes.'}

BRIEF
${briefText(brief, desc)}

CLOSET
${coded.map(line).join('\n')}

${RULES}
- Make the three outfits genuinely different (different hero piece or colour story).
- Only use codes listed above in "items". If one missing piece would perfect a look, name it in "add".

Reply with only JSON:
{"outfits":[{"name":"catchy 2-3 word name","items":["#1","#4","#9"],"harmony":"Analogous","palette":["#RRGGBB","#RRGGBB","#RRGGBB"],"score":9,"why":"1-2 sentences on why it works, naming the colour logic","tips":["specific styling move","specific styling move"],"add":""}],"note":"one short friendly line"}
Give exactly 3 outfits, strongest first. score is 1-10.`;
    const r = await callJSON(prompt, { images: sheets, signal, fresh });
    return normalizeOutfits(r, byCode);
  }

  function normalizeOutfits(r, byCode) {
    const list = Array.isArray(r?.outfits) ? r.outfits : [];
    const out = [];
    for (const o of list) {
      const ids = [...new Set((o.items || []).map((c) => String(c).trim()).map((c) => (c.startsWith('#') ? c : '#' + c)).map((c) => byCode.get(c)?.id).filter(Boolean))];
      if (ids.length < 1) continue;
      out.push({
        name: String(o.name || 'Pip pick').slice(0, 40), items: ids, harmony: String(o.harmony || ''),
        palette: (o.palette || []).filter((h) => /^#[0-9a-f]{6}$/i.test(h)).slice(0, 5),
        score: Math.max(1, Math.min(10, Number(o.score) || 8)), why: String(o.why || ''),
        tips: (o.tips || []).map(String).slice(0, 3), add: String(o.add || ''), source: 'pip',
      });
    }
    return { outfits: out, note: String(r?.note || '') };
  }

  /* ── rate a board ── */
  async function critique(boardBlob, onBoard, pool, isMe, signal) {
    const { coded, byCode, codeOf } = code(pool);
    const sheets = vision ? await contactSheets(coded, Math.max(0, maxImages - 1)) : [];
    const prompt = `${PERSONA}
The first image is an outfit the user just put together on their Closet Pop board${isMe ? ', laid over a photo of themselves as a try-on preview' : ' as a flat lay'}.${sheets.length ? ' The other image(s) are contact sheets of their whole closet, tiles labelled with codes.' : ''}
Pieces on the board: ${onBoard.map((id) => `${codeOf.get(id)} ${pool.find((p) => p.id === id)?.name || ''}`).join(', ')}

CLOSET
${coded.map(line).join('\n')}

${RULES}

Judge it like a stylist: colour harmony, proportion, texture, coherence of formality, overall vibe${isMe ? ', and how the colours suit the person in the photo' : ''}. Suggest one swap from the closet only if it clearly improves the look.
Reply with only JSON:
{"score":8,"headline":"short verdict, max 8 words","vibe":"two or three words","works":["...","..."],"tweaks":["...","..."],"swap":{"out":"#2","in":"#7","why":"..."}}
Use "swap": null when no swap is needed.`;
    const r = await callJSON(prompt, { images: [boardBlob, ...sheets], signal, fresh: true });
    const sw = r?.swap && byCode.get(String(r.swap.in)) ? { out: byCode.get(String(r.swap.out))?.id || null, in: byCode.get(String(r.swap.in)).id, why: String(r.swap.why || '') } : null;
    return { score: Math.max(1, Math.min(10, Number(r?.score) || 7)), headline: String(r?.headline || ''), vibe: String(r?.vibe || ''), works: (r?.works || []).map(String).slice(0, 3), tweaks: (r?.tweaks || []).map(String).slice(0, 3), swap: sw };
  }

  /* ── should I buy it? ── */
  async function buyCheck(cand, pool, signal) {
    const { coded, byCode, codeOf } = code(pool);
    const sheets = vision ? await contactSheets(coded, Math.max(1, maxImages)) : [];
    const cc = codeOf.get(cand.id);
    const prompt = `${PERSONA}
The user is thinking about buying ${cc} "${cand.name}" (a wishlist piece, not owned yet). Decide whether it earns a place in their closet.
${sheets.length ? 'The attached contact sheet(s) show the closet, tiles labelled with codes. ' + cc + ' is among them.' : ''}

CLOSET
${coded.map(line).join('\n')}

${RULES}

Weigh: how many complete outfits it makes with pieces they already own, colour compatibility with their palette, whether it duplicates something they have, versatility across occasions, and what gap it fills.
Reply with only JSON:
{"verdict":"buy","score":8,"headline":"max 9 words","reasons":["...","...","..."],"outfits":[{"name":"...","items":["${cc}","#1","#3"],"why":"..."}],"duplicates":["#5"],"count":6}
verdict is buy, maybe or skip. count is roughly how many distinct outfits it unlocks. Give 2 outfits that include ${cc} and only owned pieces otherwise.`;
    const r = await callJSON(prompt, { images: sheets, signal });
    const outs = normalizeOutfits({ outfits: r?.outfits || [] }, byCode).outfits;
    return {
      verdict: ['buy', 'maybe', 'skip'].includes(r?.verdict) ? r.verdict : 'maybe', score: Math.max(1, Math.min(10, Number(r?.score) || 6)),
      headline: String(r?.headline || ''), reasons: (r?.reasons || []).map(String).slice(0, 4), outfits: outs,
      duplicates: (r?.duplicates || []).map((c) => byCode.get(String(c))?.id).filter(Boolean), count: Number(r?.count) || outs.length,
    };
  }

  /* ── chat ── */
  async function chat(history, pool, onText, signal) {
    const { coded, byCode } = code(pool);
    const sheets = vision ? await contactSheets(coded, Math.max(1, maxImages)) : [];
    const head = `${PERSONA}
${sheets.length ? 'Attached are contact sheets of the user\'s closet, each tile labelled with a code.' : ''}
CLOSET
${coded.map(line).join('\n')}

${RULES}

Answer the user's styling questions about this closet. Whenever you mention a closet piece, write its code in square brackets, like [#4], so the app can show its picture. Keep replies under about 120 words unless asked for more; use short bullet lists for outfits. Plain text with simple "- " bullets and **bold** only.`;
    const turns = [{ role: 'user', content: head }, { role: 'assistant', content: 'Got it. I can see the closet. Ask me anything.' }, ...history];
    const opts = { cache: false, signal, onText: ({ text }) => onText(text) };
    if (sheets.length) opts.images = sheets.slice(0, maxImages || 1);
    const r = await sample(turns, opts);
    return { text: r.text, byCode };
  }

  /* ───────────── offline engine ───────────── */
  const NOUNS = {
    'Everyday': ['Sunday', 'Errand Era', 'Daydream', 'Easy Street'], 'Work': ['Memo', 'Nine-to-Fine', 'Boardroom', 'Agenda'],
    'Date night': ['Crush', 'Candlelight', 'Late Table', 'Moonlit'], 'Party': ['Afterglow', 'Disco', 'Main Character', 'Encore'],
    'Brunch': ['Mimosa', 'Latte', 'Sorbet', 'Sunny Side'], 'Travel': ['Jet Set', 'Carry-On', 'Postcard', 'Layover'],
    'Gym': ['Warm-Up', 'Rep Set', 'Cooldown'], 'Formal': ['Gala', 'Grand Entrance', 'Black Tie', 'Curtain Call'],
  };
  const VIBE_TAGS = { 'Minimal': ['minimal'], 'Classic': ['classic', 'french', 'preppy'], 'Street': ['street', 'sporty', 'casual'], 'Soft romantic': ['romantic', 'french'], 'Edgy': ['edgy'], 'Preppy': ['preppy', 'classic'], 'Boho': ['boho'], 'Y2K': ['y2k', 'playful'], 'Cozy': ['cozy', 'casual'], 'Glam': ['glam', 'party'] };
  const hueFam = (hex) => Math.round(Color.lch(hex).H / 30);

  function scoreSet(set, brief) {
    const h = Color.harmony(set); let s = h.score;
    const clothes = set.filter((i) => !['bag', 'accessory'].includes(i.category));
    const fs = set.map((i) => i.formality ?? 2);
    const mean = fs.reduce((a, b) => a + b, 0) / fs.length; const tf = OCCASIONS[brief.occasion] ?? 2.5;
    s -= Math.abs(mean - tf) * 0.55; if (Math.max(...fs) - Math.min(...fs) > 2) s -= 0.8;
    const tw = WEATHER[brief.weather] ?? 2.5;
    if (clothes.length) { const w = clothes.reduce((a, b) => a + (b.warmth ?? 2), 0) / clothes.length; s -= Math.abs(w - tw) * 0.25; }
    const tags = VIBE_TAGS[brief.vibe] || [];
    if (tags.length) s += 0.35 * set.filter((i) => (i.style || []).some((t) => tags.includes(String(t).toLowerCase()))).length;
    return { s, h };
  }

  function localOutfits(pool, brief) {
    const usable = pool.filter((i) => brief.wishlist || i.owned !== false);
    const by = (c) => usable.filter((i) => i.category === c);
    const tops = by('top'), bottoms = by('bottom'), dresses = by('dress'), outers = by('outerwear'), shoes = by('shoes'), bags = by('bag'), accs = by('accessory');
    let bases = [];
    tops.forEach((t) => bottoms.forEach((b) => bases.push([t, b])));
    dresses.forEach((d) => bases.push([d]));
    if (!bases.length) bases = [...tops, ...bottoms, ...dresses, ...outers].map((x) => [x]);
    const must = brief.must ? usable.find((i) => i.id === brief.must) : null;
    if (must && ['top', 'bottom', 'dress'].includes(must.category)) bases = bases.filter((b) => b.includes(must));
    const cold = ['Cold', 'Rainy'].includes(brief.weather);
    const cands = [];
    for (const base of bases.slice(0, 400)) {
      let set = [...base];
      const slots = [
        ['shoes', shoes, true], ['outerwear', outers, cold], ['bag', bags, false], ['accessory', accs, false],
      ];
      for (const [cat, opts, force] of slots) {
        if (must && must.category === cat) { set.push(must); continue; }
        if (!opts.length) continue;
        let best = null, bestS = force ? -Infinity : scoreSet(set, brief).s;
        for (const o of opts) { const sc = scoreSet([...set, o], brief).s + (cat === 'shoes' ? 0.3 : 0); if (sc > bestS) { bestS = sc; best = o; } }
        if (best) set.push(best);
      }
      const { s, h } = scoreSet(set, brief);
      cands.push({ set, s, h, core: base.map((x) => x.id) });
    }
    cands.sort((a, b) => b.s - a.s);
    const picked = [];
    for (const c of cands) {
      if (picked.length >= 3) break;
      if (picked.some((p) => c.core.filter((id) => p.core.includes(id)).length >= Math.min(2, c.core.length))) continue;
      if (picked.some((p) => c.set.filter((x) => p.set.includes(x)).length >= c.set.length - 1)) continue;
      picked.push(c);
    }
    for (const c of cands) { if (picked.length >= 3) break; if (!picked.includes(c)) picked.push(c); }
    const nouns = NOUNS[brief.occasion] || NOUNS.Everyday;
    return {
      outfits: picked.map((c, i) => {
        const hero = c.set.find((x) => !(x.colors?.[0]?.neutral)) || c.set[0];
        const cname = Color.cap(hero?.colors?.[0]?.name || Color.nameOf(hero?.colors?.[0]?.hex || '#888888').name);
        return {
          name: `${cname} ${nouns[i % nouns.length]}`, items: c.set.map((x) => x.id), harmony: c.h.type, palette: c.h.palette,
          score: Math.max(1, Math.min(10, Math.round(c.s * 10) / 10)), why: c.h.note, tips: localTips(c.set, brief), add: '', source: 'offline',
        };
      }),
      note: picked.length ? 'Styled with colour-wheel rules while I am offline.' : 'Add a few more pieces (a top, a bottom and shoes) so I can build full outfits.',
    };
  }

  function localTips(set, brief) {
    const t = []; const find = (c) => set.find((x) => x.category === c);
    const top = find('top'), bottom = find('bottom'), outer = find('outerwear'), sh = find('shoes'), bag = find('bag'), dress = find('dress');
    if (top && /oversized|relaxed|boxy/i.test(top.fit || '')) t.push(`Front-tuck the ${top.name.toLowerCase()} so the waist still shows.`);
    if (outer) t.push(`Wear the ${outer.name.toLowerCase()} open, or drape it on your shoulders for a sharper line.`);
    if (bag && !bag.colors?.[0]?.neutral) t.push(`The ${bag.name.toLowerCase()} is the one pop; keep jewellery quiet around it.`);
    if (dress && sh && /boot/i.test(sh.type || sh.name)) t.push('Boots toughen up a soft dress and make it day-friendly.');
    if (sh && /sneaker/i.test(sh.type || sh.name) && (OCCASIONS[brief.occasion] ?? 2) >= 3.4) t.push('For a dressier take, swap the sneakers for a sleeker shoe.');
    if (bottom && /jean|denim/i.test(bottom.name)) t.push('Cuff the hem once to show a little ankle with the shoes.');
    if (brief.weather === 'Rainy') t.push('Pick shoes that can handle puddles; leather or rubber over suede.');
    t.push('Echo one colour from the look in your nails or lip for a finished feel.');
    return t.slice(0, 2);
  }

  function localCritique(onBoardItems) {
    const h = Color.harmony(onBoardItems);
    const fs = onBoardItems.map((i) => i.formality ?? 2); const spread = Math.max(...fs) - Math.min(...fs);
    const works = [h.note]; const tweaks = [];
    if (spread > 2) tweaks.push('The pieces sit at very different dress levels; pull one closer to the rest.'); else works.push('The pieces share a similar level of dressiness.');
    if (!onBoardItems.some((i) => i.category === 'shoes')) tweaks.push('Add shoes to finish the look.');
    if (h.score < 7) tweaks.push('Swap one colourful piece for a neutral to calm the palette.');
    return { score: h.score, headline: h.type + (h.score >= 8 ? ' and it works' : ''), vibe: '', works, tweaks: tweaks.length ? tweaks : ['Try a belt or a tuck to define the waist.'], swap: null };
  }

  function localBuy(cand, pool) {
    const owned = pool.filter((i) => i.owned !== false && i.id !== cand.id);
    const brief = { occasion: 'Everyday', weather: 'Mild', vibe: '', must: cand.id, wishlist: true };
    const res = localOutfits([...owned, cand], brief).outfits.filter((o) => o.items.includes(cand.id));
    const strong = res.filter((o) => o.score >= 7.2);
    const dup = owned.filter((o) => o.category === cand.category && o.colors?.[0] && cand.colors?.[0] && hueFam(o.colors[0].hex) === hueFam(cand.colors[0].hex) && Math.abs(Color.lch(o.colors[0].hex).L - Color.lch(cand.colors[0].hex).L) < 12);
    const verdict = dup.length ? 'maybe' : strong.length >= 2 ? 'buy' : strong.length ? 'maybe' : 'skip';
    const reasons = [];
    reasons.push(strong.length ? `It makes ${strong.length} strong outfit${strong.length > 1 ? 's' : ''} with pieces you already own.` : 'It struggles to pair with what you own right now.');
    if (dup.length) reasons.push(`You already have something similar: ${dup.map((d) => d.name).join(', ')}.`);
    const neu = cand.colors?.[0]?.neutral; reasons.push(neu ? 'Its neutral colour makes it easy to mix.' : 'Its colour makes it a statement piece, so it needs neutral partners.');
    return { verdict, score: verdict === 'buy' ? 8 : verdict === 'maybe' ? 6 : 4, headline: verdict === 'buy' ? 'This one earns its hanger' : verdict === 'maybe' ? 'Nice, but think it over' : 'Skip it for now', reasons, outfits: res.slice(0, 2), duplicates: dup.map((d) => d.id), count: strong.length };
  }

  return {
    codes: (pool) => code(pool).byCode,
    init, tag, outfits, critique, buyCheck, chat, explain, localOutfits, localCritique, localBuy, loadImg, contactSheets,
    on: (f) => { subs.add(f); return () => subs.delete(f); },
    get state() { return state; }, get vision() { return vision; }, get offlineWhy() { return offlineWhy; },
  };
})();
