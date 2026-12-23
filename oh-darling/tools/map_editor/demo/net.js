// The editor without a server. It has two forms:
//   one file (make_demo.mjs):       all data is inside the page, and changed maps stay in this browser (localStorage);
//   a published page (make_page.mjs): the data is in files beside the page, and changes go to the database of the page.
const page = !globalThis.DEMO, json = async (f) => { const r = await fetch(f); if (!r.ok) throw new Error(`The file ${f} is missing.`); return r.json(); };
const D = globalThis.DEMO || await json('data/start.json'), KEY = 'oh_darling_demo_map:', copy = (o) => JSON.parse(JSON.stringify(o)), TOWN = 'town.2', slot = (id) => KEY + (id === 'town' ? TOWN : id); // a town saved before the new town keeps its old name, and is not loaded
const raw = (t) => { const s = atob(t), a = new Uint8Array(s.length); for (let i = 0; i < s.length; i++) a[i] = s.charCodeAt(i); return a; }, bytes = async (t) => new Response(new Blob([raw(t)]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
const base64 = (u) => { let s = ''; for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode(...u.subarray(i, i + 32768)); return btoa(s); };
const packs = new Map(), model = async (id) => { if (!page) return D.models[id]; const c = D.pack[id]; if (!packs.has(c)) packs.set(c, json(`data/${c}.json`)); return (await packs.get(c))[id]; };

// Saved changes in the database of the page. A document has a size limit, so a text is in parts: saves/KEY tells which parts are valid.
// The parts are written first, so a save that stops in the middle does not damage the last good save.
let db = null, offline = ''; const saved = new Map(), PART = 90000;
async function openStore() {
  const limit = (p) => Promise.race([p, new Promise((_, no) => { setTimeout(() => no(new Error('time')), 12000); })]);
  try { const d = await limit(globalThis.claude?.use ? claude.use('db') : Promise.resolve(null)); if (!d) { offline = 'This page cannot save here. Your changes stay only until you close it.'; return; } const all = await limit(new Promise((yes, no) => { const stop = d.collection('saves').onSnapshot((s) => { if (!s.metadata.fromCache) { setTimeout(() => stop()); yes(s); } }, no); })); for (const q of all.docs) saved.set(q.id, q.data()); db = d; } catch { offline = 'The saved maps do not load now. Reload the page before you change a map: changes are not saved.'; }
}
async function readSaved(k) { const h = saved.get(k), t = await Promise.all(Array.from({ length: h.parts }, (_, i) => db.doc(`parts/${k}.${h.side}.${i}`).get())); if (t.some((q) => !q.exists || q.data().rev !== h.rev)) throw new Error(`The saved copy of "${k}" is not complete.`); return t.map((q) => q.data().text).join(''); }
const lines = new Map(); const store = (k, text) => { const job = (lines.get(k) || Promise.resolve()).catch(() => {}).then(() => write(k, text)); lines.set(k, job); return job; };
async function write(k, text) {
  if (!db) return; const old = saved.get(k), now = await db.doc(`saves/${k}`).get(); if (now.exists && now.data().rev !== old?.rev) throw new Error('This map changed in a different window. Reload the page to see it. Your last change is not saved.');
  if (text === null) { const h = { rev: crypto.randomUUID(), gone: true, parts: 0, side: 'a', at: new Date().toISOString() }; await db.doc(`saves/${k}`).set(h); saved.set(k, h); return; }
  const h = { rev: crypto.randomUUID(), side: old?.side === 'a' ? 'b' : 'a', parts: Math.max(1, Math.ceil(text.length / PART)), at: new Date().toISOString() };
  await Promise.all(Array.from({ length: h.parts }, (_, i) => db.doc(`parts/${k}.${h.side}.${i}`).set({ rev: h.rev, text: text.slice(i * PART, (i + 1) * PART) }))); await db.doc(`saves/${k}`).set(h); saved.set(k, h);
}
const models = new Map(), changed = new Map(); let count = 1;
const keep = (id, what = {}) => {
  if (page) return Promise.all([(what.map || !D.maps[id]) && store(`map.${id}`, D.maps[id] ? JSON.stringify(D.maps[id].map) : null), what.terrain && store('ground', JSON.stringify(D.maps.town.terrain))]);
  try { D.maps[id] ? localStorage.setItem(slot(id), JSON.stringify(D.maps[id])) : localStorage.setItem(slot(id), 'null'); } catch { /* private window: no save */ }
};
if (page) {
  document.body.classList.add('page'); await openStore(); const errors = [];
  await Promise.all([...saved].map(async ([k, h]) => { const id = k.startsWith('map.') ? k.slice(4) : null; if (h.gone) { if (id) delete D.maps[id]; return; } try { if (id) (D.maps[id] ||= {}).map = JSON.parse(await readSaved(k)); else if (k === 'ground') D.maps.town.terrain = JSON.parse(await readSaved(k)); } catch (e) { errors.push(e.message); } })); if (errors.length) { offline = `${errors[0]} The page shows the published map. Changes are not saved.`; db = null; }
} else try { for (let i = 0; i < localStorage.length; i++) { const k = localStorage.key(i); if (!k.startsWith(KEY) || k === KEY + 'town') continue; const id = k === KEY + TOWN ? 'town' : k.slice(KEY.length); const m = JSON.parse(localStorage.getItem(k)); if (m) { if (!localStorage.getItem('oh_darling_demo_unlocked')) m.map.objects.forEach((o) => { delete o.locked; }); D.maps[id] = m; } else delete D.maps[id]; } localStorage.setItem('oh_darling_demo_unlocked', '1'); } catch { /* no storage */ }
export const notice = () => (page ? offline : '');
const list = () => [{ id: 'town', kind: 'town', label: 'Town', order: -1 }, ...Object.entries(D.maps).filter(([id]) => id !== 'town').map(([id, m]) => ({ id, kind: 'interior', label: m.map.label, order: m.map.order, floor: m.map.floor })).sort((a, b) => a.order - b.order || a.label.localeCompare(b.label))];
const rev = (id) => ({ map: `m${changed.get(id) || 0}`, terrain: id === 'town' ? `t${changed.get('ground') || 0}` : `${D.maps[id]?.map.floor.width}x${D.maps[id]?.map.floor.depth}` });
const sources = new Set(); const news = () => { const data = JSON.stringify({ revisions: Object.fromEntries(list().map((m) => [m.id, rev(m.id)])), maps: list() }); setTimeout(() => sources.forEach((s) => s.dispatchEvent(new MessageEvent('map', { data })))); };
const flat = ({ width, depth }) => { const nx = Math.round(width) + 1, ny = Math.round(depth) + 1; return { points: [nx, ny], cell: 1, heights_f32_base64: base64(new Uint8Array(nx * ny * 4)), ground_u8_base64: base64(new Uint8Array(nx * ny)) }; };
const getMap = (id) => { const m = D.maps[id]; if (!m) throw new Error('This interior does not exist.'); return { id, map: copy(m.map), terrain: id === 'town' ? m.terrain : flat(m.map.floor), problems: [], revisions: rev(id) }; };
const size = (map, o) => { for (const k of ['width', 'depth', 'height']) if (Number(o[k]) > 0) map.floor[k] = Math.min(200, Math.max(1, Number(o[k]))); };
export async function call(method, path, body) {
  const [name, query] = path.split('?'), id = new URLSearchParams(query).get('id') || 'town', key = `${method} ${name}`, m = /^(assets|interiors)\/([a-z0-9_]+)$/.exec(name);
  if (key === 'GET start') return { ...getMap('town'), maps: list(), assets: copy(D.assets), log: [], busy: false, project: page ? 'Oh Darling' : 'Oh Darling (demo)', godot_project: true, programs: {} };
  if (key === 'GET map') return getMap(id);
  if (key === 'GET assets') return { list: copy(D.assets) };
  if (key === 'PUT map') { const k = body.id; if (body.map) { D.maps[k].map = copy(body.map); changed.set(k, count++); } if (body.terrain && k === 'town') { D.maps.town.terrain = body.terrain; changed.set('ground', count++); } await keep(k, { map: !!body.map, terrain: !!body.terrain }); return { status: 200, revisions: rev(k) }; }
  if (key === 'POST interiors') { const n = body.label.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, ''); if (!n || D.maps[n]) throw new Error(n ? 'This interior exists already.' : 'Write a name for the interior.'); const a = D.assets.find((q) => q.id === body.room), map = { format: 'oh_darling_map', version: 1, kind: 'interior', label: body.label, order: Math.max(0, ...list().map((q) => q.order)) + 1, floor: { width: a ? Math.ceil(a.size[0]) + 2 : 14, depth: a ? Math.ceil(a.size[1]) + 2 : 14, height: 2.8 }, objects: a ? [{ id: 'room0001', name: 'Room', kind: 'asset', asset: a.id, position: [0, 0, 0], rotation: [0, 0, 0], scale: [1, 1, 1]}] : [] }; D.maps[n] = { map }; changed.set(n, count++); keep(n); return { id: n, maps: list() }; }
  if (m?.[1] === 'interiors') { const k = m[2]; if (method === 'DELETE') delete D.maps[k]; else { const map = D.maps[k].map; if (body.label) map.label = body.label; if (Number.isFinite(body.order)) map.order = body.order; size(map, body); } changed.set(k, count++); await keep(k, { map: true }); news(); return { maps: list() }; }
  if (m && method === 'GET') return models.has(m[2]) ? models.get(m[2]).slice(0) : page && saved.has(`asset.${m[2]}`) && db ? raw(await readSaved(`asset.${m[2]}`)).buffer : bytes(await model(m[2]));
  if (m && method === 'PUT') { models.set(m[2], body); if (page) await store(`asset.${m[2]}`, base64(new Uint8Array(body))); const a = D.assets.find((q) => q.id === m[2]); a.rev = `r${count++}`; return { rev: a.rev }; }
  if (key === 'POST godot') { const files = { 'data/maps/town_map.json': D.maps.town.map, 'data/maps/town_terrain.json': D.maps.town.terrain }; for (const q of list()) if (q.id !== 'town') files[`data/maps/interiors/${q.id}.json`] = D.maps[q.id].map; if (page) { const d = await globalThis.claude?.use?.('downloads'); if (!d) throw new Error('This view cannot save a file.'); try { await d.save({ filename: 'oh_darling_maps.json', data: JSON.stringify({ format: 'oh_darling_maps', files }) }); } catch { throw new Error('The file was not saved.'); } return { ok: true, lines: ['Download: oh_darling_maps.json. In the full editor, run: node tools/map_editor/cli.mjs unpack FILE'] }; } const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([JSON.stringify({ format: 'oh_darling_maps', files })], { type: 'application/json' })); a.download = 'oh_darling_maps.json'; a.click(); return { ok: true, lines: ['Download: oh_darling_maps.json (the town and all interiors).', 'To use it in the full editor: node tools/map_editor/cli.mjs unpack FILE'] }; }
  throw new Error('This does not work on this page. It needs the full editor on your computer.');
}
export const file = async (name) => (page ? (await fetch(`walk/${name}`)).arrayBuffer() : bytes(D.files[name]));
export const events = () => { const e = new EventTarget(); sources.add(e); return e; };
