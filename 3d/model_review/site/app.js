// Oh Darling model review. The page writes reviews/ID and refs/ID. Claude writes replies/ID. See HOW_TO_PROCESS.md.
import * as THREE from 'three';
import { GLTFLoader } from './vendor/loaders/GLTFLoader.js';

const $ = (s) => document.querySelector(s), DEG = Math.PI / 180, MAC = /Mac/.test(navigator.platform), LOC = { town: 'Town', mc_home: 'Home', neon_padma: 'Neon Padma', town_hall_offices: 'Offices', town_hall_archive: 'Archive', roger_shelter: 'Shelter', bakery: 'Bakery', lavender_co: 'Lavender & Co', mayor_home: 'Mayor', pr_agent_home: 'PR agent', contractor_home: 'Contractor' };
const STYLE = '*style', TAGS = ['Shape', 'Proportions', 'Colour', 'Too simple', 'Too detailed', 'Wrong style', 'Hard to recognise', 'Broken mesh'];
function h(tag, props = {}, ...kids) {
  const e = document.createElement(tag); for (const [k, v] of Object.entries(props)) { if (k === 'class') e.className = v; else if (k === 'style') e.style.cssText = v; else if (k.startsWith('on')) e[k] = v; else if (k in e) e[k] = v; else if (v !== false && v != null) e.setAttribute(k, v); }
  put(e, ...kids); return e;
}
function put(e, ...kids) { e.append(...kids.flat(3).filter((k) => k != null && k !== false && k !== '')); }
const fill = (e, ...kids) => { e.replaceChildren(); put(e, ...kids); };
const P = { hand: 'M4 2l9 5.500-4 1-1.500 4z', play: 'M5 3l8 5-8 5z', pause: 'M5.500 3v10M10.500 3v10', side: 'M2 3h12v10H2zM10 3v10', lib: 'M2 3h12v10H2zM6 3v10', plus: 'M8 3v10M3 8h10', x: 'M4 4l8 8M12 4l-8 8', pin: 'M8 14s4.5-4.4 4.5-7.6a4.5 4.5 0 0 0-9 0C3.5 9.6 8 14 8 14zM8 8a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3z', pen: 'M3 13l1-3.500L11.5 2 14 4.5 6.5 12z', rule: 'M1.5 11.500l10-10 3 3-10 10zM5 8l1.5 1.500M7.5 5.500L9 7M10 3l1.5 1.5', wire: 'M8 1.500l6 3.300v6.400l-6 3.3-6-3.300V4.800zM2 4.800l6 3.3 6-3.300M8 8.100v6.4', man: 'M8 4.500a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM8 6v4.500M5 7.500h6M8 10.500L5.8 14.500M8 10.500l2.2 4', roof: 'M2 8l6-5 6 5M4 7v6h8V7', eye: 'M1.5 8S4 3.5 8 3.5 14.5 8 14.5 8 12 12.5 8 12.5 1.5 8 1.5 8zM8 10a2 2 0 1 0 0-4 2 2 0 0 0 0 4z', two: 'M2 4h5v8H2zM9 4h5v8H9z', frame: 'M2 5V2h3M11 2h3v3M14 11v3h-3M5 14H2v-3M6 6h4v4H6z', img: 'M2 3h12v10H2zM2 11l3.5-3.5 3 3L11 8l3 3M6 6h.01', undo: 'M5 3L2 6l3 3M2 6h7a4 4 0 0 1 0 8H6' };
const ico = (n) => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); s.setAttribute('viewBox', '0 0 16 16'); s.setAttribute('class', 'i'); const p = document.createElementNS(s.namespaceURI, 'path'); p.setAttribute('d', P[n]); s.append(p); return s; };
let toastT; const toast = (t, bad) => { const e = $('#toast'); e.textContent = t; e.className = bad ? 'bad' : ''; e.hidden = false; clearTimeout(toastT); toastT = setTimeout(() => { e.hidden = true; }, bad ? 9000 : 4500); };
const words = (id) => { const t = id.replace(/_/g, ' '); return t[0].toUpperCase() + t.slice(1); };
const day = (t) => new Date(t).toLocaleString([], { day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });

// ---------------------------------------------------------------- saved data
const data = { reviews: new Map(), refs: new Map(), replies: new Map() }, dirty = new Set(); let db = null, assetsApi = null, comments = null, idb = null, ready = false, busy = false, saveT, inflight = '';
const clean = (o) => JSON.parse(JSON.stringify(o));
const setSave = (t, bad) => { $('#save').textContent = t; $('#save').className = bad ? 'bad' : ''; };
function touch(col, id) { dirty.add(`${col}/${id}`); setSave('Saving…'); clearTimeout(saveT); saveT = setTimeout(flush, 500); }
async function flush() {
  if (busy || !ready) return; busy = true;
  for (const key of [...dirty]) {
    dirty.delete(key); inflight = key; const [col, id] = key.split('/'), v = data[col].get(id);
    try { if (db) await (v ? db.doc(key).set(clean(v)) : db.doc(key).delete()); else if (idb) await idbDo('docs', (s) => (v ? s.put(clean(v), key) : s.delete(key))); }
    catch (e) { dirty.add(key); inflight = ''; busy = false; setSave('Not saved', true); toast(`The page cannot save: ${e.message || e.code || e}. It tries again in 5 seconds. Keep the page open.`, true); saveT = setTimeout(flush, 5000); return; }
    inflight = '';
  }
  busy = false; if (dirty.size) flush(); else setSave(db ? 'Saved' : 'Saved in this browser only');
}
addEventListener('pagehide', flush); document.addEventListener('visibilitychange', () => document.hidden && flush());
const idbDo = (store, f) => new Promise((ok, no) => { const t = idb.transaction(store, 'readwrite'), r = f(t.objectStore(store)); t.oncomplete = () => ok(r?.result); t.onerror = () => no(t.error); });
async function openLocal() {
  try {
    idb = await new Promise((ok, no) => { const r = indexedDB.open('od_review', 1); r.onupgradeneeded = () => { r.result.createObjectStore('docs'); r.result.createObjectStore('blobs'); }; r.onsuccess = () => ok(r.result); r.onerror = () => no(r.error); });
    const keys = await idbDo('docs', (s) => s.getAllKeys()), vals = await idbDo('docs', (s) => s.getAll()); keys.forEach((k, i) => { const [c, id] = k.split('/'); data[c]?.set(id, vals[i]); });
  } catch { idb = null; }
  ready = true; setSave(idb ? 'Saved in this browser only' : 'Not saved', !idb); redraw();
}
async function openStore() {
  setSave('Connecting…'); const c = globalThis.claude; if (!c?.use) return openLocal();
  const slow = setTimeout(() => toast('The saved reviews take a long time to load. You can look at the models now. Editing starts when the data is here.', true), 12000);
  [db, assetsApi] = await Promise.all([c.use('db'), c.use('assets')]); c.use('comments').then((x) => { comments = x; });
  if (!db) { clearTimeout(slow); return openLocal(); }
  const got = new Set();
  for (const col of Object.keys(data)) db.collection(col).onSnapshot((snap) => {
    const m = data[col], seen = new Set(); let diff = false;
    for (const d of snap.docs) { const key = `${col}/${d.id}`; seen.add(d.id); if (dirty.has(key) || inflight === key) continue; const v = clean(d.data()); if (JSON.stringify(sorted(v)) !== JSON.stringify(sorted(m.get(d.id)))) { m.set(d.id, v); diff = true; } }
    if (!snap.metadata?.fromCache) { for (const id of [...m.keys()]) if (!seen.has(id) && !dirty.has(`${col}/${id}`) && inflight !== `${col}/${id}`) { m.delete(id); diff = true; } got.add(col); }
    if (!ready && got.size === 3) { ready = true; clearTimeout(slow); setSave('Saved'); diff = true; }
    if (diff && ready) redraw();
  }, (e) => { clearTimeout(slow); setSave('No connection', true); toast(`The page cannot read the saved reviews: ${e.message || e.code}. Reload the page.`, true); });
}
const sorted = (o) => (Array.isArray(o) ? o.map(sorted) : o && typeof o === 'object' ? Object.fromEntries(Object.keys(o).sort().map((k) => [k, sorted(o[k])])) : o);
/** Redraw after a change from outside, but never take the field that the person writes in. */
function redraw() { mergeCustom(); drawGrid(); drawTabs(); drawStrip(); if (!document.activeElement?.closest?.('#side textarea, #side input')) drawSide(); drawPage(); drawPins(); }

// ---------------------------------------------------------------- catalog and status
let cat = [], byId = new Map(), palette = {}, thumbs = {}, builtAt = 0; const packs = new Map();
const ui = Object.assign({ view: 'model', id: '', ref: '', lib: innerWidth > 800, side: innerWidth > 800, place: '', cat: '', st: '', q: '' }, (() => { try { return JSON.parse(localStorage.od_review_ui || '{}'); } catch { return {}; } })());
const keep = () => { try { localStorage.od_review_ui = JSON.stringify(ui); } catch { /* private window */ } };
const sel = new Set();
const ST = { none: 'Not reviewed', draft: 'Remake, not sent', sent: 'Sent to Claude', working: 'Claude works on it', question: 'Claude has a question', ready: 'New version to check', ok: 'Approved' };
const rev = (id) => data.reviews.get(id) || {};
function edit(id, f) { if (!ready) { toast('Wait until the saved reviews are here.', true); return false; } const r = data.reviews.get(id) || {}; f(r); data.reviews.set(id, r); touch('reviews', id); return true; }
function status(a) {
  const r = rev(a.id), c = data.replies.get(a.id), v = a.ver || 0;
  if (r.status === 'sent') { if (v > (r.ver || 0)) return 'ready'; if (c && c.at > r.sentAt && ST[c.status]) return c.status; return 'sent'; }
  if (r.status === 'ok') return v > (r.ver || 0) ? 'ready' : 'ok';
  return r.status === 'draft' ? 'draft' : 'none';
}
const refsOf = (id) => [...data.refs.entries()].filter(([, r]) => r.assets?.includes(id));
function mergeCustom() { for (const [id, r] of data.reviews) if (r.custom && !byId.has(id)) { const a = { id, name: r.custom.name, cat: r.custom.cat || 'decor', places: r.custom.places || [], note: 'Your request for a new model', ver: 0, kind: 'todo', custom: true }; cat.push(a); byId.set(id, a); } for (const a of cat.filter((x) => x.custom && !data.reviews.has(x.id))) { cat.splice(cat.indexOf(a), 1); byId.delete(a.id); } }
const boxCache = new Map();
/** A box with the planned size, for a model that does not exist. */
function boxPic(a, cls = 'pic box') {
  const [x, y, z] = a.size || [1, 1, 1], k = 46 / Math.max((x + y) * 0.87, (x + y) * 0.5 + z), c = 0.866, X = x * k, Y = y * k, Z = z * k, o = [40 + (Y - X) * c / 2, 30 + ((X + Y) * 0.5 + Z) / 2], p = (i, j, l) => `${(o[0] + (i * X - j * Y) * c).toFixed(1)},${(o[1] - (i * X + j * Y) * 0.5 - l * Z).toFixed(1)}`;
  const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); s.setAttribute('viewBox', '0 0 80 60'); s.setAttribute('class', cls);
  for (const [f, pts] of [['#6a6a6a', [p(0, 0, 0), p(1, 0, 0), p(1, 0, 1), p(0, 0, 1)]], ['#505050', [p(0, 0, 0), p(0, 1, 0), p(0, 1, 1), p(0, 0, 1)]], ['#858585', [p(0, 0, 1), p(1, 0, 1), p(1, 1, 1), p(0, 1, 1)]]]) { const g = document.createElementNS(s.namespaceURI, 'polygon'); g.setAttribute('points', pts.join(' ')); g.setAttribute('fill', f); g.setAttribute('stroke', '#2a2a2a'); s.append(g); } return s;
}
const pic = (a) => (thumbs[a.id] ? h('img', { class: 'pic', src: thumbs[a.id], alt: '', draggable: false }) : boxPic(a));
const badge = (s) => h('span', { class: 'st' }, h('i', { class: `s-${s}` }), ST[s]);

function shown() {
  const q = ui.q.trim().toLowerCase().split(/\s+/).filter(Boolean);
  return cat.filter((a) => (!ui.place || a.places.includes(ui.place)) && (!ui.cat || (ui.cat === '*use' ? rev(a.id).use : a.cat === ui.cat)) && (!ui.st || (ui.st === 'todo' ? a.kind === 'todo' : ui.st === 'old' ? a.kind === 'old' : ui.st === 'new' ? a.kind === 'new' : ui.st === 'refs' ? refsOf(a.id).length : ui.st === 'sent' ? ['sent', 'working', 'question'].includes(status(a)) : status(a) === ui.st)) && q.every((w) => `${a.id} ${a.name} ${a.cat} ${(a.mats || []).join(' ')}`.toLowerCase().includes(w)));
}
const FILTERS = [['', 'Any status'], ['new', 'New models'], ['old', 'Old models'], ['todo', 'Not made yet'], ['none', 'Not reviewed'], ['draft', 'Remake'], ['sent', 'Sent'], ['ready', 'To check'], ['ok', 'Approved'], ['refs', 'Has references']];
function drawFilter() { const e = $('#f-st'); if (!e.options.length) { e.replaceChildren(...FILTERS.map(([v, t]) => h('option', { value: v }, t))); e.onchange = () => { ui.st = e.value; keep(); drawGrid(); }; } e.value = ui.st; e.classList.toggle('on', !!ui.st); }
let list = [], flId = '';
function drawGrid() {
  const g = $('#grid'), top = g.scrollTop; list = shown(); let c = ''; const out = [];
  for (const a of list) {
    if (a.cat !== c) { c = a.cat; out.push(h('h3', {}, words(c))); } const s = status(a), n = refsOf(a.id).length;
    const b = h('button', { class: `card ${a.kind === 'todo' ? 'todo' : ''} ${ui.id === a.id ? 'on' : sel.has(a.id) ? 'sel' : ''}`, title: `${a.name}\n${ST[s]}${a.kind === 'todo' ? ', not made yet' : a.kind === 'old' ? ', old model' : ''}`, onclick: (e) => choose(a.id, e) }, pic(a), h('span', {}, a.name), s !== 'none' && h('i', { class: `dot s-${s}` }), n > 0 && h('b', { class: 'nref' }, n), rev(a.id).use && h('b', { class: 'use', title: 'Interactable' }, ico('hand'))); b.dataset.id = a.id; out.push(b);
  }
  g.replaceChildren(...out); g.scrollTop = top; $('#count').textContent = `${list.length} of ${cat.length} models`;
  drawFilter();
}
const fillSelects = () => { const f = (e, all, o, k) => { e.replaceChildren(h('option', { value: '' }, all), ...o.map(([v, t]) => h('option', { value: v }, t))); e.value = ui[k]; if (e.value !== ui[k]) { ui[k] = ''; e.value = ''; } e.onchange = () => { ui[k] = e.value; keep(); drawGrid(); }; }; f($('#f-place'), 'All places', Object.entries(LOC), 'place'); f($('#f-cat'), 'All categories', [['*use', 'Interactables'], ...[...new Set(cat.map((a) => a.cat))].map((c) => [c, words(c)])], 'cat'); $('#q').value = ui.q; };
function choose(id, e) {
  if (e?.metaKey || e?.ctrlKey) { if (!sel.size && ui.id) sel.add(ui.id); if (sel.has(id) && sel.size > 1) sel.delete(id); else sel.add(id); }
  else if (e?.shiftKey && ui.id) { const i = list.findIndex((a) => a.id === ui.id), j = list.findIndex((a) => a.id === id); if (i >= 0 && j >= 0) list.slice(Math.min(i, j), Math.max(i, j) + 1).forEach((a) => sel.add(a.id)); }
  else sel.clear();
  if (ui.view === 'reqs') ui.view = 'model';
  if (ui.view === 'refs' && ui.ref && !e?.metaKey && !e?.ctrlKey && !e?.shiftKey) { linkRef(ui.ref, id); return; } // in References, a click on a model links the open picture
  if (ui.view === 'refs') ui.view = 'model';
  const fresh = ui.id !== id; ui.id = id; keep(); if (fresh) { setTool(''); beside = null; show(); } drawAll();
}
function step(d) { if (!list.length) return; const i = list.findIndex((a) => a.id === ui.id); choose(list[(i + d + list.length) % list.length].id); $('#grid .on')?.scrollIntoView({ block: 'nearest' }); }
function drawAll() { drawGrid(); drawTabs(); drawSide(); drawStrip(); drawPage(); drawTools(); drawPins(); }
const waiting = () => cat.filter((a) => status(a) === 'draft');
function drawTabs() {
  document.body.classList.toggle('nolib', !ui.lib); document.body.classList.toggle('noside', !ui.side || ui.view === 'reqs'); $('#lib').hidden = !ui.lib; $('#t-lib').classList.toggle('on', ui.lib); $('#t-side').classList.toggle('on', ui.side);
  const n = waiting().length; for (const b of $('#tabs').children) { b.classList.toggle('on', b.dataset.v === ui.view); b.setAttribute('aria-selected', b.dataset.v === ui.view); if (b.dataset.v === 'reqs') { b.querySelector('i')?.remove(); if (n) b.append(h('i', {}, n)); } }
  $('#strip').hidden = $('#tools').hidden = ui.view !== 'model'; $('#float').hidden = ui.view !== 'model' || !flId; $('#side').hidden = !ui.side || ui.view === 'reqs' || (ui.view === 'refs' && !ui.ref); if (ui.view === 'refs' && !ui.ref) document.body.classList.add('noside');
}
const setView = (v) => { ui.view = v; if (v !== 'refs') ui.ref = ''; setTool(''); keep(); closePop(); drawAll(); };

// ---------------------------------------------------------------- 3D view (same camera as the map editor)
const canvas = $('#canvas'), view = $('#view'), renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true }); renderer.setPixelRatio(Math.min(devicePixelRatio, 2)); renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
const scene = new THREE.Scene(), stage = new THREE.Group(), extra = new THREE.Group(), helpers = new THREE.Group(); scene.add(stage, extra, helpers); scene.background = new THREE.Color('#3b3b3b');
scene.add(new THREE.HemisphereLight('#dfe9f2', '#8b8268', 1.7)); const sun = new THREE.DirectionalLight('#fff1d8', 2.4); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.02; scene.add(sun, sun.target);
const floor = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), new THREE.ShadowMaterial({ opacity: 0.35 })); floor.receiveShadow = true; floor.position.z = -0.003; helpers.add(floor); let grid = null;
const nav = { target: new THREE.Vector3(), yaw: 45, tilt: 60, dist: 5, fov: 30, ortho: false }, persp = new THREE.PerspectiveCamera(30, 1, 0.05, 500), flat = new THREE.OrthographicCamera(-1, 1, 1, -1, -500, 500), cam = () => (nav.ortho ? flat : persp), size = { w: 1, h: 1 };
const qz = new THREE.Quaternion(), qx = new THREE.Quaternion(), ZA = new THREE.Vector3(0, 0, 1), XA = new THREE.Vector3(1, 0, 0); let need = true;
function aim() { const c = cam(), q = qz.setFromAxisAngle(ZA, nav.yaw * DEG).multiply(qx.setFromAxisAngle(XA, nav.tilt * DEG)); c.quaternion.copy(q); c.position.set(0, 0, nav.dist).applyQuaternion(q).add(nav.target); const a = size.w / size.h; if (nav.ortho) { const k = nav.dist * Math.tan(nav.fov * DEG / 2); Object.assign(flat, { left: -k * a, right: k * a, top: k, bottom: -k }); } else { persp.fov = nav.fov; persp.aspect = a; persp.near = Math.max(0.005, nav.dist * 0.02); persp.far = nav.dist + 400; } c.updateProjectionMatrix(); c.updateMatrixWorld(); need = true; placePins(); }
const orbit = (x, y) => { nav.yaw -= x * 0.4; nav.tilt = Math.max(0, Math.min(180, nav.tilt - y * 0.4)); aim(); }, pan = (x, y) => { const s = 2 * nav.dist * Math.tan(nav.fov * DEG / 2) / size.h; nav.target.add(new THREE.Vector3(-x * s, y * s, 0).applyQuaternion(cam().quaternion)); aim(); }, zoom = (f) => { nav.dist = Math.min(900, Math.max(0.05, nav.dist * f)); aim(); };
const VIEWS = { 1: [0, 90], 3: [90, 90], 7: [0, 0], 9: [180, 90] }, viewAxis = (k) => { [nav.yaw, nav.tilt] = VIEWS[k]; nav.ortho = true; aim(); }, gameCam = () => { nav.yaw = 45; nav.tilt = 50; nav.ortho = true; frame(); };
const sizeOf = (g) => { const b = new THREE.Box3(), t = new THREE.Box3(); g.updateWorldMatrix(true, true); g.traverseVisible((o) => { if (o.isMesh) { if (o.isSkinnedMesh) { o.computeBoundingBox(); t.copy(o.boundingBox); } else { if (!o.geometry.boundingBox) o.geometry.computeBoundingBox(); t.copy(o.geometry.boundingBox); } b.union(t.applyMatrix4(o.matrixWorld)); } }); return b; };
function frame() { const b = sizeOf(stage); if (extra.children.length) b.union(sizeOf(extra)); if (b.isEmpty()) return; if (opt.man) b.union(sizeOf(man)); const s = b.getBoundingSphere(new THREE.Sphere()), libW = ui.lib && size.w > 900 ? 300 : 0, sideW = ui.side && size.w > 900 ? 316 : 0, free = Math.min(1, (size.w - libW - sideW) / size.h, (size.h - 160) / size.h); nav.target.copy(s.center); nav.dist = s.radius * 1.04 / Math.sin(nav.fov * DEG / 2) / Math.max(0.3, free); const shift = (libW - sideW) / 2; aim(); if (shift || 1) pan(shift, -25); }
function resize() { size.w = view.clientWidth || 1; size.h = view.clientHeight || 1; renderer.setSize(size.w, size.h, false); aim(); }
new ResizeObserver(resize).observe(view);
const mixers = new Map(), clock = new THREE.Clock(); let playing = true;
(function loop() { requestAnimationFrame(loop); const dt = Math.min(clock.getDelta(), 0.1); if (playing && mixers.size) { for (const m of mixers.values()) m.update(dt); need = true; } if (need && ui.view === 'model') { need = false; renderer.render(scene, cam()); } })();

const loader = new GLTFLoader(), bytes = (b64) => Uint8Array.from(atob(b64), (c) => c.charCodeAt(0)), gunzip = async (u) => new Response(new Blob([u]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
const pack = (a) => { if (!packs.has(a.pack)) { const p = fetch(`pack/${a.pack}.json?v=${a.pv}`).then((r) => { if (!r.ok) throw new Error(`file ${r.status}`); return r.json(); }); p.catch(() => packs.delete(a.pack)); packs.set(a.pack, p); } return packs.get(a.pack); };
const hiddenPart = (n = '') => /-(colonly|convcolonly|navmesh|noimp)/i.test(n);
async function model(a, prev) {
  const p = (await pack(a))[a.id], g = await loader.parseAsync(await gunzip(bytes(prev ? p.prev : p.cur)), ''), out = new THREE.Group(), up = new THREE.Group(); up.rotation.x = Math.PI / 2; up.add(g.scene); out.add(up); if (g.animations.length) { const m = new THREE.AnimationMixer(g.scene); for (const c of g.animations) m.clipAction(c).play(); mixers.set(out, m); }
  g.scene.traverse((o) => { if (o.isMesh) o.castShadow = o.receiveShadow = true; if (hiddenPart(o.name) || hiddenPart(o.userData.name)) o.traverse((c) => { c.visible = false; }); if (/_exterior(_\d+)?$/i.test(o.name)) o.userData.roof = true; for (const m of o.isMesh ? [o.material].flat() : []) m.userData.was = { c: m.color?.clone(), e: m.emissive?.clone() }; });
  return out;
}
const free = (g) => { for (const o of [g, ...g.children]) mixers.delete(o); g.traverse((o) => { if (o.isMesh) { o.geometry.dispose(); [o.material].flat().forEach((m) => { m.map?.dispose(); m.dispose(); }); } }); g.clear(); };
const opt = { wire: false, man: false, roof: false }; let turn = 0, beside = null, partOff = new Set(), loaded = '';
const matsOf = () => { const m = new Map(); stage.traverse((o) => { if (o.isMesh && o.visible) for (const x of [o.material].flat()) if (!m.has(x.name)) m.set(x.name, x); }); return m; };
const short = (n) => (n || 'No name').replace(/^MI_OD_/, '').replace(/_/g, ' '), partName = (o) => { while (o && !o.name) o = o.parent; return (o?.parent?.name && o.name.startsWith(`${o.parent.name}_`) && /_\d+$/.test(o.name) ? o.parent.name : o?.userData.name || o?.name) || 'model'; };
async function show() {
  const a = byId.get(ui.id), my = ++turn; free(stage); free(extra); loaded = ''; partOff = new Set(); measure = []; need = true; drawPins(); man.visible = false; if (!a) return void ($('#empty').textContent = 'Select a model in the library.');
  if (a.kind === 'todo') { $('#empty').replaceChildren(h('b', {}, `${a.name} does not exist yet`), 'Add references and notes now. Claude uses them when it makes this model.'); return; }
  $('#empty').textContent = 'Loading…';
  try { const g = await model(a); if (my !== turn) return free(g); stage.scale.set(1, 1, 1); stage.add(g); loaded = a.id; $('#empty').textContent = ''; look(); if (isTown()) { nav.yaw = 0; nav.tilt = 25; } frame(); if (isTown()) zoom(0.7); drawTools(); drawSide(); drawPins(); }
  catch (e) { if (my === turn) $('#empty').textContent = `The model does not load (${e.message}). Select it again.`; }
}
/** Applies the view options and the requested colours and size. */
function look() {
  const r = rev(ui.id), a = byId.get(ui.id); if (!a) return;
  for (const g of [stage, extra]) g.traverse((o) => { if (o.userData.roof) o.visible = opt.roof; if (o.isMesh) for (const m of [o.material].flat()) { m.wireframe = opt.wire; if (g === stage && m.userData.was?.c) { const to = r.swaps?.[m.name]; if (to && palette[to]) { m.color.set(`#${palette[to]}`); if (m.emissive && m.userData.was.e.getHex()) m.emissive.set(`#${palette[to]}`); } else { m.color.copy(m.userData.was.c); m.emissive?.copy(m.userData.was.e); } } } });
  const b = a.size, w = r.size; stage.scale.set(...(b && w ? w.map((v, i) => (v > 0 && b[i] ? v / b[i] : 1)) : [1, 1, 1]));
  const box = sizeOf(stage), s = Math.max(1.5, box.isEmpty() ? 1.5 : box.getSize(new THREE.Vector3()).length()); man.visible = opt.man && a.kind !== 'todo'; man.position.set((box.isEmpty() ? 0 : box.min.x) - 0.5, box.isEmpty() ? 0 : box.min.y + 0.2, 0);
  sun.position.set(-s, -s * 1.24, s * 1.8); const k = s * 1.6; Object.assign(sun.shadow.camera, { left: -k, right: k, top: k, bottom: -k, near: 0.01, far: s * 6 }); sun.shadow.camera.updateProjectionMatrix();
  if (grid) { helpers.remove(grid); grid.geometry.dispose(); } const n = Math.min(60, Math.ceil(s) * 2 + 2); grid = new THREE.GridHelper(n, n, '#777777', '#555555'); grid.rotation.x = Math.PI / 2; grid.position.z = -0.006; helpers.add(grid); helpers.visible = !isTown(); sun.castShadow = !isTown(); need = true;
}
const man = new THREE.Group(); { const m = new THREE.MeshStandardMaterial({ color: '#8fa5b8', roughness: 0.9 }), add = (g, x, z, r = 0) => { const o = new THREE.Mesh(g, m); o.position.set(x, 0, z); o.rotation.set(Math.PI / 2, 0, r); o.castShadow = true; man.add(o); }; add(new THREE.CapsuleGeometry(0.075, 0.68, 4, 10), -0.09, 0.42); add(new THREE.CapsuleGeometry(0.075, 0.68, 4, 10), 0.09, 0.42); add(new THREE.CapsuleGeometry(0.17, 0.36, 4, 14), 0, 1.13); add(new THREE.CapsuleGeometry(0.05, 0.5, 4, 8), -0.25, 1.12); add(new THREE.CapsuleGeometry(0.05, 0.5, 4, 8), 0.25, 1.12); add(new THREE.SphereGeometry(0.12, 16, 12), 0, 1.63); man.visible = false; scene.add(man); }
async function putBeside(what) { // 'prev' or an id
  beside = what; free(extra); extra.position.set(0, 0, 0); need = true; drawTools(); if (!what) return look(), frame(); const a = byId.get(what === 'prev' ? ui.id : what), my = turn;
  try { const g = await model(a, what === 'prev'); if (my !== turn || beside !== what) return free(g); extra.add(g); look(); const b = sizeOf(stage), c = sizeOf(extra); extra.position.x = b.isEmpty() ? 0 : b.max.x - c.min.x + Math.max(0.25, (b.max.x - b.min.x) * 0.15); extra.userData.label = what === 'prev' ? 'Version before' : a.name; frame(); drawPins(); } catch (e) { toast(`This model does not load (${e.message}).`, true); }
}

// tools: mark, ruler, draw
let tool = '', measure = [], onPin = -1; const caster = new THREE.Raycaster(), v2 = new THREE.Vector2(), v3 = new THREE.Vector3();
const hitAt = (x, y, roots = [stage]) => { v2.set(x / size.w * 2 - 1, 1 - y / size.h * 2); caster.setFromCamera(v2, cam()); return caster.intersectObjects(roots, true).find((k) => k.object.isMesh && k.object.visible && !k.object.userData.noPick && (() => { for (let o = k.object; o; o = o.parent) if (!o.visible) return false; return true; })()); };
function setTool(t) { if (tool === 'draw') endDraw(); tool = tool === t ? '' : t; if (tool === 'draw') startDraw(); if (tool !== 'rule') measure = []; view.classList.toggle('pick', tool === 'mark' || tool === 'rule'); $('#hint').textContent = { mark: isTown() ? 'Click each bad place, then write what is wrong' : 'Click the model to add a mark', rule: 'Click two points to measure', draw: '' }[tool] || ''; drawTools(); drawPins(); }
const screen = (p) => { v3.set(...p).project(cam()); return [(v3.x + 1) / 2 * size.w, (1 - v3.y) / 2 * size.h]; };
const world = (p) => p.map((c, i) => c * stage.scale.getComponent(i));
function drawPins() {
  const box = $('#pins'), ms = loaded === ui.id ? rev(ui.id).marks || [] : []; fill(box, ...ms.map((m, i) => { const b = h('button', { class: `pin ${onPin === i ? 'on' : ''}`, title: m.text || 'Mark', onclick: () => { ui.side = true; onPin = i; drawTabs(); drawPins(); const t = $(`#mark-${i}`); t?.scrollIntoView({ block: 'center' }); t?.focus(); } }, i + 1); b.p = m.at; return b; }));
  measure.forEach((p) => { const e = h('span', { class: 'pin', style: 'width:8px;height:8px;margin:-4px' }); e.w = p; box.append(e); }); if (measure.length === 2) { const [a, b] = measure, d = a.map((c, i) => Math.abs(b[i] - c)), e = h('span', { class: 'tag' }, `${Math.hypot(...d).toFixed(2)} m (x ${d[0].toFixed(2)}, y ${d[1].toFixed(2)}, z ${d[2].toFixed(2)})`); e.w = a.map((c, i) => (c + b[i]) / 2); box.append(e); }
  if (beside && extra.children.length) for (const [g, t] of [[stage, beside === 'prev' ? 'This version' : byId.get(ui.id)?.name], [extra, extra.userData.label]]) { const b = sizeOf(g), e = h('span', { class: 'tag' }, t); e.w = [(b.min.x + b.max.x) / 2, b.min.y, b.min.z]; box.append(e); } placePins();
}
let occT; function placePins() { for (const e of $('#pins').children) { const [x, y] = screen(e.w || world(e.p)); e.style.left = `${x}px`; e.style.top = `${y}px`; } clearTimeout(occT); occT = setTimeout(() => { for (const e of $('#pins').children) if (e.p) { const w = world(e.p), [x, y] = screen(w), k = hitAt(x, y); e.classList.toggle('behind', !!k && k.point.distanceTo(v3.set(...w)) > 0.03 + nav.dist * 0.006 && k.distance < v3.distanceTo(caster.ray.origin)); } }, 90); }
function clickAt(x, y) {
  if (tool !== 'mark' && tool !== 'rule') return; const k = hitAt(x, y, tool === 'rule' ? [stage, extra] : [stage]); if (!k) return toast('Click a point on the model.'); const p = k.point.toArray();
  if (tool === 'rule') { measure = measure.length === 2 ? [p] : [...measure, p]; return drawPins(); }
  const mat = [k.object.material].flat()[k.face?.materialIndex || 0] || [k.object.material].flat()[0];
  if (!edit(ui.id, (r) => { (r.marks ||= []).push({ at: p.map((c, i) => +(c / stage.scale.getComponent(i)).toFixed(3)), part: partName(k.object), material: mat?.name || '', text: '' }); want(r); })) return;
  onPin = rev(ui.id).marks.length - 1; ui.side = true; if (!isTown()) setTool(''); drawAll(); $(`#mark-${onPin}`)?.focus();
}
const isTown = () => byId.get(ui.id)?.cat === 'town';
const want = (r) => { if (r.status !== 'draft') { r.status = 'draft'; } };
const pts = new Map(); let drag = null, moved = 0;
canvas.addEventListener('contextmenu', (e) => e.preventDefault());
canvas.addEventListener('pointerdown', (e) => { document.activeElement?.blur?.(); closePop(); canvas.setPointerCapture(e.pointerId); pts.set(e.pointerId, [e.clientX, e.clientY]); moved = 0; drag = e.shiftKey || e.button === 2 ? 'pan' : e.ctrlKey || e.metaKey ? 'zoom' : 'orbit'; });
canvas.addEventListener('pointermove', (e) => { const l = pts.get(e.pointerId); if (!l) return; const x = e.clientX - l[0], y = e.clientY - l[1]; if (pts.size === 2) { const o = [...pts.entries()].find(([k]) => k !== e.pointerId)[1], d0 = Math.hypot(l[0] - o[0], l[1] - o[1]), d1 = Math.hypot(e.clientX - o[0], e.clientY - o[1]); zoom(d0 / Math.max(1, d1)); pan(x / 2, y / 2); moved = 99; } else { moved += Math.abs(x) + Math.abs(y); if (moved > 4) (drag === 'pan' ? pan : drag === 'zoom' ? (a, b) => zoom(1.01 ** b) : orbit)(x, y); } pts.set(e.pointerId, [e.clientX, e.clientY]); });
const up = (e) => { if (pts.delete(e.pointerId) && e.type === 'pointerup' && moved <= 4 && e.button === 0) clickAt(e.clientX, e.clientY); }; canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up);
canvas.addEventListener('wheel', (e) => { e.preventDefault(); const k = e.deltaMode === 1 ? 33 : 1, touch = MAC && (e.deltaX !== 0 || (e.wheelDeltaY && e.wheelDeltaY === -3 * e.deltaY)); if (touch) { if (e.ctrlKey || e.metaKey) zoom(1.012 ** e.deltaY); else if (e.shiftKey) pan(-e.deltaX, -e.deltaY); else orbit(-e.deltaX * 0.7, -e.deltaY * 0.7); } else if (e.shiftKey) pan(0, -(e.deltaY || e.deltaX) * k * 0.4); else zoom(1.2 ** (Math.sign(e.deltaY) * Math.min(1, Math.abs(e.deltaY * k) / 60))); }, { passive: false });

// drawing on the picture
const dc = $('#draw'); let strokes = [], pen = '#ff4b3a', cur = null;
function startDraw() { if (loaded !== ui.id) { tool = ''; return toast('There is no model to draw on.'); } strokes = []; dc.width = size.w * 2; dc.height = size.h * 2; dc.hidden = false; }
function endDraw() { dc.hidden = true; strokes = []; }
function ink(c, k) { c.lineCap = c.lineJoin = 'round'; for (const s of strokes) { c.strokeStyle = s.color; c.lineWidth = 3.5 * k; c.beginPath(); s.p.forEach(([x, y], i) => c[i ? 'lineTo' : 'moveTo'](x * k, y * k)); if (s.p.length === 1) c.lineTo(s.p[0][0] * k + 0.1, s.p[0][1] * k); c.stroke(); } }
const reink = () => { const c = dc.getContext('2d'); c.clearRect(0, 0, dc.width, dc.height); ink(c, 2); };
dc.onpointerdown = (e) => { dc.setPointerCapture(e.pointerId); cur = { color: pen, p: [[e.clientX, e.clientY]] }; strokes.push(cur); reink(); }; dc.onpointermove = (e) => { if (cur) { cur.p.push([e.clientX, e.clientY]); reink(); } }; dc.onpointerup = () => { cur = null; };
async function saveDrawing() {
  if (!strokes.length) return toast('Draw something first.'); renderer.render(scene, cam()); const k = renderer.domElement.width / size.w, c = h('canvas', { width: renderer.domElement.width, height: renderer.domElement.height }), x = c.getContext('2d'); x.drawImage(renderer.domElement, 0, 0); ink(x, k);
  (rev(ui.id).marks || []).forEach((m, i) => { const [a, b] = screen(world(m.at)); x.fillStyle = '#f5792a'; x.beginPath(); x.arc(a * k, b * k, 11 * k, 0, 7); x.fill(); x.fillStyle = '#1a0c02'; x.font = `700 ${12 * k}px sans-serif`; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(i + 1, a * k, b * k); });
  const L = ui.lib && size.w > 900 ? 306 : 0, R = ui.side && size.w > 900 ? 320 : 0, o = h('canvas', { width: (size.w - L - R) * k, height: (size.h - 54) * k }); o.getContext('2d').drawImage(c, -L * k, -54 * k);
  const blob = await new Promise((r) => o.toBlob(r, 'image/jpeg', 0.9)); if (await addImages([blob], { assets: [ui.id], drawing: true, note: `Drawing on ${byId.get(ui.id).name}, version ${byId.get(ui.id).ver}` })) { edit(ui.id, want); setTool('draw'); drawAll(); toast('The drawing is saved with this model.'); }
}
function drawTools() {
  const a = byId.get(ui.id), b = (i, t, on, f, dis) => h('button', { class: `icon ${on ? 'on' : ''}`, title: t, onclick: f, disabled: dis }, ico(i)), no = loaded !== ui.id && a?.kind === 'todo';
  if (tool === 'draw') return $('#tools').replaceChildren(...['#ff4b3a', '#ffd23f', '#4fc3f7', '#ffffff'].map((c) => h('button', { class: `icon ${pen === c ? 'on' : ''}`, title: 'Colour of the pen', onclick: () => { pen = c; drawTools(); } }, h('i', { class: 'sw', style: `background:${c}` }))), b('undo', 'Remove the last line', false, () => { strokes.pop(); reink(); }), h('hr'), h('button', { class: 'btn main', onclick: saveDrawing }, 'Save drawing'), h('button', { class: 'btn', onclick: () => setTool('draw') }, 'Cancel'));
  $('#tools').replaceChildren(b('pin', 'Add a mark (M)', tool === 'mark', () => setTool('mark'), no), b('pen', 'Draw on the model (D)', false, () => setTool('draw'), no), b('rule', 'Measure (L)', tool === 'rule', () => setTool('rule'), no), h('hr'),
    b('two', 'Put a model beside this one (B)', !!beside, (e) => besideMenu(e.currentTarget), no), b('man', 'Person, 1.75 m (P)', opt.man, () => flip('man')), b('roof', 'Outer walls and roof (O)', opt.roof, () => flip('roof')), b('wire', 'Wireframe (Z)', opt.wire, () => flip('wire')), h('hr'), b('eye', 'Game camera (0)', false, gameCam), ...(mixers.size ? [b(playing ? 'pause' : 'play', 'Play or stop the movement', false, () => { playing = !playing; drawTools(); })] : []), b('frame', 'Full model in view (.)', false, () => { nav.ortho = false; nav.yaw = 45; nav.tilt = 60; frame(); }));
}
const flip = (k) => { opt[k] = !opt[k]; look(); if (k === 'man') frame(); drawTools(); };
function pickModel(at, label, first, done) { const l = h('div'), q = h('input', { type: 'search', placeholder: label, oninput: () => list2() }), list2 = () => { const w = q.value.toLowerCase(); l.replaceChildren(...first, ...cat.filter((a) => (first.length || w ? a.kind !== 'todo' || !first.length : true) && `${a.id} ${a.name}`.toLowerCase().includes(w)).slice(0, 40).map((a) => h('button', { class: 'it', onclick: () => { closePop(); done(a.id); } }, thumbs[a.id] ? h('img', { src: thumbs[a.id], alt: '' }) : boxPic(a, 'box'), a.name))); }; list2(); pop(at, q, l); q.focus(); }
function besideMenu(at) { if (beside) return putBeside(null); const a = byId.get(ui.id); pickModel(at, 'Search a model to compare', a?.hasPrev ? [h('button', { class: 'it', onclick: () => { closePop(); putBeside('prev'); } }, h('b', {}, 'The version before this one'))] : [h('div', { class: 'note' }, 'Select a model with the correct size or style.')], putBeside); }

// ---------------------------------------------------------------- review panel
const area = (v, ph, on, id) => h('textarea', { value: v || '', placeholder: ph, oninput: (e) => on(e.target.value), id: id || '', 'aria-label': ph });
const later = (() => { let t; return () => { clearTimeout(t); t = setTimeout(() => { drawGrid(); drawTabs(); drawHead(); }, 400); }; })();
let headBox = null; function drawHead() { const a = byId.get(ui.id); if (a && headBox?.isConnected) headBox.replaceWith(headBox = verdict(a)); }
function verdict(a) {
  const s = status(a), r = rev(a.id), c = data.replies.get(a.id);
  return h('div', {}, h('div', { class: 'line', style: 'margin-bottom:8px;justify-content:space-between' }, badge(s), a.kind === 'todo' ? h('span', { class: 'note' }, 'Not made yet') : h('span', { class: 'note' }, a.kind === 'old' ? 'Old model' : `Version ${a.ver}`)),
    c?.text && ['question', 'working', 'ready', 'sent'].includes(s) && c.at > (r.sentAt || 0) && h('p', { class: 'reply', style: 'margin-bottom:8px' }, `Claude: ${c.text}`),
    h('div', { class: 'two' }, h('button', { class: `btn good ${s === 'ok' ? 'on' : ''}`, disabled: a.kind === 'todo', title: 'A', onclick: () => mark('ok') }, s === 'ok' ? 'Approved' : 'Approve'), h('button', { class: `btn bad ${s === 'draft' ? 'on' : ''}`, title: 'R', onclick: () => mark('draft') }, a.kind === 'todo' ? 'Request' : 'Remake')),
    s === 'draft' && h('button', { class: 'btn main', style: 'width:100%;margin-top:4px', onclick: () => send([a.id]) }, 'Send this request to Claude'));
}
function mark(st, ids = sel.size > 1 ? [...sel] : [ui.id]) { for (const id of ids) { const a = byId.get(id); if (!a || (st === 'ok' && a.kind === 'todo')) continue; const same = status(a) === st; if (!edit(id, (r) => { if (same) delete r.status; else { if (st === 'draft' && ['ready', 'ok'].includes(status(a)) && r.rounds?.length) { delete r.marks; delete r.change; delete r.tags; delete r.swaps; delete r.size; } r.status = st; r.ver = a.ver || 0; r.at = Date.now(); } })) return; } look(); drawAll(); }
function drawSide() {
  const box = $('#side'); if (ui.view === 'refs') return drawRefSide(box); const a = byId.get(ui.id); headBox = null; if (!a) return fill(box, h('p', { class: 'note' }, 'Select a model in the library.'));
  if (sel.size > 1) { const ids = [...sel]; let t = ''; return fill(box, h('h2', {}, `${ids.length} models selected`), h('p', { class: 'note' }, ids.map((i) => byId.get(i)?.name).join(', ')), h('div', { class: 'two' }, h('button', { class: 'btn good', onclick: () => mark('ok') }, 'Approve all'), h('button', { class: 'btn bad', onclick: () => mark('draft') }, 'Remake all')), h('div', { class: 'two' }, h('button', { class: 'btn', onclick: () => setUse(ids, true) }, 'Interactable'), h('button', { class: 'btn', onclick: () => setUse(ids, false) }, 'Not interactable')), h('section', {}, h('h3', {}, 'One note for all of them'), area('', 'What must change', (v) => { t = v; }), h('button', { class: 'btn main', onclick: () => { if (!t.trim()) return toast('Write the note first.'); for (const id of ids) if (!edit(id, (r) => { r.change = [r.change, t.trim()].filter(Boolean).join('\n'); want(r); })) return; toast(`The note is on ${ids.length} models.`); drawAll(); } }, 'Add the note')), h('button', { class: 'link', onclick: () => { sel.clear(); drawAll(); } }, 'Clear the selection')); }
  const r = rev(a.id), change = (f) => { undo = null; edit(a.id, (x) => { f(x); want(x); }); later(); }, mats = loaded === a.id ? [...matsOf().keys()] : [], last = r.rounds?.at(-1), s = status(a);
  headBox = verdict(a);
  fill(box, h('div', {}, h('h2', {}, a.name), h('p', { class: 'note' }, [a.id, ...a.places.map((p) => LOC[p] || p)].join(', '))), headBox,
    h('section', {}, h('h3', {}, a.kind === 'todo' ? 'What you want' : 'What must change', undo?.id === a.id ? h('button', { class: 'link', onclick: () => { edit(a.id, (x) => Object.assign(x, undo.old)); undo = null; look(); drawAll(); } }, 'Undo reset') : REQ.some((k) => k !== 'status' && has(r[k])) && h('button', { class: 'link', id: 'reset', title: 'Clears the text, problems, marks, colours and size of this request', onclick: () => resetReq(a.id) }, 'Reset')), a.kind !== 'todo' && h('button', { class: 'pick1', id: 'f-tags', onclick: (e) => tagMenu(e.currentTarget, a.id) }, r.tags?.length ? r.tags.join(', ') : 'Type of problem (optional)'), area(r.change, a.kind === 'todo' ? 'Shape, colours, details, mood' : 'Example: the back is too straight, make it lower and softer', (v) => change((x) => { x.change = v; }), 'f-change'), area(r.keepIt, 'What must stay the same (optional)', (v) => change((x) => { x.keepIt = v; }), 'f-keep')),
    a.cat !== 'town' && useBox(a, r),
    a.kind !== 'todo' && h('section', {}, h('h3', {}, 'Marks', h('button', { class: 'btn', onclick: () => setTool('mark') }, 'Add a mark')), (r.marks || []).map((m, i) => h('div', { class: 'mark', onpointerenter: () => { onPin = i; drawPins(); }, onpointerleave: () => { onPin = -1; drawPins(); } }, h('span', { class: 'num icon' }, i + 1), area(m.text, 'What is wrong here', (v) => change((x) => { x.marks[i].text = v; }), `mark-${i}`), h('button', { class: 'x', title: 'Remove the mark', onclick: () => { change((x) => x.marks.splice(i, 1)); drawSide(); drawPins(); } }, ico('x')), h('small', {}, [m.part, short(m.material)].join(', ')))), !r.marks?.length && h('p', { class: 'note' }, 'A mark shows Claude the exact point and part.')),
    mats.length > 0 && h('section', {}, h('h3', {}, 'Colours'), h('p', { class: 'note' }, 'Click a colour to try a different one. The change goes in the request.'), mats.map((m) => { const to = r.swaps?.[m], c = matsOf().get(m).userData.was?.c; return h('button', { class: 'mat', onclick: (e) => swapMenu(e.currentTarget, m) }, h('i', { class: 'sw', style: `background:${to ? `#${palette[to]}` : c ? `#${c.getHexString()}` : '#888'}` }), h('span', {}, to ? `${short(m)} → ${short(to)}` : short(m))); })),
    a.size && h('section', {}, h('h3', {}, 'Size in metres', r.size && h('button', { class: 'link', onclick: () => { change((x) => { delete x.size; }); look(); drawPins(); drawSide(); } }, 'Reset')), h('div', { class: 'xyz' }, ['Width', 'Depth', 'Height'].map((t, i) => h('label', {}, t, h('input', { type: 'number', min: '0.01', step: '0.05', value: (r.size || a.size)[i], onchange: (e) => { const v = +e.target.value; if (!(v > 0)) { e.target.value = (r.size || a.size)[i]; return; } change((x) => { x.size = [...(x.size || a.size)]; x.size[i] = v; if (x.size.every((q, j) => q === a.size[j])) delete x.size; }); look(); drawPins(); } }))))),
    last && h('details', {}, h('summary', {}, `Requests before (${r.rounds.length})`), [...r.rounds].reverse().map((o) => h('p', {}, h('b', {}, `${day(o.at)}, version ${o.ver}: `), brief(o) || 'No text'))),
    h('section', {}, h('h3', {}, 'Facts'), a.note && h('p', {}, a.note), h('p', { class: 'note' }, [a.tris && `${a.tris.toLocaleString()} triangles${a.max ? ` (limit ${a.max.toLocaleString()})` : ''}`, a.batch && `batch ${a.batch}`, a.made && `made ${day(a.made * 1000)}`].filter(Boolean).join(', ')), a.warn?.map((w) => h('p', { class: 'note' }, `Check: ${w}`)), h('button', { class: 'link', onclick: () => copy(text([a.id])) }, 'Copy this request as text'), a.custom && s !== 'sent' && h('button', { class: 'link', style: 'margin-left:12px', onclick: () => { data.reviews.delete(a.id); touch('reviews', a.id); ui.id = cat[0].id; redraw(); show(); drawAll(); } }, 'Delete this request')));
}
const REQ = ['change', 'tags', 'keepIt', 'marks', 'swaps', 'size', 'status'], has = (v) => (v && typeof v === 'object' ? Object.keys(v).length > 0 : !!v); let undo = null;
function resetReq(id) { const old = {}; if (!edit(id, (x) => { for (const k of REQ) if (k !== 'status' || x.status === 'draft') { if (k in x) old[k] = clean(x[k]); delete x[k]; } })) return; undo = { id, old }; onPin = -1; look(); drawAll(); }
function tagMenu(at, id) { const row = () => TAGS.map((t) => { const on = !!rev(id).tags?.includes(t); return h('button', { class: `it tick ${on ? 'on' : ''}`, 'aria-pressed': String(on), onclick: () => { undo = null; if (!edit(id, (x) => { x.tags = on ? x.tags.filter((y) => y !== t) : [...(x.tags || []), t]; want(x); })) return; box.replaceChildren(...row()); drawAll(); } }, h('i', {}, on ? '✓' : ''), t); }), box = h('div', {}); box.replaceChildren(...row()); pop(at, box); }
/** "Interactable" is not part of a remake request: it does not change the status. */
function setUse(ids, on) { for (const id of ids) if (!edit(id, (x) => { if (on) x.use = { range: 6, ...x.use }; else delete x.use; })) return; drawAll(); }
function useBox(a, r) { return h('section', {}, h('label', { class: 'check' }, h('input', { type: 'checkbox', id: 'f-use', checked: !!r.use, onchange: (e) => setUse([a.id], e.target.checked) }), h('b', {}, 'Interactable'), h('span', { class: 'note' }, 'The player can click it')),
  r.use && area(r.use.does, 'What happens on a click? Example: opens the drawer', (v) => { edit(a.id, (x) => { x.use = { ...x.use, does: v }; }); }, 'f-does'), r.use && h('label', { class: 'line note' }, h('span', { style: 'flex:1' }, 'The player must be this close (m, 0 = no limit)'), h('input', { type: 'number', id: 'f-range', min: '0', max: '50', step: '0.5', style: 'width:70px', value: r.use.range ?? 6, onchange: (e) => { const v = Math.min(50, Math.max(0, +e.target.value || 0)); e.target.value = v; edit(a.id, (x) => { x.use = { ...x.use, range: v }; }); } }))); }
function swapMenu(at, m) { const set = (to) => { closePop(); edit(ui.id, (r) => { r.swaps = { ...r.swaps }; if (to) r.swaps[m] = to; else delete r.swaps[m]; want(r); }); look(); drawAll(); }, name = h('div', { class: 'note' }, 'Colours of the game palette'); pop(at, name, h('div', { class: 'sws' }, Object.entries(palette).map(([n, c]) => h('button', { class: 'sw', style: `background:#${c}`, title: short(n), 'aria-label': short(n), onclick: () => set(n), onpointerenter: () => { name.textContent = short(n); } }))), h('button', { class: 'btn', onclick: () => set('') }, 'Original colour')); }

// ---------------------------------------------------------------- requests
const refLine = (r) => [r.drawing ? 'drawing' : 'reference', r.note, ...(r.points || []).map((p, i) => `(${i + 1}) ${p.text}`)].filter(Boolean).join(': ');
const brief = (r) => [r.tags?.join(', '), r.change, r.keepIt && `Keep: ${r.keepIt}`, ...(r.marks || []).filter((m) => m.text).map((m, i) => `${i + 1}. ${m.text}`), r.swaps && Object.entries(r.swaps).map(([a, b]) => `${short(a)} → ${short(b)}`).join(', '), r.size && `Size ${r.size.join(' × ')} m`].filter(Boolean).join('. ');
const text = (ids) => ids.map((id) => { const a = byId.get(id), r = rev(id); return [`${a.name} (${id})`, r.tags?.length && `Problem: ${r.tags.join(', ')}`, r.change && `Change: ${r.change}`, r.keepIt && `Keep: ${r.keepIt}`, ...(r.marks || []).map((m, i) => `Mark ${i + 1} at ${m.at.join(', ')} on ${m.part} (${short(m.material)}): ${m.text}`), ...Object.entries(r.swaps || {}).map(([x, y]) => `Colour: ${short(x)} becomes ${short(y)}`), r.size && `Size: ${r.size.join(' x ')} m`, ...refsOf(id).map(([k, f]) => `Image ${k}: ${refLine(f)}`)].filter(Boolean).join('\n'); }).join('\n\n');
async function copy(t, ok = 'The text is on the clipboard.') { try { await navigator.clipboard.writeText(t); toast(ok); } catch { pop($('#tabs'), h('div', { class: 'note' }, 'Copy this text:'), h('textarea', { value: t, readOnly: true, onfocus: (e) => e.target.select() })); } }
async function sendUse(ids) {
  const line = `Model review page: update the list of interactable models for Godot. ${ids.length} models. The details are in this page's database (reviews/ID, field use). Follow /mnt/project-files/model_review/HOW_TO_PROCESS.md.`, c = comments; await flush();
  if (db && c) try { if (await c.canSendToClaude() === 'available') { await c.sendToClaude({ anchor: await c.anchorFor($('#tabs')), text: line }); return toast('Claude has the list of interactable models.'); } } catch (e) { if (e.code === 'consent_required') return toast('Nothing was sent. Press the button again and allow the comment.', true); }
  copy('Update the list of interactable models for Godot from the model review page.', 'This page cannot call Claude now. The text is on the clipboard: paste it in the project chat.');
}
async function send(ids) {
  if (!ids.length) return; const bare = ids.filter((i) => !brief(rev(i)) && !refsOf(i).length); if (bare.length) { ui.id = bare[0]; ui.view = 'model'; ui.side = true; show(); drawAll(); return toast(`${byId.get(bare[0]).name}: write what must change, or add a mark or a reference.`, true); }
  const c = comments, msg = `Model review page: ${ids.length} remake request${ids.length > 1 ? 's' : ''}. Assets: ${ids.slice(0, 90).join(', ')}${ids.length > 90 ? ' and more (status "sent")' : ''}. The details are in this page's database (reviews/ID, refs). Follow /mnt/project-files/model_review/HOW_TO_PROCESS.md.`;
  const now = Date.now(), before = ids.map((i) => clean(rev(i))); let how = ''; const el = $('#tabs');
  for (const id of ids) edit(id, (r) => { r.status = 'sent'; r.sentAt = now; r.ver = byId.get(id).ver || 0; const { tags, change, keepIt, marks, swaps, size: sz } = r; r.rounds = [...(r.rounds || []), clean({ at: now, ver: r.ver, tags, change, keepIt, marks, swaps, size: sz })].slice(-12); });
  drawAll(); clearTimeout(saveT);
  if (db && c) try { if (await c.canSendToClaude() === 'available') { const anchor = await c.anchorFor(el); await flush(); await c.sendToClaude({ anchor, text: msg }); how = 'sent'; } } catch (e) { if (e.code === 'consent_required') { ids.forEach((id, i) => { data.reviews.set(id, before[i]); touch('reviews', id); }); drawAll(); return toast('Nothing was sent, because the page has no permission to write a comment. Press Send again and allow it.', true); } }
  await flush(); if (how) toast(`Claude has ${ids.length} request${ids.length > 1 ? 's' : ''}. The status changes here when the new version is ready.`); else pop(el, h('b', {}, 'One more step'), h('p', { class: 'note' }, db ? 'The requests are saved, but this page cannot call Claude now. Paste this line in the project chat:' : 'This copy of the page cannot reach Claude. Paste this text in the project chat:'), h('textarea', { value: db ? `Do the remake requests on the model review page: ${ids.join(', ')}` : text(ids), readOnly: true, onfocus: (e) => e.target.select() }), h('button', { class: 'btn main', onclick: () => copy(db ? `Do the remake requests on the model review page: ${ids.join(', ')}` : text(ids)) }, 'Copy'));
}
function drawPage() {
  $('#refs').hidden = ui.view !== 'refs'; $('#reqs').hidden = ui.view !== 'reqs'; if (ui.view === 'refs') return drawRefs(); if (ui.view !== 'reqs') return;
  const n = {}; for (const a of cat) (n[status(a)] ||= []).push(a); const w = n.draft || [], box = $('#reqs'), top = box.scrollTop;
  fill(box, h('div', { class: 'head' }, h('h1', {}, w.length ? `${w.length} request${w.length > 1 ? 's' : ''} to send` : 'No requests to send'), w.length > 0 && h('button', { class: 'btn', onclick: () => copy(text(w.map((a) => a.id))) }, 'Copy as text'), w.length > 0 && h('button', { class: 'btn main', onclick: () => send(w.map((a) => a.id)) }, 'Send all to Claude')),
    h('div', { class: 'bars' }, ['ok', 'ready', 'question', 'working', 'sent', 'draft'].map((s) => h('i', { class: `s-${s}`, style: `width:${(n[s]?.length || 0) / cat.length * 100}%` }))), h('div', { class: 'legend' }, Object.keys(ST).filter((s) => n[s]).map((s) => h('span', {}, badge(s), ` ${n[s].length}`)), h('span', {}, `${cat.filter((a) => a.kind === 'new' && a.batch).length} new models of ${cat.filter((a) => a.batch).length} planned`)),
    (() => { const u = cat.filter((a) => rev(a.id).use); return u.length > 0 && h('div', { class: 'line useline' }, h('span', { style: 'flex:1' }, `${u.length} interactable model${u.length > 1 ? 's' : ''}: ${u.slice(0, 6).map((a) => a.name).join(', ')}${u.length > 6 ? '…' : ''}`), h('button', { class: 'btn', onclick: () => sendUse(u.map((a) => a.id)) }, 'Send the list to Claude for Godot')); })(),
    !Object.keys(n).some((s) => s !== 'none') && h('div', { class: 'nothing' }, 'Select a model, press Remake, and say what must change. The request then waits here until you send it.'),
    ['question', 'ready', 'draft', 'working', 'sent', 'ok'].filter((s) => n[s]).map((s) => [h('h3', {}, badge(s)), n[s].map((a) => h('button', { class: 'req', onclick: () => { ui.view = 'model'; ui.side = true; sel.clear(); ui.id = a.id; keep(); show(); drawAll(); } }, pic(a), h('div', {}, h('b', {}, a.name), h('p', {}, (s === 'question' && data.replies.get(a.id)?.text) || brief(rev(a.id)) || (s === 'ok' ? '' : 'No text yet'))), h('span', { class: 'note' }, `${refsOf(a.id).length} images`)))])); box.scrollTop = top;
}

// ---------------------------------------------------------------- references
const blobUrl = new Map(); const src = (id) => { const r = data.refs.get(id); if (r.blob) return `/_blob/${r.blob}`; if (!blobUrl.has(id) && idb) { blobUrl.set(id, ''); idbDo('blobs', (s) => s.get(id)).then((b) => { if (b) { blobUrl.set(id, URL.createObjectURL(b)); drawStrip(); drawPage(); } }); } return blobUrl.get(id) || 'data:image/gif;base64,R0lGODlhAQABAAAAACw='; };
const lab = (c) => { const f = [0, 2, 4].map((i) => parseInt(c.slice(i, i + 2), 16) / 255).map((v) => (v > 0.04045 ? ((v + 0.055) / 1.055) ** 2.4 : v / 12.92)), g = [(f[0] * 0.4124 + f[1] * 0.3576 + f[2] * 0.1805) / 0.9505, f[0] * 0.2126 + f[1] * 0.7152 + f[2] * 0.0722, (f[0] * 0.0193 + f[1] * 0.1192 + f[2] * 0.9505) / 1.089].map((t) => (t > 0.008856 ? Math.cbrt(t) : 7.787 * t + 16 / 116)); return [116 * g[1] - 16, 500 * (g[0] - g[1]), 200 * (g[1] - g[2])]; }, far = (a, b) => Math.hypot(...a.map((v, i) => v - b[i]));
const nearest = (c) => { const l = lab(c); return Object.entries(palette).filter(([n]) => !/^(Glow|Neon|Glass|Screen)/.test(n)).map(([n, x]) => [n, far(l, lab(x))]).sort((a, b) => a[1] - b[1])[0]?.[0]; };
function colorsOf(im) { const c = h('canvas', { width: 60, height: 60 }), x = c.getContext('2d'); x.drawImage(im, 0, 0, 60, 60); const d = x.getImageData(0, 0, 60, 60).data, m = new Map(); for (let i = 0; i < d.length; i += 4) { if (d[i + 3] < 128) continue; const k = (d[i] >> 5) * 64 + (d[i + 1] >> 5) * 8 + (d[i + 2] >> 5), o = m.get(k) || [0, 0, 0, 0]; o[0]++; for (let j = 0; j < 3; j++) o[j + 1] += d[i + j]; m.set(k, o); } const out = []; for (const o of [...m.values()].sort((a, b) => b[0] - a[0])) { const x2 = o.slice(1).map((v) => Math.round(v / o[0]).toString(16).padStart(2, '0')).join(''); if (out.every((y) => far(lab(y), lab(x2)) > 16)) out.push(x2); if (out.length === 6) break; } return out; }
async function addImages(files, extraData = {}) {
  if (!ready) return toast('Wait until the saved reviews are here.', true), false; files = [...files].filter((f) => f.type.startsWith('image/')); if (!files.length) return toast('Only images work as references. If you dragged a picture from a website, copy the picture and paste it here.', true), false; let n = 0; setSave('Uploading…');
  for (const f of files) try {
    const u = URL.createObjectURL(f), im = new Image(); im.src = u; await im.decode(); const k = Math.min(1, 2000 / Math.max(im.naturalWidth, im.naturalHeight)), c = h('canvas', { width: Math.max(1, Math.round(im.naturalWidth * k)), height: Math.max(1, Math.round(im.naturalHeight * k)) }), x = c.getContext('2d'); x.fillStyle = '#fff'; x.fillRect(0, 0, c.width, c.height); x.drawImage(im, 0, 0, c.width, c.height); URL.revokeObjectURL(u);
    const blob = await new Promise((r) => c.toBlob(r, 'image/jpeg', 0.88)), id = `r${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`, doc = { at: Date.now(), w: c.width, h: c.height, note: (f.name || '').replace(/\.\w+$/, '').replace(/^(image|screenshot|schermata).*$/i, ''), assets: [], places: [], points: [], colors: colorsOf(im), ...clean(extraData) };
    if (db && assetsApi) doc.blob = (await assetsApi.upload(blob)).id; else if (db) throw new Error('uploads are not available in this view'); else if (idb) await idbDo('blobs', (s) => s.put(blob, id)); data.refs.set(id, doc); touch('refs', id); n++;
  } catch (e) { toast(`One image was not added: ${e.message || e.code || 'the browser cannot read it'}.`, true); }
  if (!n) setSave(db ? 'Saved' : 'Saved in this browser only'); else if (!extraData.drawing) toast(`${n} image${n > 1 ? 's' : ''} added.`); drawAll(); return n > 0;
}
const target = () => (ui.view === 'model' && byId.has(ui.id) ? { assets: sel.size > 1 ? [...sel] : [ui.id] } : {});
let fileFor = {}; const askFiles = () => { fileFor = target(); $('#file').click(); }; $('#file').onchange = (e) => { addImages(e.target.files, fileFor); e.target.value = ''; };
addEventListener('paste', (e) => { const f = [...(e.clipboardData?.files || [])]; if (f.length) { e.preventDefault(); addImages(f, target()); } });
addEventListener('dragover', (e) => { e.preventDefault(); if ([...e.dataTransfer.types].some((t) => t === 'Files' || t === 'text/uri-list')) $('#drop').hidden = false; }); addEventListener('dragleave', (e) => { if (!e.relatedTarget) $('#drop').hidden = true; }); addEventListener('drop', (e) => { e.preventDefault(); $('#drop').hidden = true; addImages(e.dataTransfer.files, target()); });
function drawStrip() {
  const a = byId.get(ui.id); if (!a) return; const own = refsOf(a.id), wide = [...data.refs.entries()].filter(([, r]) => !r.assets?.includes(a.id) && (r.places?.includes(STYLE) || r.places?.some((p) => a.places.includes(p))));
  $('#strip').replaceChildren(h('button', { class: 'addref', onclick: askFiles }, ico('img'), h('span', {}, 'Add references'), h('small', {}, 'Paste, drop or click')), ...[...own, ...wide].map(([id, r]) => h('button', { class: 'ref', title: `${r.note || 'Reference'}\nClick: put it on the model view. Double-click: open it.`, onclick: () => floatRef(id), ondblclick: () => { ui.view = 'refs'; ui.ref = id; drawAll(); } }, h('img', { src: src(id), alt: r.note || 'Reference', draggable: false }), (r.drawing || !own.some((o) => o[0] === id)) && h('small', {}, r.drawing ? 'Drawing' : r.places.includes(STYLE) ? 'Game style' : LOC[r.places.find((p) => a.places.includes(p))]))));
}
const fl = $('#float'); fl.append(h('i', { class: 'grip' }));
const closeFloat = () => { flId = ''; fl.hidden = true; };
function floatRef(id) { if (flId === id) return closeFloat(); flId = id; const r = data.refs.get(id); fl.hidden = false; fl.querySelector('img').src = src(id); fl.querySelector('span').textContent = r.note || 'Reference'; }
fl.querySelector('button').append(ico('x')); fl.querySelector('button').onclick = () => closeFloat(); fl.querySelector('input').oninput = (e) => { fl.querySelector('img').style.opacity = e.target.value / 100; };
const dragBy = (e, f) => { e.preventDefault(); let x = e.clientX, y = e.clientY; const mv = (m) => { f(m.clientX - x, m.clientY - y); x = m.clientX; y = m.clientY; }, end = () => { removeEventListener('pointermove', mv); removeEventListener('pointerup', end); }; addEventListener('pointermove', mv); addEventListener('pointerup', end); };
fl.querySelector('header').onpointerdown = (e) => { if (!e.target.closest('input,button')) dragBy(e, (x, y) => { fl.style.left = `${Math.max(0, fl.offsetLeft + x)}px`; fl.style.top = `${Math.max(0, fl.offsetTop + y)}px`; }); }; fl.querySelector('.grip').onpointerdown = (e) => dragBy(e, (x, y) => { fl.style.width = `${fl.offsetWidth + x}px`; fl.style.height = `${fl.offsetHeight + y}px`; });
let wallF = '';
const editRef = (id, f) => { const r = data.refs.get(id); if (!r) return; f(r); touch('refs', id); };
function linkRef(id, asset) { editRef(id, (r) => { r.assets = r.assets.includes(asset) ? r.assets.filter((x) => x !== asset) : [...r.assets, asset]; }); drawAll(); }
function drawRefs() {
  const box = $('#refs'), r = data.refs.get(ui.ref), top = box.scrollTop; if (ui.ref && !r) ui.ref = '';
  if (r) { const big = h('div', { class: 'big', onclick: (e) => { if (e.target.tagName !== 'IMG') return; const b = e.target.getBoundingClientRect(); editRef(ui.ref, (x) => (x.points ||= []).push({ x: +((e.clientX - b.left) / b.width).toFixed(4), y: +((e.clientY - b.top) / b.height).toFixed(4), text: '' })); ui.side = true; drawAll(); $(`#pt-${r.points.length - 1}`)?.focus(); } }, h('img', { src: src(ui.ref), alt: r.note || 'Reference' }), (r.points || []).map((p, i) => h('button', { class: 'pin', style: `left:${p.x * 100}%;top:${p.y * 100}%`, onclick: () => $(`#pt-${i}`)?.focus() }, i + 1))); return fill(box, h('div', { class: 'head' }, h('button', { class: 'btn', onclick: () => { ui.ref = ''; drawAll(); } }, 'All references'), h('span', { class: 'note grow' }, 'Click the picture to point at a detail. Click models in the library to link them.')), big); }
  const all = [...data.refs.entries()].sort((a, b) => b[1].at - a[1].at), see = all.filter(([, x]) => !wallF || (wallF === 'free' ? !x.assets?.length && !x.places?.length : wallF === 'draw' ? x.drawing : x.places?.includes(wallF)));
  fill(box, h('div', { class: 'head' }, h('h1', {}, 'References'), h('button', { class: 'btn main', onclick: askFiles }, 'Add images')), all.length > 0 && h('div', { class: 'chips', style: 'margin-bottom:12px' }, [['', 'All'], [STYLE, 'Game style'], ['free', 'Not linked'], ['draw', 'Drawings'], ...Object.entries(LOC).filter(([k]) => all.some(([, x]) => x.places?.includes(k)))].map(([k, t]) => h('button', { class: `chip ${wallF === k ? 'on' : ''}`, onclick: () => { wallF = k; drawRefs(); } }, t))),
    see.length ? h('div', { class: 'wall' }, see.map(([id, x]) => h('button', { onclick: () => { ui.ref = id; ui.side = true; drawAll(); } }, h('img', { src: src(id), alt: x.note || 'Reference', loading: 'lazy', width: x.w, height: x.h, style: 'height:auto' }), h('span', {}, x.note || (x.places?.includes(STYLE) ? 'Game style' : x.assets?.map((i) => byId.get(i)?.name).join(', ')) || 'Not linked')))) : h('div', { class: 'nothing' }, all.length ? 'No images with this filter.' : 'Paste, drop or select images: screenshots of other games, photos, sketches. Then link each one to models, to a place, or to the style of the full game.')); box.scrollTop = top;
}
function drawRefSide(box) {
  const id = ui.ref, r = data.refs.get(id); if (!r) return fill(box, ); const chip = (t, on, f) => h('button', { class: `chip ${on ? 'on' : ''}`, onclick: f }, t);
  fill(box, h('h2', {}, r.drawing ? 'Drawing' : 'Reference'), area(r.note, 'What to take from this picture', (v) => editRef(id, (x) => { x.note = v; }), 'ref-note'),
    h('section', {}, h('h3', {}, 'Models', h('button', { class: 'btn', onclick: (e) => pickModel(e.currentTarget, 'Search a model', [], (a) => linkRef(id, a)) }, 'Link a model')), h('div', { class: 'chips' }, (r.assets || []).map((a) => h('button', { class: 'chip', title: 'Remove the link', onclick: () => linkRef(id, a) }, byId.get(a)?.name || a, ' ×'))), !r.assets?.length && h('p', { class: 'note' }, 'No model is linked.')),
    h('section', {}, h('h3', {}, 'Use it for all models of'), h('div', { class: 'chips' }, [[STYLE, 'Full game style'], ...Object.entries(LOC)].map(([k, t]) => chip(t, r.places?.includes(k), () => { editRef(id, (x) => { x.places = x.places?.includes(k) ? x.places.filter((y) => y !== k) : [...(x.places || []), k]; }); drawAll(); })))),
    r.points?.length > 0 && h('section', {}, h('h3', {}, 'Details'), r.points.map((p, i) => h('div', { class: 'mark' }, h('span', { class: 'num icon' }, i + 1), area(p.text, 'What is good or bad here', (v) => editRef(id, (x) => { x.points[i].text = v; }), `pt-${i}`), h('button', { class: 'x', title: 'Remove', onclick: () => { editRef(id, (x) => x.points.splice(i, 1)); drawAll(); } }, ico('x'))))),
    r.colors?.length > 0 && h('section', {}, h('h3', {}, 'Colours in the picture'), r.colors.map((c) => { const n = nearest(c); return h('div', { class: 'mat', style: 'grid-template-columns:22px 22px 1fr' }, h('i', { class: 'sw', style: `background:#${c}` }), h('i', { class: 'sw', style: `background:#${palette[n]}` }), h('span', { class: 'note' }, `Nearest: ${short(n)}`)); })),
    h('section', {}, (() => { let sure = false; return h('button', { class: 'link', onclick: async (e) => { if (!sure) { sure = true; e.target.textContent = 'Click again to delete the image'; return; } data.refs.delete(id); touch('refs', id); ui.ref = ''; if (flId === id) closeFloat(); drawAll(); try { if (r.blob) await assetsApi?.delete(r.blob); else if (idb) await idbDo('blobs', (s) => s.delete(id)); } catch { /* the picture stays in storage, but nothing uses it */ } } }, 'Delete this image'); })()));
}

// ---------------------------------------------------------------- small menus, keys, start
function pop(at, ...kids) { const p = $('#pop'), b = at.getBoundingClientRect(); p.className = 'panel'; p.replaceChildren(...kids.filter(Boolean)); p.hidden = false; const r = p.getBoundingClientRect(); p.style.left = `${Math.max(8, Math.min(b.left, innerWidth - r.width - 8))}px`; p.style.top = `${Math.max(8, Math.min(b.bottom + 6, innerHeight - r.height - 8))}px`; } const closePop = () => { $('#pop').hidden = true; };
addEventListener('pointerdown', (e) => { if (!$('#pop').hidden && !e.target.closest('#pop')) closePop(); }, true);
const KEYS = [['← →', 'Model before, model after'], ['A', 'Approve'], ['R', 'Remake'], ['M', 'Add a mark'], ['D', 'Draw on the model'], ['L', 'Measure'], ['B', 'Put a model beside this one'], ['P', 'Person, 1.75 m'], ['O', 'Outer walls and roof'], ['Z', 'Wireframe'], ['1, 3, 7, 9', 'Front, right, top, back'], ['5', 'Perspective or orthographic'], ['0', 'Game camera'], ['.', 'Full model in view'], ['T, N', 'Hide the library, hide the review panel'], ['Drag', 'Turn the view'], ['Shift + drag', 'Move the view'], ['Wheel or pinch', 'Zoom'], ['Two fingers', 'Turn the view (trackpad)'], [MAC ? 'Cmd + click' : 'Ctrl + click', 'Select more than one model'], [MAC ? 'Cmd + V' : 'Ctrl + V', 'Paste a reference']];
function help() { const a = $('#t-help'); pop(a, h('div', { class: 'keys' }, KEYS.map(([k, t]) => [h('b', {}, k), h('span', {}, t)])), h('div', { class: 'note' }, `Models in this page: ${day(builtAt * 1000)}`)); $('#pop').classList.add('wide'); const p = $('#pop'); p.style.left = `${innerWidth - p.offsetWidth - 10}px`; }
function toggle(k) { ui[k] = !ui[k]; keep(); drawTabs(); drawSide(); }
addEventListener('keydown', (e) => {
  if (e.key === 'Escape') { if (!$('#pop').hidden) return closePop(); if (document.activeElement?.matches?.('input,textarea')) return document.activeElement.blur(); if (tool) return setTool(''); if (ui.ref) { ui.ref = ''; return drawAll(); } if (sel.size) { sel.clear(); drawAll(); } return; }
  if (e.target.matches?.('input,textarea,select') || e.metaKey || e.ctrlKey || e.altKey) return; const k = e.code.startsWith('Numpad') ? { NumpadDecimal: '.' }[e.code] || e.code.slice(6) : e.key.toLowerCase(), m = ui.view === 'model';
  const f = { t: () => toggle('lib'), n: () => toggle('side'), '?': help, ...(m && { arrowright: () => step(1), arrowleft: () => step(-1), a: () => mark('ok'), r: () => mark('draft'), m: () => setTool('mark'), d: () => setTool('draw'), l: () => setTool('rule'), b: () => besideMenu($('#tools')), p: () => flip('man'), o: () => flip('roof'), z: () => flip('wire'), 1: () => viewAxis(1), 3: () => viewAxis(3), 7: () => viewAxis(7), 9: () => viewAxis(9), 5: () => { nav.ortho = !nav.ortho; aim(); }, 0: gameCam, '.': frame }) }[k]; if (f) { e.preventDefault(); f(); }
});
$('#t-lib').append(ico('lib')); $('#t-side').append(ico('side')); $('#add').append(ico('plus')); $('#t-lib').onclick = () => toggle('lib'); $('#t-side').onclick = () => toggle('side'); $('#t-help').onclick = help; $('#q').oninput = (e) => { ui.q = e.target.value; keep(); drawGrid(); }; for (const b of $('#tabs').children) b.onclick = () => setView(b.dataset.v);
$('#add').onclick = (e) => { const n = h('input', { placeholder: 'Name of the new model' }), c = h('select', {}, [...new Set(cat.map((a) => a.cat))].map((x) => h('option', { value: x }, words(x)))), p = h('select', {}, h('option', { value: '' }, 'No place'), Object.entries(LOC).map(([k, t]) => h('option', { value: k }, t))), go = () => { const name = n.value.trim(), id = name.toLowerCase().normalize('NFD').replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, ''); if (!id) return n.focus(); if (byId.has(id)) { closePop(); choose(id); return toast('This model is already in the library.'); } if (!edit(id, (r) => { r.custom = { name, cat: c.value, places: p.value ? [p.value] : [] }; r.status = 'draft'; r.ver = 0; })) return; closePop(); mergeCustom(); cat.sort(order); ui.view = 'model'; Object.assign(ui, { q: '', st: '', cat: '', place: '' }); fillSelects(); choose(id); }; n.onkeydown = (k) => k.key === 'Enter' && go(); pop(e.currentTarget, h('b', {}, 'Ask for a new model'), n, c, p, h('button', { class: 'btn main', onclick: go }, 'Add')); n.focus(); };
let cats = []; const order = (a, b) => cats.indexOf(a.cat) - cats.indexOf(b.cat) || a.name.localeCompare(b.name);
/** Used by the build: a picture of one model, 200 x 150, no background. */
globalThis.odThumb = async (id) => { const g = await model(byId.get(id)), keepBg = scene.background; free(stage); stage.scale.set(1, 1, 1); stage.add(g); ui.id = id; opt.roof = !/room/.test(byId.get(id).cat); look(); opt.roof = false; helpers.visible = false; scene.background = null; Object.assign(size, { w: 400, h: 300 }); renderer.setPixelRatio(1); renderer.setSize(400, 300, false); Object.assign(nav, { yaw: 45, tilt: 62, ortho: false }); const s = sizeOf(stage).getBoundingSphere(new THREE.Sphere()); nav.target.copy(s.center); nav.dist = s.radius * 0.98 / Math.sin(nav.fov * DEG / 2); aim(); renderer.render(scene, cam()); const c = h('canvas', { width: 200, height: 150 }); c.getContext('2d').drawImage(canvas, 0, 0, 200, 150); helpers.visible = true; scene.background = keepBg; return c.toDataURL('image/webp', 0.8); };
try {
  const c = await (await fetch('catalog.json')).json(); cat = c.assets; palette = c.palette; builtAt = c.built; cats = c.cats; for (const a of cat) byId.set(a.id, a); cat.sort(order); fillSelects();
  if (!byId.has(ui.id)) ui.id = cat.find((a) => a.kind === 'new')?.id || cat[0].id; ui.ref = ''; drawAll(); resize(); show(); openStore();
  fetch(`thumbs.json?v=${c.built}`).then((r) => r.json()).then((t) => { thumbs = t; drawGrid(); drawPage(); }).catch(() => {});
} catch (e) { $('#empty').textContent = `The page did not start: ${e.message}. Reload it.`; }
