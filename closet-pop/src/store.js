/* ───────────────────────────────────────────────────────────
   Store: your closet + saved looks.
   Cloud mode (inside Claude): private db subtree + assets for images.
   Local mode (anywhere else): IndexedDB in this browser.
   ─────────────────────────────────────────────────────────── */
const Store = (() => {
  let mode = 'pending';
  let db = null, assets = null, uid = null, itemsCol = null, outfitsCol = null;
  const items = new Map(), outfits = new Map();
  const subs = new Set();
  let ready = false;
  const emit = () => subs.forEach((f) => { try { f(); } catch (e) { console.error(e); } });
  const newId = () => Date.now().toString(36) + Math.random().toString(36).slice(2, 8);

  /* ── tiny IndexedDB wrapper ── */
  let idbP = null;
  function idb() {
    if (idbP) return idbP;
    idbP = new Promise((res, rej) => {
      try {
        const r = indexedDB.open('closet-pop', 1);
        r.onupgradeneeded = () => { const d = r.result; ['items', 'outfits', 'kv'].forEach((n) => d.objectStoreNames.contains(n) || d.createObjectStore(n)); };
        r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error);
      } catch (e) { rej(e); }
    });
    return idbP;
  }
  async function tx(store, fn, mode = 'readonly') {
    const d = await idb();
    return new Promise((res, rej) => {
      const t = d.transaction(store, mode); const s = t.objectStore(store); const out = fn(s);
      t.oncomplete = () => res(out && 'result' in out ? out.result : out); t.onerror = () => rej(t.error);
    });
  }
  const idbAll = (store) => idb().then((d) => new Promise((res, rej) => { const r = d.transaction(store).objectStore(store).getAll(); r.onsuccess = () => res(r.result || []); r.onerror = () => rej(r.error); }));
  const idbPut = (store, key, val) => tx(store, (s) => s.put(val, key), 'readwrite');
  const idbDel = (store, key) => tx(store, (s) => s.delete(key), 'readwrite');
  const idbGet = (store, key) => idb().then((d) => new Promise((res, rej) => { const r = d.transaction(store).objectStore(store).get(key); r.onsuccess = () => res(r.result); r.onerror = () => rej(r.error); }));

  const blobToDataURL = (b) => new Promise((res, rej) => { const r = new FileReader(); r.onload = () => res(r.result); r.onerror = rej; r.readAsDataURL(b); });

  async function init() {
    const C = window.claude;
    if (C && typeof C.use === 'function') {
      try {
        const [d, u] = await Promise.all([C.use('db'), C.use('user')]);
        if (d && u) {
          uid = await u.id();
          if (uid) {
            db = d; mode = 'cloud';
            assets = await C.use('assets').catch(() => null);
          }
        }
      } catch (e) { console.warn('[store] cloud unavailable', e); }
    }
    if (mode === 'cloud') {
      try {
        const base = db.doc('data/users/' + uid + '/closet');
        itemsCol = base.collection('items'); outfitsCol = base.collection('outfits');
        await new Promise((res) => {
          const timer = setTimeout(res, 10000);
          let got = 0; const done = () => { if (++got === 2) { clearTimeout(timer); res(); } };
          let f1 = false, f2 = false;
          itemsCol.onSnapshot((snap) => {
            items.clear(); snap.docs.forEach((d) => items.set(d.id, { ...d.data(), id: d.id }));
            if (!f1 && !snap.metadata.fromCache) { f1 = true; done(); } emit();
          }, (e) => { console.warn('[store] items', e); if (!f1) { f1 = true; done(); } });
          outfitsCol.onSnapshot((snap) => {
            outfits.clear(); snap.docs.forEach((d) => outfits.set(d.id, { ...d.data(), id: d.id }));
            if (!f2 && !snap.metadata.fromCache) { f2 = true; done(); } emit();
          }, (e) => { console.warn('[store] outfits', e); if (!f2) { f2 = true; done(); } });
        });
      } catch (e) { console.warn('[store] cloud failed, using this browser', e); mode = 'local'; }
    } else mode = 'local';
    if (mode === 'local') {
      try {
        (await idbAll('items')).forEach((it) => items.set(it.id, it));
        (await idbAll('outfits')).forEach((o) => outfits.set(o.id, o));
      } catch (e) { console.warn('[store] no IndexedDB', e); mode = 'memory'; }
    }
    ready = true; emit();
  }

  /* image blob → stored reference */
  async function putImage(blob) {
    if (mode === 'cloud' && assets) {
      try { const r = await assets.upload(blob); return { assetId: r.id }; } catch (e) { console.warn('[store] asset upload failed, inlining', e); }
    }
    return { dataUrl: await blobToDataURL(blob) };
  }

  async function saveItem(item, blob) {
    const id = item.id || newId();
    const img = blob ? await putImage(blob) : {};
    const rec = { ...item, ...img, id, createdAt: item.createdAt || Date.now() };
    delete rec.src; delete rec.sample;
    if (mode === 'cloud') {
      const body = { ...rec }; delete body.id;
      items.set(id, rec); emit();
      await itemsCol.doc(id).set(body);
    } else {
      items.set(id, rec); emit();
      if (mode === 'local') await idbPut('items', id, rec);
    }
    return rec;
  }

  async function updateItem(id, patch) {
    const cur = items.get(id); if (!cur) return;
    const rec = { ...cur, ...patch }; items.set(id, rec); emit();
    if (mode === 'cloud') { const body = { ...rec }; delete body.id; await itemsCol.doc(id).set(body); }
    else if (mode === 'local') await idbPut('items', id, rec);
  }

  async function deleteItem(id) {
    const cur = items.get(id); items.delete(id); emit();
    if (mode === 'cloud') {
      await itemsCol.doc(id).delete();
      if (cur?.assetId && assets) assets.delete(cur.assetId).catch(() => {});
    } else if (mode === 'local') await idbDel('items', id);
  }

  async function saveOutfit(o) {
    const id = o.id || newId();
    const rec = { ...o, id, createdAt: o.createdAt || Date.now() };
    outfits.set(id, rec); emit();
    if (mode === 'cloud') { const body = { ...rec }; delete body.id; await outfitsCol.doc(id).set(JSON.parse(JSON.stringify(body))); }
    else if (mode === 'local') await idbPut('outfits', id, rec);
    return rec;
  }

  async function deleteOutfit(id) {
    outfits.delete(id); emit();
    if (mode === 'cloud') await outfitsCol.doc(id).delete();
    else if (mode === 'local') await idbDel('outfits', id);
  }

  /* personal photo for "try on me": kept in this browser only */
  const meGet = () => idbGet('kv', 'me').catch(() => null);
  const meSet = (dataUrl) => idbPut('kv', 'me', dataUrl).catch(() => {});

  const imgSrc = (it) => it?.src || (it?.assetId ? '/_blob/' + it.assetId : it?.dataUrl) || '';

  return {
    init, saveItem, updateItem, deleteItem, saveOutfit, deleteOutfit, meGet, meSet, imgSrc, newId,
    on: (f) => { subs.add(f); return () => subs.delete(f); },
    get items() { return [...items.values()].sort((a, b) => (b.createdAt || 0) - (a.createdAt || 0)); },
    get outfits() { return [...outfits.values()].sort((a, b) => (b.createdAt || 0) - (a.createdAt || 0)); },
    get mode() { return mode; }, get ready() { return ready; },
  };
})();
