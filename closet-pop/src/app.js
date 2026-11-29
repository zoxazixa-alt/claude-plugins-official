/* ───────────────────────────────────────────────────────────
   Closet Pop: UI
   ─────────────────────────────────────────────────────────── */
(() => {
  'use strict';
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const fmt = (n) => (Math.round(n * 10) / 10).toString();

  // replaceChildren(null) would print "null"; skip empty slots everywhere
  const RC = Element.prototype.replaceChildren;
  Element.prototype.replaceChildren = function (...k) { return RC.apply(this, k.flat(Infinity).filter((x) => x != null && x !== false)); };

  function h(tag, props, ...kids) {
    const el = document.createElement(tag);
    if (props) for (const [k, v] of Object.entries(props)) {
      if (v == null || v === false) continue;
      if (k === 'class') el.className = v;
      else if (k === 'style') el.setAttribute('style', v);
      else if (k.startsWith('on') && typeof v === 'function') el.addEventListener(k.slice(2), v);
      else if (k === 'text') el.textContent = v;
      else if ((k === 'value' || k === 'checked' || k === 'disabled') && k in el) el[k] = v;
      else el.setAttribute(k, v === true ? '' : v);
    }
    for (const c of kids.flat(Infinity)) { if (c == null || c === false) continue; el.append(c.nodeType ? c : String(c)); }
    return el;
  }

  /* ── icons (static markup) ── */
  const P = {
    hanger: '<path d="M9.5 6.5a2.5 2.5 0 1 1 3.4 2.3c-.6.3-.9.8-.9 1.4V11l8.6 5.4c1 .6.6 2.1-.6 2.1H4c-1.2 0-1.6-1.5-.6-2.1L12 11"/>',
    scan: '<path d="M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2"/><path d="M12 8.5v7M8.5 12h7"/>',
    board: '<path d="M12 3l9 5-9 5-9-5 9-5z"/><path d="M3 13l9 5 9-5"/>',
    spark: '<path d="M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9L12 3z"/><path d="M19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8L19 15z"/>',
    camera: '<path d="M4 8h3l1.5-2.5h7L17 8h3a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1z"/><circle cx="12" cy="13" r="3.5"/>',
    image: '<rect x="3" y="4" width="18" height="16" rx="3"/><circle cx="9" cy="10" r="2"/><path d="M21 16l-5-5-9 9"/>',
    phone: '<rect x="6" y="2.5" width="12" height="19" rx="3"/><path d="M10.5 18.5h3"/><path d="M9.5 9.5l2 2 3.5-3.5"/>',
    check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    x: '<path d="M6 6l12 12M18 6L6 18"/>',
    trash: '<path d="M4 7h16M10 11v6M14 11v6M6 7l1 12a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2l1-12M9 7V4h6v3"/>',
    undo: '<path d="M9 14L4 9l5-5"/><path d="M4 9h10a6 6 0 0 1 0 12h-3"/>',
    eraser: '<path d="M16.5 3.5l4 4L11 17H7l-3-3 12.5-10.5z"/><path d="M7 17h13"/>',
    brush: '<path d="M18.4 2.6a2 2 0 0 1 2.9 2.9L12 14.8 9.2 12z"/><path d="M9 12.5c-2 0-3.5 1.5-3.5 3.5 0 1.5-1 2.5-2.5 2.5 1 1.5 2.7 2.5 4.5 2.5 3 0 5-2 5-5"/>',
    wand: '<path d="M4 20L15 9"/><path d="M15 3v2M15 11v2M11 7h2M17 7h2M18.5 3.5l-1 1M12.5 9.5l-1 1M18.5 10.5l-1-1"/>',
    flip: '<path d="M12 3v18"/><path d="M8 7L3 12l5 5V7z"/><path d="M16 7l5 5-5 5V7z"/>',
    up: '<path d="M12 20V7M6.5 12.5L12 7l5.5 5.5"/><path d="M5 3.5h14"/>',
    down: '<path d="M12 4v13M6.5 11.5L12 17l5.5-5.5"/><path d="M5 20.5h14"/>',
    copy: '<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
    download: '<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>',
    heart: '<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>',
    shuffle: '<path d="M3 7h3.5c2 0 3.2 1 4.2 2.6l2.6 4.8c1 1.6 2.2 2.6 4.2 2.6H21M17 13.5l4 3.5-4 3.5M3 17h3.5c1.3 0 2.2-.4 3-1.2M13.5 8.2c.8-.8 1.7-1.2 3-1.2H21M17 3.5L21 7l-4 3.5"/>',
    send: '<path d="M4 12l16-8-6 16-3-6.5L4 12z"/>',
    resize: '<path d="M14 4h6v6M10 20H4v-6M20 4l-7 7M4 20l7-7"/>',
    stop: '<rect x="6" y="6" width="12" height="12" rx="2"/>',
    user: '<circle cx="12" cy="8" r="4"/><path d="M4 21c1-4 4.5-6 8-6s7 2 8 6"/>',
    refresh: '<path d="M20 11a8 8 0 1 0-2.3 5.7"/><path d="M20 4v7h-7"/>',
    arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
    moon: '<path d="M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z"/><path d="M16.5 3.5l.6 1.5 1.5.6-1.5.6-.6 1.5-.6-1.5-1.5-.6 1.5-.6z"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M4.6 4.6L6 6M18 18l1.4 1.4M2.5 12h2M19.5 12h2M4.6 19.4L6 18M18 6l1.4-1.4"/>',
    map: '<path d="M9 4L3 6.5v13.5l6-2.5 6 2.5 6-2.5V4l-6 2.5L9 4z"/><path d="M9 4v13.5M15 6.5V20"/>',
  };
  const svgOf = (n) => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${P[n] || ''}</svg>`;
  const icon = (n) => { const t = document.createElement('template'); t.innerHTML = svgOf(n); return t.content.firstChild; };

  const LOGO = '<svg viewBox="0 0 64 64" aria-hidden="true"><rect x="3" y="3" width="58" height="58" rx="18" fill="var(--lemon)" stroke="var(--edge)" stroke-width="3"/><g class="hanger-swing"><path d="M27 16a5 5 0 1 1 7.2 4.5c-1.3.6-2.2 1.6-2.2 3V25L52 40c1.8 1.2 1 3.8-1.2 3.8H12.8c-2.2 0-3-2.6-1.2-3.8L32 25" fill="none" stroke="var(--edge)" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/></g><circle cx="49" cy="51" r="5" fill="var(--pink)" stroke="var(--edge)" stroke-width="2.5"/></svg>';
  const PIP = '<svg viewBox="0 0 120 120" class="pip" aria-hidden="true"><path d="M110 12l3 8 8 3-8 3-3 8-3-8-8-3 8-3z" fill="var(--lemon)" stroke="var(--edge)" stroke-width="2.5" stroke-linejoin="round"/><g class="pip-body"><path d="M54 20a6 6 0 1 1 8.6 5.4c-1 .5-2.6 1.2-2.6 3" fill="none" stroke="var(--edge)" stroke-width="4" stroke-linecap="round"/><path d="M18 74C18 46 36 28 60 28s42 18 42 46c0 25-18 36-42 36S18 99 18 74z" fill="var(--pink)" stroke="var(--edge)" stroke-width="4"/><path d="M30 44L60 29l30 15" fill="none" stroke="var(--edge)" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><g class="pip-eye"><ellipse cx="46" cy="68" rx="9" ry="11" fill="#fff" stroke="var(--edge)" stroke-width="3"/><circle cx="48" cy="70" r="4.6" fill="var(--edge)"/></g><g class="pip-eye"><ellipse cx="74" cy="68" rx="9" ry="11" fill="#fff" stroke="var(--edge)" stroke-width="3"/><circle cx="76" cy="70" r="4.6" fill="var(--edge)"/></g><ellipse cx="35" cy="86" rx="7" ry="4" fill="var(--lemon)"/><ellipse cx="85" cy="86" rx="7" ry="4" fill="var(--lemon)"/><path d="M53 88q7 7 14 0" fill="none" stroke="var(--edge)" stroke-width="3.5" stroke-linecap="round"/></g></svg>';
  const pipEl = (cls = 'mini-pip') => { const d = document.createElement('div'); d.className = cls; d.innerHTML = PIP; return d; };

  const CAT_PLURAL = { top: 'Tops', bottom: 'Bottoms', dress: 'Dresses', outerwear: 'Outerwear', shoes: 'Shoes', bag: 'Bags', accessory: 'Accessories' };
  const DEF = { top: [2, 2], bottom: [2, 3], dress: [3, 1], outerwear: [3, 4], shoes: [2, 2], bag: [3, 0], accessory: [3, 0] };

  const prefs = {
    get(k, d) { try { const v = localStorage.getItem('cp.' + k); return v == null ? d : JSON.parse(v); } catch { return d; } },
    set(k, v) { try { localStorage.setItem('cp.' + k, JSON.stringify(v)); } catch { /* private mode */ } },
  };
  const capUse = async (n) => { try { return window.claude?.use ? await window.claude.use(n) : null; } catch { return null; } };

  /* ── data helpers ── */
  const samplesOn = () => { const p = prefs.get('samples', null); return p === null ? Store.items.filter((i) => i.owned !== false).length < 4 : p; };
  const allItems = () => [...Store.items, ...(samplesOn() ? SAMPLES : [])];
  const byId = (id) => Store.items.find((i) => i.id === id) || SAMPLES.find((s) => s.id === id);
  const tintOf = (it) => Color.tint(it);

  /* ── toasts + confetti ── */
  function toast(msg, ms = 2600) {
    if (!msg) return;
    const t = h('div', { class: 'toast' }, msg); $('#toasts').append(t);
    setTimeout(() => { t.classList.add('out'); setTimeout(() => t.remove(), 320); }, ms);
  }
  function confetti(x, y, n = 28) {
    if (reduced) return;
    const css = getComputedStyle(document.documentElement);
    const cols = ['--pink', '--tang', '--lemon', '--cobalt', '--mint', '--lilac'].map((v) => css.getPropertyValue(v).trim());
    for (let i = 0; i < n; i++) {
      const d = h('div', { class: 'confetti', style: `left:${x}px;top:${y}px;background:${cols[i % cols.length]}` });
      document.body.append(d);
      const a = Math.random() * Math.PI * 2, v = 90 + Math.random() * 200;
      const dx = Math.cos(a) * v, dy = Math.sin(a) * v - 140;
      d.animate([
        { transform: 'translate(-50%,-50%) rotate(0deg)', opacity: 1 },
        { transform: `translate(${dx}px,${dy}px) rotate(${Math.random() * 540}deg)`, opacity: 1, offset: 0.55 },
        { transform: `translate(${dx * 1.25}px,${dy + 280}px) rotate(${Math.random() * 900}deg)`, opacity: 0 },
      ], { duration: 1100 + Math.random() * 500, easing: 'cubic-bezier(.2,.7,.4,1)' }).onfinish = () => d.remove();
    }
  }
  const centerOf = (el) => { const r = el.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; };

  /* ── sheet (modal) ── */
  const Sheet = {
    onClose: null,
    open(title, body, { narrow = false, onClose = null } = {}) {
      const w = $('#sheet');
      if (!w.hidden && this.onClose) { const f = this.onClose; this.onClose = null; f(); }
      $('#sheet-title').textContent = title; $('#sheet-body').replaceChildren(body);
      const s = w.querySelector('.sheet'); s.classList.toggle('narrow', narrow); s.classList.remove('dragover');
      w.hidden = false; w.classList.remove('closing'); this.onClose = onClose;
      s.style.animation = 'none'; void s.offsetWidth; s.style.animation = '';
      setTimeout(() => w.querySelector('[data-close].btn')?.focus({ preventScroll: true }), 60);
    },
    close() {
      const w = $('#sheet'); if (w.hidden || w.classList.contains('closing')) return;
      w.classList.add('closing');
      const f = this.onClose; this.onClose = null;
      setTimeout(() => { w.hidden = true; w.classList.remove('closing'); $('#sheet-body').replaceChildren(); f?.(); }, reduced ? 0 : 280);
    },
    get isOpen() { return !$('#sheet').hidden; },
    title(t) { $('#sheet-title').textContent = t; },
  };

  /* ── navigation: one world, the camera flies between rooms ── */
  const UI = { view: null, room: null, filter: 'all', color: null, seen: new Set(), trayFilter: 'all' };
  const ROOM_VIEW = { tops: 'closet', bottoms: 'closet', dresses: 'closet', outerwear: 'closet', shoes: 'closet', bags: 'closet', accessories: 'closet', closet: 'closet', wishlist: 'closet', studio: 'studio', pip: 'pip', scan: 'scan' };
  const ROOM_FILTER = { tops: 'top', bottoms: 'bottom', dresses: 'dress', outerwear: 'outerwear', shoes: 'shoes', bags: 'bag', accessories: 'accessory', closet: 'all', wishlist: 'wish' };
  const CAT_ROOM = { top: 'tops', bottom: 'bottoms', dress: 'dresses', outerwear: 'outerwear', shoes: 'shoes', bag: 'bags', accessory: 'accessories' };
  const ROOM_COLOR = { tops: '--pink', bottoms: '--cobalt', dresses: '--tang', outerwear: '--mint', shoes: '--coral', bags: '--sky', accessories: '--gold', closet: '--pink', wishlist: '--lilac', studio: '--mat', pip: '--lemon', scan: '--pink' };
  const nav = (key) => World.go(key);

  function showView(key) {
    const view = ROOM_VIEW[key]; UI.room = key; UI.view = view;
    if (ROOM_FILTER[key]) { UI.filter = ROOM_FILTER[key]; UI.color = null; }
    $$('.view').forEach((v) => { v.hidden = v.id !== 'view-' + view; });
    const v = $('#view-' + view); v.style.setProperty('--room', `var(${ROOM_COLOR[key]})`);
    v.classList.remove('enter'); void v.offsetWidth; v.classList.add('enter'); v.scrollTop = 0;
    if (view === 'closet') renderCloset();
    if (view === 'scan') renderScanRoom();
    $$('.letter', v).forEach((l) => { l.style.animation = 'none'; void l.offsetWidth; l.style.animation = ''; });
    try { if (location.hash !== '#' + key) history.replaceState(null, '', '#' + key); } catch { /* sandboxed */ }
    if (view === 'studio') requestAnimationFrame(() => { Board.measure(); Board.mountAll(true); });
  }
  function updateNav(target) {
    const at = target || (World.mode === 'room' ? World.current : 'map');
    const group = ROOM_VIEW[at] === 'closet' ? 'closet' : at;
    $$('[data-nav]').forEach((b) => { if (b.classList.contains('btn')) return; if (b.dataset.nav === group) b.setAttribute('aria-current', 'page'); else b.removeAttribute('aria-current'); });
    const def = World.DEF[at];
    $('#hud-title').textContent = def ? def.label : 'Closet Pop';
    $('#hud-sub').textContent = def ? 'Back to the map' : 'Tap a room to zoom in';
    if (!def) { try { if (location.hash && location.hash !== '#map') history.replaceState(null, '', '#map'); } catch { /* sandboxed */ } }
  }

  /* ───────────── CLOSET ───────────── */
  function renderCloset() {
    const items = allItems();
    const owned = items.filter((i) => i.owned !== false), wish = items.filter((i) => i.owned === false);
    const roomKey = ROOM_VIEW[UI.room] === 'closet' ? UI.room : 'closet';
    const label = World.DEF[roomKey].label;
    const t = $('#closet-title'); if (t.dataset.letters !== label) { t.dataset.letters = label; lettered(t); }
    let list = items;
    if (UI.filter === 'wish') list = list.filter((i) => i.owned === false);
    else if (UI.filter !== 'all') list = list.filter((i) => i.category === UI.filter);
    const pal = Color.closetPalette(list.length ? list : items);
    if (roomKey !== 'closet') {
      $('#closet-stats').textContent = `${list.length} ${list.length === 1 ? 'piece' : 'pieces'} in ${label.toLowerCase()} · ${pal.length} colour${pal.length === 1 ? '' : 's'}`;
    } else $('#closet-stats').textContent = Store.ready
      ? `${owned.length} piece${owned.length === 1 ? '' : 's'} · ${pal.length} colour${pal.length === 1 ? '' : 's'}${wish.length ? ` · ${wish.length} on the wishlist` : ''}`
      : 'Opening your closet…';
    $('#closet-eyebrow').textContent = Store.mode === 'cloud' ? 'Your wardrobe · saved to your Claude account' : Store.mode === 'local' ? 'Your wardrobe · saved in this browser' : 'Your wardrobe';

    const ban = $('#samples-banner'); ban.replaceChildren();
    if (samplesOn()) ban.append(h('div', { class: 'banner' }, h('p', null, h('b', null, 'These are sample pieces'), ' so you can play right away. Scan your own clothes and they will show up here.'), h('button', { class: 'btn btn-sm', onclick: () => { prefs.set('samples', false); renderAll(); } }, 'Hide samples')));
    else if (Store.ready && !Store.items.length) ban.append(h('div', { class: 'banner' }, h('p', null, h('b', null, 'Your closet is empty.'), ' Scan your first piece, or bring back the samples to play.'), h('button', { class: 'btn btn-sm', onclick: () => { prefs.set('samples', true); renderAll(); } }, 'Show samples')));

    $('#palette-row').hidden = !pal.length;
    $('#palette-row .eyebrow').textContent = roomKey === 'closet' ? 'Closet colours' : `${label} colours`;
    $('#palette-bar').replaceChildren(...pal.map((p) => h('button', { style: `background:${p.hex};flex-grow:${p.w.toFixed(2)}`, title: Color.cap(p.name), 'aria-label': `Show ${p.name} pieces`, onclick: () => { UI.color = UI.color === p.name ? null : p.name; renderCloset(); } })));

    const counts = {}; items.forEach((i) => { counts[i.category] = (counts[i.category] || 0) + 1; });
    const ROOM_OF_FILTER = { all: 'closet', wish: 'wishlist', ...CAT_ROOM };
    const chip = (key, label, n) => h('button', { class: 'chip', 'aria-pressed': String(UI.filter === key), onclick: () => { if (UI.filter !== key) nav(ROOM_OF_FILTER[key]); } }, label, n != null ? h('span', { class: 'n' }, n) : null);
    const colourChip = UI.color ? h('button', { class: 'chip', 'aria-pressed': 'true', 'aria-label': 'Clear colour filter', onclick: () => { UI.color = null; renderCloset(); } }, h('span', { class: 'sw', style: `background:${pal.find((p) => p.name === UI.color)?.hex || '#ccc'}` }), Color.cap(UI.color), icon('x')) : null;
    $('#closet-filters').replaceChildren(colourChip, chip('all', 'All', items.length), ...CATS.map((c) => chip(c, CAT_PLURAL[c], counts[c] || 0)), chip('wish', 'Wishlist', wish.length));

    if (UI.color) list = list.filter((i) => (i.colors || []).slice(0, 2).some((c) => (c.name || Color.nameOf(c.hex).name) === UI.color));
    const add = h('button', { class: 'add-card', onclick: () => { Scan.owned = UI.filter !== 'wish'; nav('scan'); } }, h('span', { class: 'plus' }, icon('scan')), UI.filter === 'wish' ? 'Scan a wishlist piece' : CAT_LABEL[UI.filter] ? `Scan a ${CAT_LABEL[UI.filter].toLowerCase()}` : 'Scan a piece');
    if (UI.seen.has('__add')) add.style.animation = 'none'; UI.seen.add('__add');
    $('#closet-grid').replaceChildren(add, ...list.map((it, i) => pieceCard(it, i + 1)), list.length ? null : h('div', { class: 'empty' }, 'Nothing here yet.'));
  }

  function dots(it) { return h('span', { class: 'dots' }, (it.colors || []).slice(0, 3).map((c) => h('i', { style: `background:${c.hex}` }))); }

  function pieceCard(it, i) {
    const seen = UI.seen.has(it.id); UI.seen.add(it.id);
    const card = h('button', { class: 'piece-card' + (it.owned === false ? ' wish' : ''), style: `--tint:${tintOf(it)};--i:${i}`, 'aria-label': `${it.name}, ${CAT_LABEL[it.category] || 'piece'}`, onclick: () => openItem(it.id) },
      h('div', { class: 'stagebox' },
        h('span', { class: 'hangtag' }, CAT_LABEL[it.category] || 'Piece'),
        it.sample ? h('span', { class: 'badge' }, 'Sample') : it.owned === false ? h('span', { class: 'badge wish' }, 'Wishlist') : null,
        h('img', { src: Store.imgSrc(it), alt: '', loading: 'lazy', decoding: 'async' })),
      h('div', { class: 'meta' }, h('div', { class: 'name' }, it.name || 'Untitled'), h('div', { class: 'sub' }, dots(it), h('span', null, it.colors?.[0]?.name || ''))));
    if (seen || reduced) card.style.animation = 'none';
    else card.addEventListener('animationend', () => { card.style.animation = 'none'; }, { once: true });
    card.addEventListener('pointermove', (e) => {
      if (e.pointerType !== 'mouse' || card.style.animation !== 'none') return;
      const r = card.getBoundingClientRect(); const dx = (e.clientX - r.left) / r.width - 0.5, dy = (e.clientY - r.top) / r.height - 0.5;
      card.style.transform = `perspective(700px) rotateX(${(-dy * 10).toFixed(2)}deg) rotateY(${(dx * 12).toFixed(2)}deg) translateY(-4px)`;
    });
    card.addEventListener('pointerleave', () => { card.style.transform = ''; });
    return card;
  }

  /* item detail */
  function openItem(id) {
    const it = byId(id); if (!it) return;
    const editable = !it.sample;
    const nameIn = h('input', { class: 'input', id: 'item-name', value: it.name || '', maxlength: '48', disabled: !editable, 'aria-label': 'Name' });
    nameIn.addEventListener('change', () => { const v = nameIn.value.trim(); if (v) { Store.updateItem(id, { name: v }); Sheet.title(v); } });
    const cats = h('div', { class: 'chips' }, CATS.map((c) => h('button', { class: 'chip', 'aria-pressed': String(it.category === c), disabled: !editable, onclick: (e) => { Store.updateItem(id, { category: c }); $$('.chip', cats).forEach((b) => b.setAttribute('aria-pressed', String(b === e.currentTarget))); } }, CAT_LABEL[c])));
    const ownT = h('div', { class: 'own-toggle' },
      h('button', { 'aria-pressed': String(it.owned !== false), disabled: !editable, onclick: () => { Store.updateItem(id, { owned: true }); openItem(id); } }, 'I own it'),
      h('button', { 'aria-pressed': String(it.owned === false), disabled: !editable, onclick: () => { Store.updateItem(id, { owned: false }); openItem(id); } }, 'Wishlist'));
    const facts = [it.type, it.material, it.fit, it.pattern && it.pattern !== 'solid' ? it.pattern : null, ...(it.style || [])].filter(Boolean);
    const meters = [it.formality != null ? `Dressiness ${it.formality}/5` : null, it.warmth != null ? `Warmth ${it.warmth}/5` : null].filter(Boolean).join(' · ');
    const del = h('div', { class: 'confirm-row' });
    const armDelete = () => del.replaceChildren(h('span', { style: 'font-weight:600' }, 'Delete this piece?'), h('button', { class: 'btn btn-sm btn-pink', onclick: async () => { Sheet.close(); await Store.deleteItem(id); toast('Deleted'); Board.pruneMissing(); } }, 'Delete'), h('button', { class: 'btn btn-sm btn-plain', onclick: () => resetDelete() }, 'Keep it'));
    const resetDelete = () => del.replaceChildren(h('button', { class: 'btn btn-sm btn-plain btn-danger', onclick: armDelete }, icon('trash'), 'Delete'));
    if (editable) resetDelete();
    const reread = editable && Pip.state === 'on' ? h('button', { class: 'btn btn-sm', onclick: (e) => rereadItem(it, e.currentTarget) }, icon('refresh'), 'Re-read with Pip') : null;

    const body = h('div', { class: 'detail-grid' },
      h('div', { class: 'detail-stage', style: `--tint:${tintOf(it)}` }, h('img', { src: Store.imgSrc(it), alt: it.name })),
      h('div', { class: 'details' },
        h('div', { class: 'field' }, h('label', { for: 'item-name' }, 'Name'), nameIn),
        h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Category'), cats),
        h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Status'), ownT),
        h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Colours'), h('div', { class: 'swatches' }, (it.colors || []).map((c) => h('span', { class: 'swatch' }, h('i', { style: `background:${c.hex}` }), Color.cap(c.name || Color.nameOf(c.hex).name), h('small', null, c.hex))))),
        (it.notes || facts.length) ? h('div', { class: 'pip-note' }, pipEl(), h('div', null, it.notes ? h('p', null, it.notes) : null, meters ? h('p', { class: 'muted', style: 'font-size:13px;margin-top:4px' }, meters) : null, facts.length ? h('div', { class: 'tagline', style: 'margin-top:8px' }, facts.slice(0, 7).map((f) => h('span', null, String(f)))) : null)) : null,
        h('div', { class: 'head-actions' },
          h('button', { class: 'btn btn-pink', onclick: () => { Sheet.close(); Brief.must = id; Brief.wishlist = Brief.wishlist || it.owned === false; nav('pip').then(() => { renderBrief(); runStyle(); }); } }, icon('spark'), 'Style this'),
          h('button', { class: 'btn btn-cobalt', onclick: () => { Sheet.close(); Board.addAuto(id); nav('studio'); } }, icon('board'), 'Put on board'),
          it.owned === false ? h('button', { class: 'btn btn-lemon', onclick: () => { Sheet.close(); Buy.id = id; nav('pip').then(() => { renderBuy(); runBuy(); }); } }, 'Should I buy it?') : null),
        h('div', { class: 'confirm-row' }, reread, del),
        it.sample ? h('p', { class: 'muted', style: 'margin:0;font-size:13.5px' }, 'Sample piece. Hide the samples once you have scanned a few of your own.') : null));
    Sheet.open(it.name || 'Piece', body);
  }

  async function rereadItem(it, btn) {
    btn.disabled = true; btn.replaceChildren(h('span', { class: 'typing' }, h('i'), h('i'), h('i')), 'Pip is looking');
    try {
      const im = await Pip.loadImg(Store.imgSrc(it));
      const c = document.createElement('canvas'); c.width = im.naturalWidth; c.height = im.naturalHeight; c.getContext('2d').drawImage(im, 0, 0);
      const t = await Pip.tag(c, it.colors || []);
      await Store.updateItem(it.id, tagPatch(t, it.colors || [], true));
      toast('Pip updated the details'); openItem(it.id);
    } catch (e) { toast(Pip.explain(e).msg); btn.disabled = false; btn.replaceChildren(icon('refresh'), 'Re-read with Pip'); }
  }

  /* merge Pip's reading with measured colours */
  function namedPalette(measured, t) {
    const pc = (t?.colors || []).filter((c) => /^#[0-9a-f]{6}$/i.test(c?.hex || ''));
    return measured.map((m) => {
      let best = null, bd = 1e9;
      for (const c of pc) { const a = Color.lch(m.hex), b = Color.lch(c.hex); const d = Math.hypot(a.L - b.L, (a.C - b.C) * 0.6, Math.min(Math.abs(a.H - b.H), 360 - Math.abs(a.H - b.H)) * (Math.min(a.C, b.C) / 50)); if (d < bd) { bd = d; best = c; } }
      return best && bd < 30 ? { ...m, name: String(best.name).toLowerCase().slice(0, 24) } : m;
    });
  }
  function tagPatch(t, measured, keepName = false) {
    const n = (v, d) => (Number.isFinite(Number(v)) ? clamp(Math.round(Number(v)), 0, 5) : d);
    const cat = CATS.includes(t?.category) ? t.category : undefined;
    const p = {
      type: String(t?.type || '').slice(0, 40), pattern: String(t?.pattern || '').slice(0, 30), material: String(t?.material || '').slice(0, 40),
      fit: String(t?.fit || '').slice(0, 30), style: Array.isArray(t?.style) ? t.style.slice(0, 5).map((s) => String(s).toLowerCase().slice(0, 20)) : [],
      formality: n(t?.formality, 2), warmth: n(t?.warmth, 2), seasons: Array.isArray(t?.seasons) ? t.seasons.slice(0, 4).map(String) : [],
      undertone: String(t?.undertone || ''), notes: String(t?.notes || '').slice(0, 280), colors: namedPalette(measured, t),
    };
    if (cat) p.category = cat;
    if (!keepName && t?.name) p.name = String(t.name).slice(0, 48);
    return p;
  }

  /* ───────────── SCAN ───────────── */
  const Scan = { owned: true, src: null, res: null, mask: null, mg: null, tmp: null, disp: null, undo: [], tool: 'erase', size: 28, k: 0.6, tagged: null, tagging: false, name: '', userName: false, cat: null, userCat: false, palette: [], ctl: null, run: 0, refs: null, busy: false };

  function openScan(owned = true) {
    Scan.owned = owned;
    Sheet.open('Scan a piece', scanPick(), { onClose: () => { Scan.ctl?.abort(); Scan.run++; Scan.refs = null; } });
    BG.warmup();
  }

  function scanPick() {
    const hint = h('span', { class: 'muted', style: 'font-size:14px' });
    const tog = h('div', { class: 'own-toggle', role: 'group', 'aria-label': 'Ownership' },
      h('button', { onclick: () => { Scan.owned = true; sync(); } }, 'I own it'),
      h('button', { onclick: () => { Scan.owned = false; sync(); } }, 'Just trying it on'));
    function sync() {
      tog.children[0].setAttribute('aria-pressed', String(Scan.owned)); tog.children[1].setAttribute('aria-pressed', String(!Scan.owned));
      hint.textContent = Scan.owned ? 'It goes straight into your closet.' : 'It goes on your wishlist, so you can see how it works with your clothes before you buy.';
    }
    sync();
    const src = (cls, ic, title, sub, fn) => h('button', { class: 'source ' + cls, onclick: fn }, h('span', { class: 'ico' }, icon(ic)), h('span', { class: 'txt' }, h('b', null, title), h('span', null, sub)));
    const tip = (t) => h('span', null, icon('check'), t);
    return h('div', { style: 'display:flex;flex-direction:column;gap:18px' },
      h('div', { style: 'display:flex;gap:14px;align-items:center;flex-wrap:wrap' }, tog, hint),
      h('div', { class: 'source-grid' },
        src('s1', 'camera', 'Take a photo', 'Lay it flat on a plain surface', () => $('#file-camera').click()),
        src('s2', 'image', 'Upload a photo', 'From your camera roll or files', () => $('#file-upload').click()),
        src('s3', 'phone', 'Add a screenshot', 'From any shop or app. Paste with Ctrl/⌘ + V, or pick it', () => $('#file-upload').click())),
      h('div', { class: 'tips' }, tip('Good light, soft shadows'), tip('The whole piece in frame'), tip('Plain backgrounds cut sharpest')),
      h('div', { class: 'dropzone-note' }, 'You can also drop an image anywhere on this window.'));
  }

  async function decodeToCanvas(file, max) {
    let bmp;
    try { bmp = await createImageBitmap(file, { imageOrientation: 'from-image' }); }
    catch { bmp = await new Promise((res, rej) => { const u = URL.createObjectURL(file); const im = new Image(); im.onload = () => { res(im); setTimeout(() => URL.revokeObjectURL(u), 1000); }; im.onerror = rej; im.src = u; }); }
    const w = bmp.naturalWidth || bmp.width, hh = bmp.naturalHeight || bmp.height; const s = Math.min(1, max / Math.max(w, hh));
    const c = document.createElement('canvas'); c.width = Math.max(1, Math.round(w * s)); c.height = Math.max(1, Math.round(hh * s));
    c.getContext('2d', { willReadFrequently: true }).drawImage(bmp, 0, 0, c.width, c.height);
    return c;
  }

  async function startScan(file) {
    if (!file || !/^image\//.test(file.type || 'image/')) { toast('That file is not an image.'); return; }
    if (!Sheet.isOpen || !$('.source-grid, .scanbox', $('#sheet-body'))) openScan(Scan.owned ?? true);
    Scan.ctl?.abort(); const ctl = Scan.ctl = new AbortController(); const run = ++Scan.run;
    Object.assign(Scan, { res: null, tagged: null, tagging: false, name: '', userName: false, cat: null, userCat: false, undo: [], palette: [], refs: null, tool: 'erase' });
    let src;
    try { src = await decodeToCanvas(file, 1400); } catch { toast('Could not open that image. Try a JPG or PNG.'); return; }
    if (run !== Scan.run) return;
    Scan.src = src; Sheet.title('Scanning');
    const cutC = h('canvas', { width: src.width, height: src.height, 'aria-hidden': 'true' });
    const orig = h('canvas', { class: 'orig', width: src.width, height: src.height, 'aria-hidden': 'true' }); orig.getContext('2d').drawImage(src, 0, 0);
    const label = h('div', { class: 'stage-label', role: 'status' }, h('span', null, 'Finding the edges'), h('small', null, 'Everything happens on your device'));
    const ar = src.width / src.height;
    const box = h('div', { class: 'scanbox', style: `aspect-ratio:${src.width}/${src.height};width:min(100%, calc(min(56vh, 540px) * ${ar.toFixed(4)}))` },
      cutC, orig, h('div', { class: 'gridfx' }), h('div', { class: 'laser' }), ...['tl', 'tr', 'bl', 'br'].map((c) => h('i', { class: 'corner ' + c })));
    $('#sheet-body').replaceChildren(h('div', null, box, label));
    const stage = (s) => { label.firstChild.textContent = s; };
    let res;
    try { [res] = await Promise.all([BG.cut(src, 'auto', stage), wait(reduced ? 0 : 1500)]); }
    catch (e) { console.error(e); toast('The cut-out failed. Try another photo.'); return; }
    if (ctl.signal.aborted || run !== Scan.run) return;
    Scan.res = res; Scan.k = res.method === 'smart' ? 0.6 : 0.5;
    buildMask(res.alpha); renderCut(cutC);
    stage('Lifted off!'); label.lastChild.textContent = res.method === 'smart' ? 'Smart cut' : 'Clean-backdrop cut';
    box.classList.add('done');
    const [cx, cy] = centerOf(box); confetti(cx, cy, 34);
    Scan.palette = Color.extract(finalCut(420));
    startTagging(run);
    await wait(reduced ? 0 : 1000);
    if (ctl.signal.aborted || run !== Scan.run) return;
    showEditor();
  }

  function buildMask(alpha) {
    const { width: W, height: H } = Scan.src;
    const m = Scan.mask || document.createElement('canvas'); m.width = W; m.height = H; Scan.mask = m;
    Scan.mg = m.getContext('2d', { willReadFrequently: true });
    const id = Scan.mg.createImageData(W, H);
    for (let i = 0; i < alpha.length; i++) { const j = i * 4; id.data[j] = id.data[j + 1] = id.data[j + 2] = 255; id.data[j + 3] = alpha[i]; }
    Scan.mg.putImageData(id, 0, 0);
    if (!Scan.tmp) Scan.tmp = document.createElement('canvas');
    Scan.tmp.width = W; Scan.tmp.height = H;
  }
  function composeTmp() {
    const { src, mask, tmp } = Scan; const g = tmp.getContext('2d');
    g.globalCompositeOperation = 'copy'; g.drawImage(src, 0, 0);
    g.globalCompositeOperation = 'destination-in'; g.drawImage(mask, 0, 0);
    g.globalCompositeOperation = 'source-over';
  }
  function renderCut(target, ghost = false) {
    composeTmp();
    const g = target.getContext('2d'); g.clearRect(0, 0, target.width, target.height);
    if (ghost) { g.globalAlpha = 0.28; g.drawImage(Scan.src, 0, 0); g.globalAlpha = 1; }
    g.drawImage(Scan.tmp, 0, 0);
  }
  function finalCut(max = 720) {
    composeTmp();
    const { src, tmp } = Scan; const W = src.width, H = src.height;
    const d = Scan.mg.getImageData(0, 0, W, H).data; let x0 = W, y0 = H, x1 = -1, y1 = -1;
    for (let y = 0; y < H; y += 2) for (let x = 0; x < W; x += 2) if (d[(y * W + x) * 4 + 3] > 16) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
    if (x1 < 0) { x0 = 0; y0 = 0; x1 = W - 1; y1 = H - 1; }
    const pad = Math.round(Math.max(x1 - x0, y1 - y0) * 0.03) + 2;
    x0 = Math.max(0, x0 - pad); y0 = Math.max(0, y0 - pad); x1 = Math.min(W - 1, x1 + pad); y1 = Math.min(H - 1, y1 + pad);
    const cw = x1 - x0 + 1, ch = y1 - y0 + 1; const s = Math.min(1, max / Math.max(cw, ch));
    const out = document.createElement('canvas'); out.width = Math.max(1, Math.round(cw * s)); out.height = Math.max(1, Math.round(ch * s));
    const og = out.getContext('2d', { willReadFrequently: true }); og.imageSmoothingQuality = 'high';
    og.drawImage(tmp, x0, y0, cw, ch, 0, 0, out.width, out.height);
    return out;
  }

  async function startTagging(run) {
    Scan.tagged = null;
    if (Pip.state !== 'on') { Scan.tagging = false; updateDetails(); return; }
    Scan.tagging = true; updateDetails();
    try {
      const t = await Pip.tag(finalCut(640), Scan.palette);
      if (run !== Scan.run) return;
      Scan.tagged = t;
      if (!Scan.userName && t?.name) Scan.name = String(t.name).slice(0, 48);
      if (!Scan.userCat && CATS.includes(t?.category)) Scan.cat = t.category;
    } catch (e) { if (run !== Scan.run) return; const x = Pip.explain(e); if (x.msg) toast(x.msg); }
    Scan.tagging = false; updateDetails(true);
  }

  function showEditor() {
    Sheet.title(Scan.owned ? 'Touch it up' : 'Your wishlist piece');
    const { src } = Scan;
    const disp = Scan.disp = h('canvas', { width: src.width, height: src.height, 'aria-label': 'Cut-out preview. Draw on it to erase or restore.' });
    const ring = h('div', { class: 'cursor-ring' });
    const box = h('div', { class: 'scanbox' }, disp, ring);
    const toolBtn = (key, ic, label) => h('button', { 'aria-pressed': String(Scan.tool === key), onclick: () => { Scan.tool = key; $$('button', tools).forEach((b, i) => b.setAttribute('aria-pressed', String(['erase', 'restore', 'wand'][i] === key))); redraw(); hint.textContent = HINTS[key]; } }, icon(ic), label);
    const HINTS = { erase: 'Paint over leftover background to remove it.', restore: 'Paint over the faded parts to bring them back.', wand: 'Tap a background colour to remove that whole patch.' };
    const tools = h('div', { class: 'seg', role: 'group', 'aria-label': 'Touch-up tool' }, toolBtn('erase', 'eraser', 'Erase'), toolBtn('restore', 'brush', 'Restore'), toolBtn('wand', 'wand', 'Magic wand'));
    const undoBtn = h('button', { class: 'btn btn-sm btn-icon', 'aria-label': 'Undo', onclick: undo }, icon('undo'));
    const size = h('input', { type: 'range', min: '6', max: '90', value: String(Scan.size), id: 'brush-size', 'aria-label': 'Brush size' });
    size.addEventListener('input', () => { Scan.size = Number(size.value); });
    const methodSeg = h('div', { class: 'seg', role: 'group', 'aria-label': 'Cut method' },
      h('button', { 'aria-pressed': String(Scan.res.method === 'smart'), onclick: () => setMethod('smart') }, 'Smart cut'),
      h('button', { 'aria-pressed': String(Scan.res.method === 'solid'), onclick: () => setMethod('solid') }, 'Clean backdrop'));
    const sens = h('input', { type: 'range', min: '0', max: '1', step: '0.02', value: String(Scan.k), id: 'cut-sens', 'aria-label': 'Cut tightness' });
    let st = 0; sens.addEventListener('input', () => { clearTimeout(st); st = setTimeout(() => { pushUndo(); Scan.k = Number(sens.value); buildMask(BG.recut(Scan.src, Scan.res, Scan.k)); redraw(); schedulePalette(); }, 110); });
    const hint = h('p', { class: 'muted', style: 'margin:0;font-size:13.5px' }, HINTS.erase);
    Scan.refs = { methodSeg, sens };

    const details = buildDetails();
    $('#sheet-body').replaceChildren(h('div', { class: 'edit-grid' },
      h('div', { class: 'editor' }, box,
        h('div', { class: 'toolrow' }, tools, undoBtn),
        h('div', { class: 'toolrow' }, h('label', { class: 'range', for: 'brush-size' }, 'Brush', size)),
        h('div', { class: 'toolrow' }, methodSeg, h('label', { class: 'range', for: 'cut-sens' }, 'Tight', sens, 'Loose')),
        hint),
      details));
    redraw();

    let drawing = false, last = null, raf = 0;
    const toC = (e) => { const r = disp.getBoundingClientRect(); return { x: (e.clientX - r.left) * disp.width / r.width, y: (e.clientY - r.top) * disp.height / r.height }; };
    function redrawSoon() { if (!raf) raf = requestAnimationFrame(() => { raf = 0; redraw(); }); }
    function stroke(a, b) {
      const g = Scan.mg; const r = Scan.size * (disp.width / disp.getBoundingClientRect().width) / 2;
      g.save(); g.globalCompositeOperation = Scan.tool === 'erase' ? 'destination-out' : 'source-over';
      g.strokeStyle = '#fff'; g.lineWidth = r * 2; g.lineCap = 'round'; g.lineJoin = 'round';
      g.beginPath(); g.moveTo(a.x, a.y); g.lineTo(b.x + 0.01, b.y); g.stroke(); g.restore();
      redrawSoon();
    }
    disp.addEventListener('pointerdown', (e) => {
      e.preventDefault(); const p = toC(e); pushUndo();
      if (Scan.tool === 'wand') {
        const W = src.width, H = src.height; const id = Scan.mg.getImageData(0, 0, W, H); const a = new Uint8Array(W * H);
        for (let i = 0; i < a.length; i++) a[i] = id.data[i * 4 + 3];
        const n = BG.wand(src, a, clamp(p.x, 0, W - 1), clamp(p.y, 0, H - 1), 18);
        for (let i = 0; i < a.length; i++) id.data[i * 4 + 3] = a[i];
        Scan.mg.putImageData(id, 0, 0); redraw(); schedulePalette();
        if (n < 40) toast('Tap right on the background colour you want gone.');
        return;
      }
      disp.setPointerCapture(e.pointerId); drawing = true; last = p; stroke(p, p);
    });
    disp.addEventListener('pointermove', (e) => {
      const r = box.getBoundingClientRect();
      if (Scan.tool !== 'wand' && e.pointerType === 'mouse') { ring.style.display = 'block'; ring.style.left = (e.clientX - r.left) + 'px'; ring.style.top = (e.clientY - r.top) + 'px'; ring.style.width = ring.style.height = Scan.size + 'px'; }
      if (!drawing) return; const p = toC(e); stroke(last, p); last = p;
    });
    const end = () => { if (drawing) { drawing = false; schedulePalette(); } };
    disp.addEventListener('pointerup', end); disp.addEventListener('pointercancel', end);
    disp.addEventListener('pointerleave', () => { ring.style.display = 'none'; });
  }
  function redraw() { if (Scan.disp) renderCut(Scan.disp, Scan.tool === 'restore'); }
  function pushUndo() { if (!Scan.mg) return; Scan.undo.push(Scan.mg.getImageData(0, 0, Scan.src.width, Scan.src.height)); if (Scan.undo.length > 10) Scan.undo.shift(); }
  function undo() { const s = Scan.undo.pop(); if (!s) { toast('Nothing to undo'); return; } Scan.mg.putImageData(s, 0, 0); redraw(); schedulePalette(); }
  let palT = 0;
  function schedulePalette() { clearTimeout(palT); palT = setTimeout(() => { Scan.palette = Color.extract(finalCut(420)); updateDetails(); }, 450); }

  async function setMethod(m) {
    if (Scan.busy) return; Scan.busy = true; pushUndo();
    const { methodSeg, sens } = Scan.refs || {};
    try {
      const res = await BG.cut(Scan.src, m === 'smart' ? 'smart' : 'solid');
      if (m === 'smart' && res.method !== 'smart') toast('Smart cut is not available on this device, so I used the clean-backdrop cut.');
      Scan.res = res; Scan.k = res.method === 'smart' ? 0.6 : 0.5;
      buildMask(res.alpha); redraw(); schedulePalette();
      if (methodSeg) { methodSeg.children[0].setAttribute('aria-pressed', String(res.method === 'smart')); methodSeg.children[1].setAttribute('aria-pressed', String(res.method === 'solid')); }
      if (sens) sens.value = String(Scan.k);
    } finally { Scan.busy = false; }
  }

  function buildDetails() {
    const note = h('div');
    const nameIn = h('input', { class: 'input', id: 'scan-name', maxlength: '48', placeholder: 'e.g. Cream cable knit', value: Scan.name });
    nameIn.addEventListener('input', () => { Scan.name = nameIn.value; Scan.userName = true; });
    const cats = h('div', { class: 'chips' }, CATS.map((c) => h('button', { class: 'chip', 'data-cat': c, onclick: () => { Scan.cat = c; Scan.userCat = true; updateDetails(); } }, CAT_LABEL[c])));
    const sw = h('div', { class: 'swatches' });
    const ownT = h('div', { class: 'own-toggle' },
      h('button', { onclick: () => { Scan.owned = true; updateDetails(); } }, 'I own it'),
      h('button', { onclick: () => { Scan.owned = false; updateDetails(); } }, 'Wishlist'));
    const save = h('button', { class: 'btn btn-pink btn-big', onclick: (e) => saveScan(e.currentTarget) });
    const again = h('button', { class: 'btn btn-plain', onclick: () => { Scan.run++; Sheet.open('Scan a piece', scanPick(), { onClose: () => { Scan.ctl?.abort(); Scan.run++; } }); } }, 'Use another photo');
    const catHint = h('span', { class: 'muted', style: 'font-size:13px' });
    Scan.refs = { ...(Scan.refs || {}), note, nameIn, cats, sw, ownT, save, catHint };
    updateDetails();
    return h('div', { class: 'details', id: 'scan-details' }, note,
      h('div', { class: 'field' }, h('label', { for: 'scan-name' }, 'Name'), nameIn),
      h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Category'), cats, catHint),
      h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Colours'), sw),
      h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Status'), ownT),
      h('div', { class: 'head-actions' }, save, again));
  }

  function updateDetails(fromTag = false) {
    const r = Scan.refs; if (!r?.note) return;
    const t = Scan.tagged;
    if (Scan.tagging) r.note.replaceChildren(h('div', { class: 'pip-note' }, pipEl(), h('p', null, h('b', null, 'Pip is looking at it '), h('span', { class: 'typing' }, h('i'), h('i'), h('i')), h('br'), h('span', { class: 'muted' }, 'Naming it, reading the fabric and the colours.'))));
    else if (t) r.note.replaceChildren(h('div', { class: 'pip-note' }, pipEl(), h('div', null, t.notes ? h('p', null, String(t.notes)) : null, h('div', { class: 'tagline', style: 'margin-top:6px' }, [t.type, t.material, t.fit, t.pattern && t.pattern !== 'solid' ? t.pattern : null, ...(Array.isArray(t.style) ? t.style : [])].filter(Boolean).slice(0, 7).map((x) => h('span', null, String(x)))))));
    else if (Pip.state !== 'on') r.note.replaceChildren(h('div', { class: 'pip-note' }, pipEl(), h('p', null, 'Give it a name and a category. ', h('span', { class: 'muted' }, Pip.offlineWhy))));
    else r.note.replaceChildren();
    r.nameIn.placeholder = Scan.tagging ? 'Pip is naming it…' : 'e.g. Cream cable knit';
    r.nameIn.classList.toggle('shimmer', Scan.tagging && !Scan.name);
    if (fromTag && !Scan.userName) r.nameIn.value = Scan.name;
    $$('.chip', r.cats).forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.cat === Scan.cat)));
    r.catHint.textContent = Scan.cat ? '' : Scan.tagging ? 'Pip will pick one in a moment.' : 'Pick one so Pip knows how to style it.';
    const pal = namedPalette(Scan.palette, t);
    r.sw.replaceChildren(...(pal.length ? pal.map((c) => h('span', { class: 'swatch' }, h('i', { style: `background:${c.hex}` }), Color.cap(c.name), h('small', null, Math.round(c.pct * 100) + '%'))) : [h('span', { class: 'muted' }, 'Reading colours…')]));
    r.ownT.children[0].setAttribute('aria-pressed', String(Scan.owned)); r.ownT.children[1].setAttribute('aria-pressed', String(!Scan.owned));
    r.save.disabled = !Scan.cat;
    r.save.replaceChildren(icon('check'), Scan.owned ? 'Add to closet' : 'Add to wishlist');
  }

  async function exportBlob(cv) {
    let c = cv;
    for (let i = 0; i < 6; i++) {
      let b = await new Promise((r) => c.toBlob(r, 'image/webp', 0.86));
      if (!b || b.type !== 'image/webp') b = await new Promise((r) => c.toBlob(r, 'image/png'));
      if (b && b.size < 230000) return b;
      const n = document.createElement('canvas'); n.width = Math.round(c.width * 0.8); n.height = Math.round(c.height * 0.8);
      n.getContext('2d').drawImage(c, 0, 0, n.width, n.height); c = n;
    }
    return new Promise((r) => c.toBlob(r, 'image/png'));
  }

  async function saveScan(btn) {
    if (!Scan.cat) { toast('Pick a category first.'); return; }
    btn.disabled = true; btn.replaceChildren('Saving…');
    try {
      const cut = finalCut(720); const blob = await exportBlob(cut);
      const measured = Color.extract(cut);
      const t = Scan.tagged || {};
      const [f, w] = DEF[Scan.cat];
      const patch = Scan.tagged ? tagPatch(t, measured, true) : { colors: measured, formality: f, warmth: w, style: [], notes: '' };
      const fallbackName = `${Color.cap(measured[0]?.name || 'new')} ${CAT_LABEL[Scan.cat].toLowerCase()}`;
      const item = { ...patch, name: (Scan.name || t.name || fallbackName).trim().slice(0, 48), category: Scan.cat, owned: Scan.owned, cut: Scan.res?.method || '' };
      if (item.formality == null) item.formality = f; if (item.warmth == null) item.warmth = w;
      const rec = await Store.saveItem(item, blob);
      const [cx, cy] = centerOf(btn); confetti(cx, cy, 40);
      toast(Scan.owned ? `${rec.name} is in your closet` : `${rec.name} is on your wishlist`);
      Sheet.close(); UI.color = null;
      const dest = rec.owned === false ? 'wishlist' : CAT_ROOM[rec.category] || 'closet';
      if (World.current === dest) renderCloset(); else nav(dest);
    } catch (e) {
      console.error(e);
      toast(e?.code === 'quota_exceeded' ? 'Your closet storage is full. Delete a few pieces and try again.' : 'Saving failed. Try again.');
      btn.disabled = false; btn.replaceChildren(icon('check'), Scan.owned ? 'Add to closet' : 'Add to wishlist');
    }
  }

  /* ───────────── STUDIO ───────────── */
  const SLOT_W = { top: 0.42, bottom: 0.36, dress: 0.44, outerwear: 0.44, shoes: 0.28, bag: 0.25, accessory: 0.17 };
  function flatLay(items) {
    const outer = items.some((i) => i.category === 'outerwear');
    const S = outer
      ? { outerwear: [0.30, 0.36, 0.44], top: [0.63, 0.27, 0.38], bottom: [0.61, 0.69, 0.34], dress: [0.63, 0.47, 0.40], shoes: [0.25, 0.84, 0.30], bag: [0.84, 0.58, 0.24], accessory: [0.85, 0.13, 0.17] }
      : { top: [0.40, 0.26, 0.44], bottom: [0.42, 0.69, 0.36], dress: [0.42, 0.47, 0.46], shoes: [0.80, 0.85, 0.28], bag: [0.81, 0.50, 0.25], accessory: [0.83, 0.13, 0.18], outerwear: [0.40, 0.40, 0.44] };
    const Z = { outerwear: 1, bottom: 2, top: 3, dress: 3, shoes: 4, bag: 5, accessory: 6 };
    const used = {};
    return items.map((it) => {
      const c = it.category in S ? it.category : 'accessory'; const [x, y, w] = S[c];
      const k = (used[c] = (used[c] || 0) + 1) - 1;
      return { id: it.id, x: x + k * 0.07, y: y + k * 0.05, w, z: Z[c] || 3, r: k * 5, flip: false };
    });
  }
  function miniLay(lay, cls = 'flatlay') {
    return h('div', { class: cls }, lay.map((l) => { const it = byId(l.id); if (!it) return null; return h('img', { src: Store.imgSrc(it), alt: it.name, loading: 'lazy', style: `left:${((l.x - l.w / 2) * 100).toFixed(2)}%;top:${(l.y * 100).toFixed(2)}%;width:${(l.w * 100).toFixed(2)}%;transform:translateY(-50%) rotate(${l.r || 0}deg)${l.flip ? ' scaleX(-1)' : ''};z-index:${l.z || 1}` }); }));
  }

  const BACKDROPS = [
    { key: 'mat', label: 'Cutting mat' }, { key: 'pink', label: 'Pink' }, { key: 'lemon', label: 'Lemon' }, { key: 'mint', label: 'Mint' },
    { key: 'cobalt', label: 'Cobalt' }, { key: 'lilac', label: 'Lilac' },
  ];

  const Board = {
    pieces: [], backdrop: 'mat', sel: null, el: null, layer: null, W: 1, H: 1.25, meUrl: null, handle: null, tools: null, empty: null, back: null,
    init() {
      const el = this.el = $('#board');
      this.back = h('div', { class: 'backdrop mat' }); this.layer = h('div', { style: 'position:absolute;inset:0' });
      this.empty = h('div', { class: 'board-empty' }, h('div', null, h('b', null, 'Drop pieces here'), h('span', null, 'Drag from your pieces, or tap one to add it.')));
      this.handle = h('div', { class: 'handle', hidden: true, 'aria-hidden': 'true' }, icon('resize'));
      this.tools = h('div', { class: 'float-tools', hidden: true },
        h('button', { 'aria-label': 'Bring forward', title: 'Bring forward', onclick: () => this.layerBy(1) }, icon('up')),
        h('button', { 'aria-label': 'Send back', title: 'Send back', onclick: () => this.layerBy(-1) }, icon('down')),
        h('button', { 'aria-label': 'Flip', title: 'Flip', onclick: () => { if (this.sel) { this.sel.flip = !this.sel.flip; this.layout(this.sel); this.save(); } } }, icon('flip')),
        h('button', { 'aria-label': 'Duplicate', title: 'Duplicate', onclick: () => this.dup() }, icon('copy')),
        h('button', { 'aria-label': 'Remove from board', title: 'Remove', onclick: () => this.remove(this.sel) }, icon('trash')));
      el.append(this.back, this.layer, this.empty, this.handle, this.tools);
      const saved = prefs.get('board', null);
      if (saved) { this.pieces = (saved.pieces || []).map((p) => ({ ...p, uid: p.uid || Store.newId() })); this.backdrop = saved.backdrop || 'mat'; }
      else this.seed();
      if (this.backdrop === 'me') this.backdrop = 'mat';
      new ResizeObserver(() => { this.measure(); this.pieces.forEach((p) => this.layout(p)); this.placeSel(); }).observe(el);
      this.bind(); this.renderBackdrop();
    },
    seed() {
      const res = Pip.localOutfits(allItems(), { occasion: 'Everyday', weather: 'Mild', vibe: '', wishlist: false });
      const o = res.outfits[0];
      this.pieces = o ? flatLay(o.items.map(byId).filter(Boolean)).map((l) => ({ ...l, uid: Store.newId(), ar: 1.2 })) : [];
    },
    measure() { this.W = this.el.offsetWidth || 1; this.H = this.el.offsetHeight || 1.25; },
    save() { prefs.set('board', { pieces: this.pieces.map(({ uid, id, x, y, w, r, z, flip, ar }) => ({ uid, id, x, y, w, r, z, flip, ar })), backdrop: this.backdrop === 'me' ? 'mat' : this.backdrop }); },
    mountAll(anim = false) {
      this.layer.replaceChildren(); this.pruneMissing(false);
      this.pieces.forEach((p, i) => this.mount(p, anim ? i * 70 : -1));
      this.updateEmpty(); this.select(null); renderTrayDots();
    },
    mount(p, delay = -1) {
      const it = byId(p.id); if (!it) return;
      const img = h('img', { src: Store.imgSrc(it), alt: it.name, draggable: 'false' });
      const el = p.el = h('div', { class: 'piece', 'data-uid': p.uid }, img);
      img.addEventListener('load', () => { const ar = img.naturalHeight / img.naturalWidth; if (ar && Math.abs(ar - (p.ar || 0)) > 0.01) { p.ar = ar; this.layout(p); if (this.sel === p) this.placeSel(); } });
      if (delay >= 0 && !reduced) { el.style.animationDelay = delay + 'ms'; el.classList.add('plop'); el.addEventListener('animationend', () => el.classList.remove('plop'), { once: true }); }
      this.layer.append(el); this.layout(p);
    },
    layout(p) {
      if (!p.el) return; const W = this.W, H = this.H; const pw = p.w * W, ph = pw * (p.ar || 1.2);
      p.el.style.width = pw + 'px'; p.el.style.zIndex = String(10 + (p.z || 0));
      p.el.style.transform = `translate(${(p.x * W - pw / 2).toFixed(1)}px, ${(p.y * H - ph / 2).toFixed(1)}px) rotate(${((p.r || 0) + (p.tilt || 0)).toFixed(2)}deg) scale(${p.flip ? -1 : 1}, 1)`;
    },
    updateEmpty() { this.empty.hidden = this.pieces.length > 0; },
    select(p) {
      if (this.sel?.el) this.sel.el.classList.remove('sel');
      this.sel = p || null; if (p?.el) p.el.classList.add('sel');
      this.placeSel();
    },
    placeSel() {
      const p = this.sel;
      if (!p || !p.el) { this.handle.hidden = true; this.tools.hidden = true; return; }
      const W = this.W, H = this.H; const pw = p.w * W, ph = pw * (p.ar || 1.2); const a = (p.r || 0) * Math.PI / 180;
      const cx = p.x * W, cy = p.y * H; const hx = cx + (pw / 2 + 8) * Math.cos(a) - (ph / 2 + 8) * Math.sin(a); const hy = cy + (pw / 2 + 8) * Math.sin(a) + (ph / 2 + 8) * Math.cos(a);
      Object.assign(this.handle.style, { left: clamp(hx, 16, W - 16) + 'px', top: clamp(hy, 16, H - 16) + 'px' }); this.handle.hidden = false;
      const ext = Math.abs(ph / 2 * Math.cos(a)) + Math.abs(pw / 2 * Math.sin(a));
      Object.assign(this.tools.style, { left: clamp(cx, 100, W - 100) + 'px', top: clamp(cy - ext - 14, 52, H - 8) + 'px' });
      if (this.tools.hidden) { this.tools.hidden = false; this.tools.style.animation = 'none'; void this.tools.offsetWidth; this.tools.style.animation = ''; }
    },
    add(id, x, y, { plop = true } = {}) {
      const it = byId(id); if (!it) return null;
      const z = Math.max(0, ...this.pieces.map((q) => q.z || 0)) + 1;
      const p = { uid: Store.newId(), id, x: clamp(x, 0.05, 0.95), y: clamp(y, 0.05, 0.95), w: SLOT_W[it.category] || 0.34, r: 0, z, flip: false, ar: 1.2 };
      this.pieces.push(p); this.mount(p, plop ? 0 : -1); this.select(p); this.updateEmpty(); this.save(); renderTrayDots();
      return p;
    },
    addAuto(id, fromEl) {
      const it = byId(id); if (!it) return;
      const items = [...this.pieces.map((q) => byId(q.id)).filter(Boolean), it];
      const slot = flatLay(items).pop();
      const taken = this.pieces.some((q) => Math.hypot(q.x - slot.x, q.y - slot.y) < 0.08);
      const x = slot.x + (taken ? 0.06 : 0), y = slot.y + (taken ? 0.05 : 0);
      if (fromEl && !reduced && UI.view === 'studio') {
        this.measure();
        const fr = fromEl.getBoundingClientRect(), br = this.el.getBoundingClientRect();
        const g = h('div', { class: 'drag-ghost', style: `left:${fr.left + fr.width / 2}px;top:${fr.top + fr.height / 2}px;width:${fr.width}px` }, h('img', { src: Store.imgSrc(it), alt: '' }));
        document.body.append(g);
        const tx = br.left + x * br.width, ty = br.top + y * br.height;
        g.animate([{ left: g.style.left, top: g.style.top, width: fr.width + 'px' }, { left: tx + 'px', top: ty + 'px', width: (slot.w * br.width) + 'px' }], { duration: 480, easing: 'cubic-bezier(.5,-0.3,.3,1.3)', fill: 'forwards' }).onfinish = () => { g.remove(); const p = this.add(id, x, y, { plop: false }); const [ex] = [p]; if (ex?.el) { ex.el.classList.add('plop'); ex.el.addEventListener('animationend', () => ex.el.classList.remove('plop'), { once: true }); } };
        return;
      }
      const p = { uid: Store.newId(), id, x, y, w: slot.w, r: 0, z: Math.max(0, ...this.pieces.map((q) => q.z || 0)) + 1, flip: false, ar: 1.2 };
      this.pieces.push(p); this.save(); renderTrayDots();
      if (UI.view === 'studio') { this.mount(p, 0); this.select(p); this.updateEmpty(); }
    },
    remove(p) { if (!p) return; this.pieces = this.pieces.filter((q) => q !== p); p.el?.remove(); if (this.sel === p) this.select(null); this.updateEmpty(); this.save(); renderTrayDots(); },
    dup() { const p = this.sel; if (!p) return; const q = { ...p, uid: Store.newId(), el: null, x: clamp(p.x + 0.05, 0, 1), y: clamp(p.y + 0.04, 0, 1), z: Math.max(...this.pieces.map((o) => o.z || 0)) + 1, tilt: 0 }; this.pieces.push(q); this.mount(q, 0); this.select(q); this.save(); },
    layerBy(d) {
      const p = this.sel; if (!p) return;
      const sorted = [...this.pieces].sort((a, b) => (a.z || 0) - (b.z || 0)); const i = sorted.indexOf(p); const j = clamp(i + d, 0, sorted.length - 1);
      sorted.splice(i, 1); sorted.splice(j, 0, p); sorted.forEach((q, k) => { q.z = k + 1; this.layout(q); }); this.save();
    },
    clear() { this.pieces = []; this.layer.replaceChildren(); this.select(null); this.updateEmpty(); this.save(); renderTrayDots(); $('#critique').replaceChildren(); },
    load(lay) { this.pieces = lay.map((l) => ({ ...l, uid: Store.newId(), el: null, ar: l.ar || 1.2 })); this.save(); if (UI.view === 'studio') this.mountAll(true); },
    arrange() {
      const items = this.pieces.map((p) => byId(p.id)).filter(Boolean); if (!items.length) { toast('Add a few pieces first.'); return; }
      const lay = flatLay(items);
      this.pieces.forEach((p, i) => { const l = lay[i]; if (!l) return; if (p.el && !reduced) { p.el.style.transition = 'transform .7s cubic-bezier(.34,1.56,.64,1), width .7s cubic-bezier(.34,1.56,.64,1)'; setTimeout(() => { if (p.el) p.el.style.transition = ''; }, 750); } Object.assign(p, { x: l.x, y: l.y, w: l.w, r: l.r, z: l.z, flip: false }); this.layout(p); });
      this.select(null); this.save();
    },
    pruneMissing(redraw = true) {
      const before = this.pieces.length; this.pieces = this.pieces.filter((p) => byId(p.id));
      if (before !== this.pieces.length) { this.save(); if (redraw && UI.view === 'studio') this.mountAll(false); }
    },
    renderBackdrop() {
      const b = this.backdrop; this.back.className = 'backdrop ' + (b === 'mat' ? 'mat' : b === 'me' ? 'me' : 'solid');
      this.back.replaceChildren(); this.back.style.removeProperty('--bd');
      if (b === 'me' && this.meUrl) this.back.append(h('img', { src: this.meUrl, alt: 'Your photo' }));
      else if (b !== 'mat') this.back.style.setProperty('--bd', `var(--${b})`);
      this.empty.querySelector('span').textContent = b === 'me' ? 'Drag pieces onto yourself, then resize them to fit.' : 'Drag from your pieces, or tap one to add it.';
      renderBackdropChips();
    },
    bind() {
      const el = this.el; const pts = new Map(); let drag = null, pinch = null, hdrag = null;
      const ang = (a, b) => Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI;
      el.addEventListener('pointerdown', (e) => {
        if (e.target.closest('.float-tools')) return;
        this.measure();
        if (e.target.closest('.handle') && this.sel) {
          e.preventDefault(); el.setPointerCapture(e.pointerId);
          const r = el.getBoundingClientRect(); const p = this.sel; const c = { x: r.left + p.x * this.W, y: r.top + p.y * this.H };
          hdrag = { p, c, d0: Math.hypot(e.clientX - c.x, e.clientY - c.y) || 1, a0: ang(c, { x: e.clientX, y: e.clientY }), w0: p.w, r0: p.r || 0 };
          return;
        }
        const pe = e.target.closest('.piece');
        if (!pe) { this.select(null); return; }
        e.preventDefault(); el.setPointerCapture(e.pointerId); el.focus({ preventScroll: true });
        const p = this.pieces.find((q) => q.uid === pe.dataset.uid); if (!p) return;
        this.select(p); pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
        if (pts.size === 1) { drag = { p, sx: e.clientX, sy: e.clientY, x0: p.x, y0: p.y, lx: e.clientX, lt: performance.now() }; pe.classList.add('dragging'); this.tools.hidden = true; }
        else if (pts.size === 2) { const [a, b] = [...pts.values()]; pinch = { p, d0: Math.hypot(a.x - b.x, a.y - b.y) || 1, a0: ang(a, b), w0: p.w, r0: p.r || 0 }; drag = null; }
      });
      el.addEventListener('pointermove', (e) => {
        if (hdrag) {
          const { p, c, d0, a0, w0, r0 } = hdrag; const d = Math.hypot(e.clientX - c.x, e.clientY - c.y);
          p.w = clamp(w0 * d / d0, 0.06, 1.6); p.r = r0 + ang(c, { x: e.clientX, y: e.clientY }) - a0;
          if (!e.shiftKey) { const snap = Math.round(p.r / 45) * 45; if (Math.abs(p.r - snap) < 4) p.r = snap; }
          this.layout(p); this.placeSel(); return;
        }
        if (!pts.has(e.pointerId)) return;
        pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
        if (pinch && pts.size >= 2) {
          const [a, b] = [...pts.values()]; const p = pinch.p;
          p.w = clamp(pinch.w0 * Math.hypot(a.x - b.x, a.y - b.y) / pinch.d0, 0.06, 1.6); p.r = pinch.r0 + ang(a, b) - pinch.a0;
          this.layout(p); return;
        }
        if (drag) {
          const p = drag.p; p.x = clamp(drag.x0 + (e.clientX - drag.sx) / this.W, -0.05, 1.05); p.y = clamp(drag.y0 + (e.clientY - drag.sy) / this.H, -0.05, 1.05);
          const now = performance.now(); const vx = (e.clientX - drag.lx) / Math.max(8, now - drag.lt); drag.lx = e.clientX; drag.lt = now;
          p.tiltTarget = clamp(vx * 9, -16, 16); spring(); this.layout(p);
        }
      });
      const up = (e) => {
        if (hdrag) { hdrag = null; this.save(); return; }
        pts.delete(e.pointerId);
        if (pinch && pts.size < 2) { pinch = null; this.save(); if (pts.size === 1) { const [id, v] = [...pts.entries()][0]; const p = this.sel; drag = p ? { p, sx: v.x, sy: v.y, x0: p.x, y0: p.y, lx: v.x, lt: performance.now() } : null; void id; } return; }
        if (drag && !pts.size) { const p = drag.p; p.el?.classList.remove('dragging'); p.tiltTarget = 0; spring(); drag = null; this.save(); this.placeSel(); }
      };
      el.addEventListener('pointerup', up); el.addEventListener('pointercancel', up);
      el.addEventListener('wheel', (e) => {
        const pe = e.target.closest('.piece'); if (!pe) return; e.preventDefault();
        const p = this.pieces.find((q) => q.uid === pe.dataset.uid); if (!p) return;
        if (e.altKey) p.r = (p.r || 0) + (e.deltaY > 0 ? 4 : -4); else p.w = clamp(p.w * (e.deltaY > 0 ? 0.94 : 1.06), 0.06, 1.6);
        this.layout(p); if (this.sel === p) this.placeSel(); clearTimeout(this._wt); this._wt = setTimeout(() => this.save(), 300);
      }, { passive: false });
      el.addEventListener('keydown', (e) => {
        const p = this.sel; if (!p) return; const step = e.shiftKey ? 0.05 : 0.01; let used = true;
        if (e.key === 'Delete' || e.key === 'Backspace') this.remove(p);
        else if (e.key === 'ArrowLeft') p.x -= step; else if (e.key === 'ArrowRight') p.x += step; else if (e.key === 'ArrowUp') p.y -= step; else if (e.key === 'ArrowDown') p.y += step;
        else if (e.key === ']') this.layerBy(1); else if (e.key === '[') this.layerBy(-1); else if (e.key === '+' || e.key === '=') p.w *= 1.06; else if (e.key === '-') p.w *= 0.94; else used = false;
        if (used) { e.preventDefault(); if (p.el) { this.layout(p); this.placeSel(); } this.save(); }
      });
    },
  };

  let springing = false;
  function spring() {
    if (springing || reduced) return; springing = true;
    const step = () => {
      let active = false;
      for (const p of Board.pieces) {
        const t = p.tiltTarget || 0; p.tiltTarget = t * 0.86;
        p.tv = ((p.tv || 0) + (t - (p.tilt || 0)) * 0.16) * 0.8; p.tilt = (p.tilt || 0) + p.tv;
        if (Math.abs(p.tilt) > 0.03 || Math.abs(p.tv) > 0.03 || Math.abs(p.tiltTarget) > 0.03) { active = true; Board.layout(p); }
        else if (p.tilt) { p.tilt = 0; p.tv = 0; Board.layout(p); }
      }
      if (active) requestAnimationFrame(step); else springing = false;
    };
    requestAnimationFrame(step);
  }

  function renderBackdropChips() {
    const box = $('#bd-chips');
    const dots = BACKDROPS.map((b) => h('button', { class: 'bd-dot' + (b.key === 'mat' ? ' mat' : ''), style: b.key === 'mat' ? null : `background:var(--${b.key})`, 'aria-label': b.label + ' backdrop', title: b.label, 'aria-pressed': String(Board.backdrop === b.key), onclick: () => { Board.backdrop = b.key; Board.renderBackdrop(); Board.save(); } }));
    const me = h('button', { class: 'btn btn-sm' + (Board.backdrop === 'me' ? ' btn-lemon' : ''), 'aria-pressed': String(Board.backdrop === 'me'), onclick: () => useMe() }, icon('user'), 'On me');
    const change = Board.backdrop === 'me' ? h('button', { class: 'btn btn-sm btn-plain', onclick: () => $('#file-me').click() }, 'Change photo') : null;
    box.replaceChildren(...dots, me, change);
  }
  async function useMe() {
    if (!Board.meUrl) Board.meUrl = await Store.meGet();
    if (!Board.meUrl) { $('#file-me').click(); return; }
    Board.backdrop = 'me'; Board.renderBackdrop();
    toast('Drag your pieces onto yourself and resize them to fit');
  }
  async function setMePhoto(file) {
    try {
      const c = await decodeToCanvas(file, 1200);
      Board.meUrl = c.toDataURL('image/jpeg', 0.86); await Store.meSet(Board.meUrl);
      Board.backdrop = 'me'; Board.renderBackdrop();
      toast('Your photo stays in this browser only');
    } catch { toast('Could not open that photo.'); }
  }

  function renderTray() {
    const items = allItems();
    const counts = {}; items.forEach((i) => { counts[i.category] = (counts[i.category] || 0) + 1; });
    if (UI.trayFilter !== 'all' && !counts[UI.trayFilter]) UI.trayFilter = 'all';
    const chip = (k, l) => h('button', { class: 'chip', 'aria-pressed': String(UI.trayFilter === k), onclick: () => { UI.trayFilter = k; renderTray(); } }, l);
    $('#tray-filters').replaceChildren(chip('all', 'All'), ...CATS.filter((c) => counts[c]).map((c) => chip(c, CAT_PLURAL[c])));
    const list = UI.trayFilter === 'all' ? items : items.filter((i) => i.category === UI.trayFilter);
    $('#tray-grid').replaceChildren(...list.map((it) => {
      const b = h('button', { class: 'tray-item', 'data-id': it.id, style: `--tint:${tintOf(it)}`, 'aria-label': `Add ${it.name} to the board`, title: it.name }, h('img', { src: Store.imgSrc(it), alt: '', draggable: 'false', loading: 'lazy' }));
      b.addEventListener('pointerdown', (e) => trayDrag(e, it, b));
      b.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); Board.addAuto(it.id, b); } });
      return b;
    }), list.length ? null : h('p', { class: 'muted' }, 'Scan a piece to start.'));
    renderTrayDots();
  }
  function renderTrayDots() { const on = new Set(Board.pieces.map((p) => p.id)); $$('.tray-item').forEach((b) => b.classList.toggle('on', on.has(b.dataset.id))); }

  function trayDrag(e, it, el) {
    if (e.button !== 0 && e.pointerType === 'mouse') return;
    const sx = e.clientX, sy = e.clientY; let ghost = null; let cancelled = false;
    try { el.setPointerCapture(e.pointerId); } catch { /* ignore */ }
    const move = (ev) => {
      if (!ghost && Math.hypot(ev.clientX - sx, ev.clientY - sy) > 8) {
        ghost = h('div', { class: 'drag-ghost' }, h('img', { src: Store.imgSrc(it), alt: '' })); document.body.append(ghost);
      }
      if (ghost) {
        ev.preventDefault();
        ghost.style.left = ev.clientX + 'px'; ghost.style.top = ev.clientY + 'px';
        const r = Board.el.getBoundingClientRect(); const over = ev.clientX > r.left && ev.clientX < r.right && ev.clientY > r.top && ev.clientY < r.bottom;
        ghost.style.transform = `translate(-50%,-50%) rotate(${over ? 0 : -6}deg) scale(${over ? 1.25 : 1})`;
      }
    };
    const end = (ev) => {
      el.removeEventListener('pointermove', move); el.removeEventListener('pointerup', end); el.removeEventListener('pointercancel', end);
      if (ev.type === 'pointercancel') cancelled = true;
      if (ghost) {
        ghost.remove(); if (cancelled) return;
        const r = Board.el.getBoundingClientRect();
        if (ev.clientX > r.left && ev.clientX < r.right && ev.clientY > r.top && ev.clientY < r.bottom) { Board.measure(); Board.add(it.id, (ev.clientX - r.left) / r.width, (ev.clientY - r.top) / r.height); }
      } else if (!cancelled) Board.addAuto(it.id, el);
    };
    el.addEventListener('pointermove', move); el.addEventListener('pointerup', end); el.addEventListener('pointercancel', end);
  }

  async function renderBoard(Hpx = 1350, type = 'image/png') {
    const Wpx = Math.round(Hpx * 0.8); const c = document.createElement('canvas'); c.width = Wpx; c.height = Hpx; const g = c.getContext('2d');
    const css = getComputedStyle(document.documentElement); const v = (n) => css.getPropertyValue(n).trim();
    const b = Board.backdrop;
    if (b === 'me' && Board.meUrl) {
      try { const im = await Pip.loadImg(Board.meUrl); const s = Math.max(Wpx / im.naturalWidth, Hpx / im.naturalHeight); g.drawImage(im, (Wpx - im.naturalWidth * s) / 2, (Hpx - im.naturalHeight * s) / 2, im.naturalWidth * s, im.naturalHeight * s); } catch { g.fillStyle = v('--mat'); g.fillRect(0, 0, Wpx, Hpx); }
    } else if (b === 'mat' || b === 'me') {
      g.fillStyle = v('--mat') || '#1FA37A'; g.fillRect(0, 0, Wpx, Hpx);
      const major = Wpx / 7.6, minor = major / 5;
      g.strokeStyle = 'rgba(255,255,255,.08)'; g.lineWidth = 1;
      for (let x = 0; x < Wpx; x += minor) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, Hpx); g.stroke(); }
      for (let y = 0; y < Hpx; y += minor) { g.beginPath(); g.moveTo(0, y); g.lineTo(Wpx, y); g.stroke(); }
      g.strokeStyle = 'rgba(255,255,255,.22)'; g.lineWidth = 1.5;
      for (let x = 0; x < Wpx; x += major) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, Hpx); g.stroke(); }
      for (let y = 0; y < Hpx; y += major) { g.beginPath(); g.moveTo(0, y); g.lineTo(Wpx, y); g.stroke(); }
    } else {
      g.fillStyle = v('--' + b) || '#FF3D97'; g.fillRect(0, 0, Wpx, Hpx);
      const rg = g.createRadialGradient(Wpx * 0.3, Hpx * 0.2, 0, Wpx * 0.3, Hpx * 0.2, Wpx * 0.9); rg.addColorStop(0, 'rgba(255,255,255,.33)'); rg.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = rg; g.fillRect(0, 0, Wpx, Hpx);
    }
    for (const p of [...Board.pieces].sort((a, b2) => (a.z || 0) - (b2.z || 0))) {
      const it = byId(p.id); if (!it) continue;
      try {
        const im = await Pip.loadImg(Store.imgSrc(it)); const pw = p.w * Wpx; const ph = pw * (im.naturalHeight / im.naturalWidth);
        g.save(); g.translate(p.x * Wpx, p.y * Hpx); g.rotate((p.r || 0) * Math.PI / 180); if (p.flip) g.scale(-1, 1);
        g.shadowColor = 'rgba(20,8,30,.35)'; g.shadowBlur = Hpx * 0.014; g.shadowOffsetY = Hpx * 0.008;
        g.drawImage(im, -pw / 2, -ph / 2, pw, ph); g.restore();
      } catch { /* skip */ }
    }
    g.font = `600 ${Math.round(Hpx * 0.02)}px Fredoka, system-ui, sans-serif`; g.fillStyle = 'rgba(255,255,255,.88)';
    g.shadowColor = 'rgba(0,0,0,.25)'; g.shadowBlur = 4; g.fillText('Closet Pop', Wpx * 0.035, Hpx * 0.972);
    return new Promise((r) => c.toBlob(r, type, 0.9));
  }

  async function downloadLook() {
    if (!Board.pieces.length) { toast('Put a few pieces on the board first.'); return; }
    const blob = await renderBoard(1350, 'image/png');
    const dl = await capUse('downloads');
    if (dl) {
      try { await dl.save({ filename: 'closet-pop-look.png', data: blob }); toast('Image saved'); return; }
      catch (e) { if (e?.code === 'declined') return; if (e?.code === 'rate_limited') { toast('One moment, then try again.'); return; } }
    }
    const url = URL.createObjectURL(blob);
    Sheet.open('Your look', h('div', { style: 'display:grid;gap:12px;justify-items:center' }, h('img', { src: url, alt: 'Your outfit board', style: 'max-height:66vh;border-radius:20px;border:2.5px solid var(--edge)' }), h('p', { class: 'muted', style: 'margin:0' }, 'Press and hold, or right-click, the image to save it.')), { narrow: true, onClose: () => URL.revokeObjectURL(url) });
  }

  async function saveLook(btn) {
    const ids = [...new Set(Board.pieces.map((p) => p.id))]; const items = ids.map(byId).filter(Boolean);
    if (!items.length) { toast('Put a few pieces on the board first.'); return; }
    const hm = Color.harmony(items);
    const hero = items.find((i) => !i.colors?.[0]?.neutral) || items[0];
    const name = `${Color.cap(hero?.colors?.[0]?.name || 'New')} look`;
    try {
      await Store.saveOutfit({ name, pieces: Board.pieces.map(({ id, x, y, w, r, z, flip, ar }) => ({ id, x, y, w, r, z, flip, ar })), items: ids, harmony: hm.type, palette: hm.palette, score: hm.score, source: 'studio' });
      const [cx, cy] = centerOf(btn); confetti(cx, cy); toast('Saved to your lookbook');
    } catch { toast('Saving failed. Try again.'); }
  }

  function renderLookbook() {
    const box = $('#lookbook'); const list = Store.outfits;
    if (!list.length) { box.replaceChildren(h('p', { class: 'muted', style: 'margin:0' }, 'Looks you save from the board or from Pip land here.')); return; }
    box.replaceChildren(...list.map((o, i) => {
      const lay = o.pieces?.length ? o.pieces : flatLay((o.items || []).map(byId).filter(Boolean));
      let armed = false, t = 0;
      const x = h('button', { class: 'btn btn-icon btn-sm', style: 'position:absolute;right:6px;top:6px;z-index:9;width:30px;height:30px', 'aria-label': 'Delete look', onclick: (e) => {
        e.stopPropagation();
        if (!armed) { armed = true; x.classList.add('btn-pink'); x.title = 'Tap again to delete'; toast('Tap again to delete this look'); t = setTimeout(() => { armed = false; x.classList.remove('btn-pink'); }, 2500); return; }
        clearTimeout(t); Store.deleteOutfit(o.id);
      } }, icon('x'));
      return h('button', { class: 'look-card', style: `--i:${i}`, onclick: () => { Board.load(lay); toast(`Loaded ${o.name}`); } },
        h('div', { class: 'mini', style: `background:color-mix(in srgb, ${o.palette?.[0] || '#B99CFF'} 25%, var(--card));position:relative` }, miniLay(lay), x),
        h('div', { class: 't' }, o.name || 'Look'));
    }));
  }

  async function rateLook() {
    const ids = [...new Set(Board.pieces.map((p) => p.id))]; const items = ids.map(byId).filter(Boolean);
    const out = $('#critique');
    if (!items.length) { toast('Put a few pieces on the board first.'); return; }
    out.replaceChildren(thinkingCard('Pip is studying your look', 'Checking colour, proportion and vibe'));
    let r = null;
    if (Pip.state === 'on') {
      try { const blob = await renderBoard(1000, 'image/jpeg'); r = await Pip.critique(blob, ids, allItems(), Board.backdrop === 'me'); }
      catch (e) { const x = Pip.explain(e); if (!x.offline) { out.replaceChildren(errorCard(x.msg, rateLook)); return; } }
    }
    const offline = !r; if (!r) r = Pip.localCritique(items);
    const swapIn = r.swap ? byId(r.swap.in) : null, swapOut = r.swap?.out ? byId(r.swap.out) : null;
    out.replaceChildren(h('div', { class: 'card verdict' },
      h('div', { class: 'verdict-top' }, h('div', { class: 'outfit', style: 'animation:none' }, h('div', { class: 'score', style: `--s:${r.score};position:static` }, h('b', null, fmt(r.score)))),
        h('div', { style: 'min-width:0' }, h('div', { class: 'panel-title' }, r.headline || 'Pip says'), r.vibe ? h('div', { class: 'muted', style: 'font-weight:600' }, r.vibe) : null)),
      r.works?.length ? h('div', null, h('div', { class: 'eyebrow' }, 'Working'), h('ul', { style: 'margin:6px 0 0;padding-left:18px' }, r.works.map((w) => h('li', null, w)))) : null,
      r.tweaks?.length ? h('div', null, h('div', { class: 'eyebrow' }, 'Try'), h('ul', { style: 'margin:6px 0 0;padding-left:18px' }, r.tweaks.map((w) => h('li', null, w)))) : null,
      swapIn ? h('div', { class: 'pip-note' }, h('img', { src: Store.imgSrc(swapIn), alt: '', style: 'width:44px;height:44px;object-fit:contain' }), h('div', null, h('p', null, h('b', null, `Swap in ${swapIn.name}`), swapOut ? ` for ${swapOut.name}` : ''), h('p', { class: 'muted', style: 'font-size:13px' }, r.swap.why), h('button', { class: 'btn btn-sm btn-cobalt', style: 'margin-top:8px', onclick: () => doSwap(swapOut?.id, swapIn.id) }, 'Do the swap'))) : null,
      offline ? h('p', { class: 'muted', style: 'margin:0;font-size:13px' }, 'Offline colour rules. Pip\'s vision kicks in when this page is opened inside Claude.') : null));
  }
  function doSwap(outId, inId) {
    const p = outId ? Board.pieces.find((q) => q.id === outId) : null;
    if (p) { const it = byId(inId); p.id = inId; p.ar = 1.2; if (it && SLOT_W[it.category]) p.w = SLOT_W[it.category]; Board.save(); Board.mountAll(false); }
    else Board.addAuto(inId);
    toast('Swapped');
  }

  /* ───────────── PIP ───────────── */
  const Brief = { occasion: 'Everyday', vibe: null, weather: 'Mild', must: null, wishlist: false };
  let styleCtl = null;

  function thinkingCard(title, sub) {
    const p = pipEl(); p.classList.add('pip', 'thinking');
    return h('div', { class: 'card thinking' }, p, h('div', null, h('b', null, title, ' ', h('span', { class: 'typing' }, h('i'), h('i'), h('i'))), h('span', { class: 'muted' }, sub)));
  }
  function errorCard(msg, retry) { return h('div', { class: 'card thinking' }, pipEl(), h('div', null, h('b', null, 'Hmm.'), h('p', { style: 'margin:2px 0 8px' }, msg), retry ? h('button', { class: 'btn btn-sm', onclick: retry }, icon('refresh'), 'Try again') : null)); }

  function renderBrief() {
    const box = $('#brief');
    const single = (label, opts, key, allowNone = false) => h('div', { class: 'field' }, h('span', { class: 'lab' }, label), h('div', { class: 'chips' }, opts.map((o) => h('button', { class: 'chip', 'aria-pressed': String(Brief[key] === o), onclick: (e) => { Brief[key] = allowNone && Brief[key] === o ? null : o; $$('.chip', e.currentTarget.parentNode).forEach((b) => b.setAttribute('aria-pressed', String(b.textContent === Brief[key]))); } }, o))));
    const pool = allItems().filter((i) => Brief.wishlist || i.owned !== false);
    if (Brief.must && !pool.some((i) => i.id === Brief.must)) Brief.must = null;
    const pick = h('div', { class: 'mini-pick', role: 'group', 'aria-label': 'Build around' },
      h('button', { class: 'none', 'aria-pressed': String(!Brief.must), onclick: () => { Brief.must = null; renderBrief(); } }, 'Any'),
      pool.map((it) => h('button', { style: `--tint:${tintOf(it)}`, 'aria-pressed': String(Brief.must === it.id), 'aria-label': it.name, title: it.name, onclick: () => { Brief.must = Brief.must === it.id ? null : it.id; renderBrief(); } }, h('img', { src: Store.imgSrc(it), alt: '' }))));
    const wl = h('label', { style: 'display:flex;gap:10px;align-items:center;font-weight:500;cursor:pointer' }, h('input', { type: 'checkbox', id: 'brief-wish', checked: Brief.wishlist, style: 'width:20px;height:20px;accent-color:var(--pink)', onchange: (e) => { Brief.wishlist = e.target.checked; renderBrief(); } }), 'Include wishlist pieces');
    const running = !!styleCtl;
    const go1 = h('button', { class: 'btn btn-pink btn-big', style: 'width:100%', onclick: () => (running ? styleCtl?.abort() : runStyle()) }, running ? [icon('stop'), 'Stop'] : [icon('spark'), 'Style me']);
    box.replaceChildren(h('h3', null, 'Style me'),
      single('Occasion', Object.keys(OCCASIONS), 'occasion'), single('Vibe', VIBES, 'vibe', true), single('Weather', Object.keys(WEATHER), 'weather'),
      h('div', { class: 'field' }, h('span', { class: 'lab' }, 'Build around'), pick), wl, go1);
  }

  async function runStyle(fresh = false) {
    const pool = allItems();
    if (pool.filter((i) => Brief.wishlist || i.owned !== false).length < 2) { $('#results').replaceChildren(errorCard('Scan at least a top, a bottom and some shoes so I can build full outfits.', null)); return; }
    styleCtl?.abort(); const ctl = styleCtl = new AbortController(); renderBrief();
    $('#results').replaceChildren(thinkingCard('Pip is styling', Pip.state === 'on' ? (Pip.vision ? 'Looking at every piece and mixing colours' : 'Reading your closet notes') : 'Running the colour wheel'));
    const t0 = performance.now(); let res = null, offline = false;
    try {
      if (Pip.state === 'on') {
        try { res = await Pip.outfits(pool, { ...Brief }, ctl.signal, fresh); }
        catch (e) {
          if (e?.code === 'cancelled') { $('#results').replaceChildren(errorCard('Stopped. Press Style me when you are ready.', null)); return; }
          const x = Pip.explain(e); if (!x.offline) { $('#results').replaceChildren(errorCard(x.msg, () => runStyle(true))); return; }
        }
      }
      if (!res || !res.outfits.length) { res = Pip.localOutfits(pool, Brief); offline = true; await wait(Math.max(0, 900 - (performance.now() - t0))); }
      if (ctl.signal.aborted) return;
      UI.ranStyle = true;
      renderResults(res, offline, true);
    } finally { if (styleCtl === ctl) { styleCtl = null; renderBrief(); } }
  }

  function renderResults(res, offline, fromRun = false) {
    const title = [Brief.occasion, Brief.vibe, Brief.weather].filter(Boolean).join(' · ');
    const head = h('div', { class: 'results-head' },
      h('div', { style: 'min-width:0' }, h('div', { class: 'eyebrow' }, fromRun ? (offline ? 'Offline colour rules' : 'Styled by Pip') : 'Quick picks · offline colour rules'), h('div', { class: 'panel-title' }, title), res.note ? h('p', { class: 'muted', style: 'margin:4px 0 0' }, res.note) : null),
      fromRun ? h('button', { class: 'btn btn-sm', onclick: () => runStyle(true) }, icon('shuffle'), 'New ideas') : null);
    const cards = res.outfits.length ? h('div', { class: 'outfits' }, res.outfits.map((o, i) => outfitCard(o, i))) : errorCard('Add a few more pieces so I can build outfits.', null);
    $('#results').replaceChildren(head, cards);
  }

  function outfitCard(o, i, compact = false) {
    const items = o.items.map(byId).filter(Boolean);
    const pal = o.palette?.length ? o.palette : Color.harmony(items).palette;
    const lay = flatLay(items);
    const card = h('article', { class: 'card outfit', style: `--i:${i};--r:${(i - 1) * 8};--tint:${pal[0] || '#B99CFF'}` },
      h('div', { class: 'mini' }, miniLay(lay), h('div', { class: 'score', style: `--s:${o.score}`, title: 'Pip score' }, h('b', null, fmt(o.score)))),
      h('div', { class: 'body' },
        h('h3', null, o.name),
        h('div', { class: 'harmony' }, h('span', { class: 'pal' }, pal.map((c) => h('i', { style: `background:${c}`, title: c }))), o.harmony || ''),
        o.why ? h('p', null, o.why) : null,
        !compact && o.tips?.length ? h('ul', null, o.tips.map((t) => h('li', null, t))) : null,
        o.add ? h('p', { class: 'muted', style: 'font-size:13.5px' }, h('b', null, 'Would be perfect with: '), o.add) : null,
        h('div', { class: 'acts' },
          h('button', { class: 'btn btn-sm btn-cobalt', onclick: () => { Board.load(flatLay(items)); nav('studio'); } }, icon('board'), 'Try on board'),
          h('button', { class: 'btn btn-sm', onclick: (e) => savePipLook(o, e.currentTarget) }, icon('heart'), 'Save'))));
    if (reduced) card.style.animation = 'none';
    return card;
  }
  async function savePipLook(o, btn) {
    const items = o.items.map(byId).filter(Boolean);
    try {
      await Store.saveOutfit({ name: o.name, items: items.map((i) => i.id), pieces: flatLay(items), harmony: o.harmony, palette: o.palette || [], why: o.why || '', tips: o.tips || [], score: o.score, source: o.source || 'pip' });
      const [cx, cy] = centerOf(btn); confetti(cx, cy, 20); btn.replaceChildren(icon('check'), 'Saved'); btn.disabled = true;
    } catch { toast('Saving failed. Try again.'); }
  }

  /* should I buy it? */
  const Buy = { id: null, ctl: null };
  function renderBuy() {
    const box = $('#buy'); const wish = allItems().filter((i) => i.owned === false);
    if (Buy.id && !wish.some((w) => w.id === Buy.id)) Buy.id = null;
    if (!Buy.id && wish.length) Buy.id = wish[0].id;
    const top = [h('div', { class: 'panel-title' }, 'Should I buy it?'), h('p', { class: 'muted', style: 'margin:0' }, 'Screenshot something you are eyeing. Pip checks how many outfits it makes with what you already own.')];
    if (!wish.length) { box.replaceChildren(...top, h('div', null, h('button', { class: 'btn btn-lemon', onclick: () => openScan(false) }, icon('phone'), 'Add a wishlist screenshot'))); return; }
    const pick = h('div', { class: 'mini-pick' }, wish.map((it) => h('button', { style: `--tint:${tintOf(it)}`, 'aria-pressed': String(Buy.id === it.id), 'aria-label': it.name, title: it.name, onclick: () => { Buy.id = it.id; renderBuy(); } }, h('img', { src: Store.imgSrc(it), alt: '' }))));
    box.replaceChildren(...top, pick, h('div', { class: 'head-actions' }, h('button', { class: 'btn btn-lemon', onclick: runBuy }, icon('spark'), 'Ask Pip'), h('button', { class: 'btn btn-plain', onclick: () => openScan(false) }, icon('phone'), 'Add another')), h('div', { id: 'buy-result', style: 'display:flex;flex-direction:column;gap:12px' }));
  }
  async function runBuy() {
    const cand = byId(Buy.id); const out = $('#buy-result'); if (!cand || !out) return;
    Buy.ctl?.abort(); const ctl = Buy.ctl = new AbortController();
    out.replaceChildren(thinkingCard('Pip is weighing it up', 'Pairing it with everything you own'));
    let r = null;
    if (Pip.state === 'on') {
      try { r = await Pip.buyCheck(cand, allItems(), ctl.signal); }
      catch (e) { if (e?.code === 'cancelled') return; Buy.ctl = null; const x = Pip.explain(e); if (!x.offline) { out.replaceChildren(errorCard(x.msg, runBuy)); return; } }
    }
    if (ctl.signal.aborted) return;
    Buy.ctl = null;
    if (!r) r = Pip.localBuy(cand, allItems());
    const label = { buy: 'Buy it', maybe: 'Maybe', skip: 'Skip it' }[r.verdict];
    out.replaceChildren(
      h('div', { class: 'verdict-top' }, h('span', { class: 'verdict-stamp ' + r.verdict }, label), h('div', { style: 'min-width:0' }, h('b', { style: 'font-size:17px' }, r.headline), h('div', { class: 'muted' }, `Unlocks about ${r.count} outfit${r.count === 1 ? '' : 's'} · score ${fmt(r.score)}/10`))),
      r.reasons?.length ? h('ul', { style: 'margin:0;padding-left:18px;display:flex;flex-direction:column;gap:4px' }, r.reasons.map((x) => h('li', null, x))) : null,
      r.duplicates?.length ? h('p', { class: 'muted', style: 'margin:0' }, 'Similar to what you own: ', r.duplicates.map(byId).filter(Boolean).map((d) => d.name).join(', ')) : null,
      r.outfits?.length ? h('div', { class: 'outfits' }, r.outfits.map((o, i) => outfitCard(o, i, true))) : null);
  }

  /* chat */
  const Chat = { turns: [], ctl: null, busy: false };
  function renderChat() {
    const box = $('#chat');
    const msgs = h('div', { class: 'msgs', id: 'msgs', 'aria-live': 'polite' });
    const map = Pip.codes(allItems());
    if (!Chat.turns.length) msgs.append(h('div', { class: 'msg pip' }, 'Ask me anything about your closet: what goes with what, what to wear tomorrow, or what is missing.'));
    for (const t of Chat.turns) msgs.append(h('div', { class: 'msg ' + (t.role === 'user' ? 'me' : 'pip') }, t.role === 'user' ? t.content : rich(t.content, map)));
    const input = h('input', { class: 'input', id: 'chat-in', placeholder: Pip.state === 'on' ? 'What shoes go with my jeans?' : 'Chat works inside Claude', disabled: Pip.state !== 'on', autocomplete: 'off' });
    const send = h('button', { class: 'btn btn-pink btn-icon', 'aria-label': 'Send', disabled: Pip.state !== 'on' }, icon('send'));
    const form = h('form', { class: 'composer', onsubmit: (e) => { e.preventDefault(); const v = input.value.trim(); if (v && !Chat.busy) { input.value = ''; sendChat(v); } } }, input, send);
    const sugg = h('div', { class: 'suggest' }, ['What goes with my jeans?', 'Pack me a weekend trip', 'Which colours am I missing?', 'Make my black skirt fun'].map((s) => h('button', { type: 'button', disabled: Pip.state !== 'on', onclick: () => { if (!Chat.busy) sendChat(s); } }, s)));
    box.replaceChildren(h('div', { class: 'panel-title' }, 'Ask Pip'), msgs, Chat.turns.length ? null : sugg, form,
      Pip.state === 'on' ? null : h('p', { class: 'muted', style: 'margin:0;font-size:13px' }, Pip.offlineWhy || 'Pip is getting ready.'));
    msgs.scrollTop = msgs.scrollHeight;
  }
  async function sendChat(text) {
    Chat.turns.push({ role: 'user', content: text }); Chat.busy = true; renderChat();
    const msgs = $('#msgs'); const bubble = h('div', { class: 'msg pip' }, h('span', { class: 'typing' }, h('i'), h('i'), h('i'))); msgs.append(bubble); msgs.scrollTop = msgs.scrollHeight;
    const pool = allItems(); const map = Pip.codes(pool);
    Chat.ctl = new AbortController();
    try {
      const r = await Pip.chat(Chat.turns.slice(-10), pool, (t) => { bubble.replaceChildren(rich(t, map)); msgs.scrollTop = msgs.scrollHeight; }, Chat.ctl.signal);
      Chat.turns.push({ role: 'assistant', content: r.text });
    } catch (e) {
      if (e?.text) Chat.turns.push({ role: 'assistant', content: e.text });
      const x = Pip.explain(e); if (x.msg) toast(x.msg);
    }
    Chat.busy = false; renderChat();
  }
  function rich(text, byCode) {
    const frag = document.createDocumentFragment(); let ul = null;
    for (const raw of String(text).split('\n')) {
      let line = raw.trimEnd(); if (!line.trim()) { ul = null; continue; }
      line = line.replace(/^#{1,4}\s+/, '');
      const m = line.match(/^\s*(?:[-*•]|\d+[.)])\s+(.*)$/);
      if (m) { if (!ul) { ul = h('ul'); frag.append(ul); } ul.append(h('li', null, inline(m[1], byCode))); }
      else { ul = null; frag.append(h('p', null, inline(line, byCode))); }
    }
    return frag;
  }
  function inline(s, byCode) {
    const out = []; const re = /\*\*([^*]+)\*\*|\[(#\d+)\]/g; let last = 0, m;
    while ((m = re.exec(s))) {
      if (m.index > last) out.push(s.slice(last, m.index));
      if (m[1]) out.push(h('b', null, m[1]));
      else { const it = byCode.get(m[2]); out.push(it ? h('span', { class: 'inline-piece' }, h('img', { src: Store.imgSrc(it), alt: '' }), it.name) : m[2]); }
      last = re.lastIndex;
    }
    if (last < s.length) out.push(s.slice(last));
    return out;
  }

  function renderPipStatus() {
    const s = Pip.state;
    $$('[data-ai-pill]').forEach((p) => { p.classList.toggle('on', s === 'on'); p.lastElementChild.textContent = s === 'on' ? (Pip.vision ? 'Pip · vision on' : 'Pip online') : s === 'offline' ? 'Pip offline' : 'Pip…'; p.title = s === 'offline' ? Pip.offlineWhy : 'Pip is ready'; });
    $('#pip-sub').textContent = s === 'offline'
      ? 'I read your pieces\' colours and build outfits with colour-wheel rules. ' + Pip.offlineWhy
      : 'I look at your actual pieces, read their colours and shapes, and build outfits that make sense together.';
  }

  /* ───────────── boot ───────────── */
  /* map tiles: live previews of each room */
  const SPOTS = { land: [[40, 7, -7], [63, 5, 6], [50, 27, 4], [71, 30, -5]], port: [[6, 9, -6], [48, 7, 7], [10, 34, 5], [50, 36, -4]] };
  function renderRooms() {
    const items = allItems(); const portrait = innerHeight > innerWidth * 1.05; const spots = portrait ? SPOTS.port : SPOTS.land;
    for (const def of World.ROOMS) {
      const el = World.room(def.key); if (!el) continue;
      const art = el.querySelector('.room-art'); let sub = def.blurb; const kids = [];
      if (def.kind === 'cat') {
        const cat = ROOM_FILTER[def.key]; const list = items.filter((i) => i.category === cat && i.owned !== false);
        sub = `${list.length} ${list.length === 1 ? 'piece' : 'pieces'} · ${def.blurb}`;
        if (!list.length) kids.push(h('div', { class: 'room-empty' }, `Scan your first ${CAT_LABEL[cat].toLowerCase()}`));
        list.slice(0, 4).forEach((it, i) => { const [x, y, r] = spots[i]; kids.push(h('img', { src: Store.imgSrc(it), alt: '', style: `left:${x}%;top:${y}%;rotate:${r}deg` })); });
      } else if (def.kind === 'closet') {
        const owned = items.filter((i) => i.owned !== false); const n = portrait ? 4 : 7;
        sub = `${owned.length} ${owned.length === 1 ? 'piece' : 'pieces'} · everything you own`;
        kids.push(h('div', { class: 'hang' }));
        owned.slice(0, n).forEach((it, i) => kids.push(h('img', { class: 'hung', src: Store.imgSrc(it), alt: '', style: `left:${(portrait ? 3 + i * 24.5 : 5 + i * 13).toFixed(1)}%;animation-delay:${-i * 0.6}s` })));
        const pal = Color.closetPalette(owned);
        if (pal.length) kids.push(h('div', { class: 'palette-strip' }, pal.map((c) => h('i', { style: `background:${c.hex};flex-grow:${c.w.toFixed(2)}` }))));
      } else if (def.kind === 'wish') {
        const wish = items.filter((i) => i.owned === false);
        sub = wish.length ? `${wish.length} on the list · try before you buy` : def.blurb;
        const hs = document.createElement('div'); hs.className = 'heartbig'; hs.innerHTML = '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 21s-8-5-8-11a4.5 4.5 0 0 1 8-2.9A4.5 4.5 0 0 1 20 10c0 6-8 11-8 11z"/></svg>';
        kids.push(hs);
        if (!wish.length) kids.push(h('div', { class: 'room-empty' }, 'Screenshot something you love'));
        wish.slice(0, 3).forEach((it, i) => { const [x, y, r] = spots[i]; kids.push(h('img', { src: Store.imgSrc(it), alt: '', style: `left:${x}%;top:${y}%;rotate:${r}deg` })); });
      } else if (def.kind === 'studio') {
        sub = Board.pieces.length ? `${Board.pieces.length} pieces on the board` : def.blurb;
        kids.push(h('div', { class: 'flatbox' }, miniLay(Board.pieces.filter((pc) => byId(pc.id)))));
      } else if (def.kind === 'pip') {
        sub = Pip.state === 'on' ? 'Your AI stylist · vision on' : 'Your stylist · colour rules';
        const pp = document.createElement('div'); pp.className = 'pipbig'; pp.innerHTML = PIP; kids.push(pp, h('div', { class: 'bubble' }, 'Style me!'));
      } else if (def.kind === 'scan') {
        const sf = h('div', { class: 'scanfx' }, h('i'), h('i'), h('i'), h('i'), h('b')); sf.append(icon('camera')); kids.push(sf);
        sub = 'Photo, upload or screenshot';
      }
      art.replaceChildren(...kids);
      el.querySelector('.room-label small').textContent = sub;
      el.setAttribute('aria-label', `${def.label}. ${sub}`);
    }
  }

  function renderScanRoom() {
    $('#scan-root').replaceChildren(scanPick());
    const recent = Store.items.slice(0, 10);
    $('#recent').replaceChildren(...(recent.length ? recent.map((it, i) => h('button', { class: 'look-card', style: `--i:${i}`, onclick: () => openItem(it.id) },
      h('div', { class: 'mini', style: `background:color-mix(in srgb, ${tintOf(it)} 30%, var(--card));position:relative` }, h('img', { src: Store.imgSrc(it), alt: '', style: 'position:absolute;inset:10%;width:80%;height:80%;object-fit:contain' })),
      h('div', { class: 't' }, it.name))) : [h('p', { class: 'muted', style: 'margin:0' }, 'Pieces you scan show up here.')]));
  }

  function renderAll() {
    renderRooms();
    if (UI.view === 'scan') renderScanRoom();
    renderCloset(); renderTray(); renderLookbook(); renderBrief();
    if (!Buy.ctl) renderBuy();
    if (!Chat.busy) renderChat();
    if (UI.view === 'studio') Board.pruneMissing();
    if (!UI.ranStyle && !styleCtl) renderResults(Pip.localOutfits(allItems(), Brief), true);
  }
  let rq = 0; const renderSoon = () => { if (!rq) rq = requestAnimationFrame(() => { rq = 0; renderAll(); }); };

  async function rasterizeSamples() {
    await Promise.all(SAMPLES.map(async (s) => {
      try {
        const im = await new Promise((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = s.src; });
        const c = document.createElement('canvas'); c.width = 400; c.height = 480; c.getContext('2d').drawImage(im, 0, 0, 400, 480);
        s.src = c.toDataURL('image/png');
      } catch { /* keep the svg */ }
    }));
  }

  function lettered(el) {
    const txt = el.dataset.letters; const words = txt.split(' '); let k = 0;
    el.replaceChildren(...words.flatMap((w, wi) => {
      const span = h('span', { class: wi === words.length - 1 && words.length > 1 ? 'pop' : null, style: 'display:inline-block;white-space:nowrap' }, [...w].map((ch) => h('span', { class: 'letter', style: `--i:${k++}` }, ch)));
      return wi < words.length - 1 ? [span, ' '] : [span];
    }));
    el.setAttribute('aria-label', txt);
  }

  function handleFiles(files) { const f = [...(files || [])].find((x) => /^image\//.test(x.type)); if (f) startScan(f); else if (files?.length) toast('Drop an image file.'); }

  async function boot() {
    $$('[data-icon]').forEach((s) => s.replaceWith(icon(s.dataset.icon)));
    $$('[data-logo]').forEach((d) => { d.innerHTML = LOGO; });
    $$('[data-pip]').forEach((d) => { d.innerHTML = PIP; });
    $$('[data-letters]').forEach(lettered);
    $$('.view-inner').forEach((v) => [...v.children].forEach((c, i) => c.style.setProperty('--k', i)));

    $$('[data-nav]').forEach((b) => b.addEventListener('click', () => nav(b.dataset.nav)));
    $$('[data-scan]').forEach((b) => b.addEventListener('click', () => { Scan.owned = true; nav('scan'); }));
    $$('[data-close]').forEach((b) => b.addEventListener('click', () => Sheet.close()));
    document.addEventListener('keydown', (e) => {
      if (e.key !== 'Escape') return;
      if (Sheet.isOpen) Sheet.close(); else if (World.mode === 'room' && !e.target.closest?.('input, textarea')) nav('map');
    });
    $('#file-camera').addEventListener('change', (e) => { handleFiles(e.target.files); e.target.value = ''; });
    $('#file-upload').addEventListener('change', (e) => { handleFiles(e.target.files); e.target.value = ''; });
    $('#file-me').addEventListener('change', (e) => { const f = e.target.files?.[0]; if (f) setMePhoto(f); e.target.value = ''; });
    document.addEventListener('paste', (e) => {
      const f = [...(e.clipboardData?.files || [])].find((x) => /^image\//.test(x.type));
      if (f) { e.preventDefault(); if (!Sheet.isOpen) openScan(!(UI.view === 'pip' || UI.room === 'wishlist')); startScan(f); }
    });
    let dragDepth = 0;
    addEventListener('dragenter', (e) => { if ([...(e.dataTransfer?.types || [])].includes('Files')) { dragDepth++; e.preventDefault(); if (!Sheet.isOpen) openScan(true); $('.sheet').classList.add('dragover'); } });
    addEventListener('dragleave', () => { dragDepth = Math.max(0, dragDepth - 1); if (!dragDepth) $('.sheet')?.classList.remove('dragover'); });
    addEventListener('dragover', (e) => { if ([...(e.dataTransfer?.types || [])].includes('Files')) e.preventDefault(); });
    addEventListener('drop', (e) => { if (!e.dataTransfer?.files?.length) return; e.preventDefault(); dragDepth = 0; $('.sheet')?.classList.remove('dragover'); handleFiles(e.dataTransfer.files); });

    $('#btn-arrange').addEventListener('click', () => Board.arrange());
    $('#btn-clear').addEventListener('click', () => Board.clear());
    $('#btn-download').addEventListener('click', downloadLook);
    $('#btn-save-look').addEventListener('click', (e) => saveLook(e.currentTarget));
    $('#btn-rate').addEventListener('click', rateLook);
    const nightUI = (on) => {
      const b = $('#btn-night'); b.setAttribute('aria-pressed', String(on)); b.setAttribute('aria-label', on ? 'Switch to day mode' : 'Switch to night mode');
      $('#night-ico').replaceChildren(icon(on ? 'sun' : 'moon')); $('#night-lbl').textContent = on ? 'Day' : 'Night';
    };
    Storm.init(); nightUI(Storm.isNight()); Storm.on(nightUI);
    $('#btn-night').addEventListener('click', () => Storm.toggle());

    await rasterizeSamples();
    Board.init();
    World.init({
      stage: $('#stage'),
      show: showView,
      hidden: () => { UI.view = null; renderRooms(); },
      changed: (target) => updateNav(target),
    });
    renderAll(); renderPipStatus(); updateNav();
    addEventListener('resize', () => { clearTimeout(boot.rt); boot.rt = setTimeout(renderRooms, 160); });
    addEventListener('hashchange', () => { const v = location.hash.replace('#', ''); if (v === 'map' || World.DEF[v]) nav(v); });

    Store.on(renderSoon);
    Pip.on(() => { renderPipStatus(); renderChat(); renderRooms(); });
    Store.init().then(() => {
      if (!prefs.get('board', null) || (Board.pieces.length && !Board.pieces.some((p) => byId(p.id)))) Board.seed();
      renderAll(); if (UI.view === 'studio') Board.mountAll(false);
    });
    Pip.init();
    await World.intro();
    const start = (location.hash || '').replace('#', '');
    if (World.DEF[start]) nav(start);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot); else boot();
})();
