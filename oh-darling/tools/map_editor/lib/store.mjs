// The maps (the town and the interiors), the terrain file and the asset list.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { TOOL, ASSETS, INTERIORS, STREETS_FILE, MAP_FILE, TERRAIN_FILE, readJson, writeFile, rel, config } from './project.mjs';
import { Terrain } from '../app/shared/terrain.js';
import { makeNetwork, buildStreets, streetsGlb } from '../app/shared/streets.js';
import { readGlb, writeGlb, describeGlb, fixForGodot } from '../app/shared/glb.js';

export const TOWN = 'town'; // the id of the town map. All other ids are interiors
const ABOUT = 'Units: metres and degrees. Axes: the same as Blender (Z is up). Read tools/map_editor/CLAUDE.md before you change this file.';
export const emptyMap = () => ({ format: 'oh_darling_map', version: 1, about: ABOUT, terrain_file: path.basename(TERRAIN_FILE), water: { enabled: false, level: -1 }, objects: [] });
const emptyInterior = () => ({ format: 'oh_darling_map', version: 1, about: ABOUT, kind: 'interior', label: '', order: 100, floor: { width: 14, depth: 14, height: 2.8 }, objects: [] });

const seen = new Map(); // file -> { key, hash }: a file is read again only if its date or size changed
export function revision(file) {
  try {
    const s = fs.statSync(file), key = `${s.mtimeMs}:${s.size}`, old = seen.get(file); if (old?.key === key) return old.hash;
    const hash = crypto.createHash('sha1').update(fs.readFileSync(file)).digest('hex').slice(0, 12); seen.set(file, { key, hash }); return hash;
  } catch { return null; }
}
export function backup(file, id) { // keeps the last 10 versions
  if (!fs.existsSync(file)) return;
  const dir = path.join(TOOL, '.backup', id); fs.mkdirSync(dir, { recursive: true });
  fs.copyFileSync(file, path.join(dir, `${new Date().toISOString().replace(/[:.]/g, '-')}${path.extname(file)}`));
  fs.readdirSync(dir).sort().slice(0, -10).forEach((n) => fs.unlinkSync(path.join(dir, n)));
}

// ------------------------------------------------------------ maps

export const goodId = (id) => /^[a-z0-9][a-z0-9_]{0,63}$/.test(id || '');
export const toId = (text) => String(text).normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '').slice(0, 60);
export const mapFile = (id = TOWN) => { if (id === TOWN) return MAP_FILE; if (!goodId(id)) throw new Error('The name of the interior is not correct. Use a-z, 0-9 and _.'); return path.join(INTERIORS, `${id}.json`); };
export function loadMap(id = TOWN) {
  if (id === TOWN) return { ...emptyMap(), ...readJson(MAP_FILE, {}) };
  const data = readJson(mapFile(id), null); if (!data) throw new Error(`There is no interior with the name "${id}".`);
  const base = emptyInterior(), size = { ...base.floor, ...data.floor }; for (const k of ['width', 'depth', 'height']) size[k] = Math.min(200, Math.max(1, Number(size[k]) || base.floor[k]));
  return { ...base, ...data, kind: 'interior', label: data.label || nice(id), floor: size };
}
export const loadTerrain = (id = TOWN) => { // an interior has a flat floor at z = 0
  if (id !== TOWN) { const { width, depth } = loadMap(id).floor; return new Terrain(width, depth, 1); }
  const o = readJson(TERRAIN_FILE, null); return o ? Terrain.fromJSON(o) : new Terrain();
};
export const mapRevisions = (id = TOWN) => { let floor = null; if (id !== TOWN) { try { const f = loadMap(id).floor; floor = `${f.width}x${f.depth}`; } catch { /* damaged or deleted file */ } } return { map: revision(mapFile(id)), terrain: id === TOWN ? revision(TERRAIN_FILE) : floor }; };
/** The town and all files in data/maps/interiors/. Each file is one tab. */
export function listMaps() {
  let names = []; try { names = fs.readdirSync(INTERIORS).filter((n) => n.endsWith('.json') && goodId(n.slice(0, -5))); } catch { /* no folder yet */ }
  const list = names.map((n) => { const id = n.slice(0, -5); try { const m = loadMap(id); return { id, kind: 'interior', label: m.label, order: Number(m.order) || 0, floor: m.floor }; } catch (e) { return { id, kind: 'interior', label: nice(id), order: 999, error: e.message }; } });
  return [{ id: TOWN, kind: 'town', label: 'Town', order: -1 }, ...list.sort((a, b) => a.order - b.order || a.label.localeCompare(b.label))];
}
/** One object on each line: small Git changes, and easy to read. */
export function mapText(map) {
  const { objects, ...head } = map; if (head.kind === 'interior') delete head.water;
  const text = JSON.stringify(head, null, 2).replace(/\n}$/, '');
  return `${text},\n  "objects": [${objects.length ? '\n    ' + objects.map((o) => JSON.stringify(o)).join(',\n    ') + '\n  ' : ''}]\n}\n`;
}
export const saveMap = (map, id = TOWN) => { writeFile(mapFile(id), mapText(map)); if (id === TOWN) saveStreets(map); };
/** The street model for Godot. It is made again only if the streets or the ground changed. */
let streetKey = '';
export function saveStreets(map = loadMap(), force = false) {
  const list = map.objects.filter((o) => o.marker === 'street'), key = revision(TERRAIN_FILE) + JSON.stringify(list); if (!force && key === streetKey && fs.existsSync(STREETS_FILE)) return; streetKey = key;
  if (!list.length) return fs.rmSync(STREETS_FILE, { force: true }); writeFile(STREETS_FILE, Buffer.from(writeGlb(streetsGlb(buildStreets(map, loadTerrain())))));
}
export const saveTerrain = (t) => writeFile(TERRAIN_FILE, JSON.stringify(t instanceof Terrain ? t.toJSON() : t, null, 1) + '\n');

/** options: { id, label, width, depth, height, room }. `room` is the id of the asset with the walls and the floor. */
export function addInterior({ id, label, width, depth, height, room }) {
  label = String(label || (id ? nice(id) : '')).trim(); id ||= toId(label); if (!goodId(id) || id === TOWN) throw new Error('Write a name for the interior. Use letters or numbers.');
  if (fs.existsSync(mapFile(id))) throw new Error(`The interior "${id}" exists already.`);
  const map = emptyInterior(); map.label = label; map.order = Math.max(0, ...listMaps().map((m) => (m.order < 999 ? m.order : 0))) + 1;
  if (room) { const d = describeAsset(room); width ||= Math.ceil(d.size[0]) + 2; depth ||= Math.ceil(d.size[1]) + 2; map.objects.push({ id: newId(new Set()), name: 'Room', kind: 'asset', asset: room, position: [0, 0, 0], rotation: [0, 0, 0], scale: [1, 1, 1]}); }
  setFloor(map, { width, depth, height }); saveMap(map, id); return id;
}
function setFloor(map, size) { for (const k of ['width', 'depth', 'height']) { const v = Number(size[k]); if (size[k] !== undefined && Number.isFinite(v) && v > 0) map.floor[k] = Math.min(200, Math.max(1, v)); } }
export function changeInterior(id, { label, order, ...size }) { const map = loadMap(id); if (label) map.label = String(label).trim(); if (Number.isFinite(order)) map.order = order; setFloor(map, size); saveMap(map, id); }
export function removeInterior(id) { if (id === TOWN) throw new Error('You cannot delete the town.'); const file = mapFile(id); backup(file, `interior_${id}`); fs.unlinkSync(file); }

// ------------------------------------------------------------ assets

const nice = (id) => { const t = id.replaceAll('_', ' ').trim(); return t.charAt(0).toUpperCase() + t.slice(1); };
function walk(dir, inside = '', out = []) {
  let list = []; try { list = fs.readdirSync(dir, { withFileTypes: true }); } catch { return out; }
  for (const e of list) { if (e.name.startsWith('.')) continue; if (e.isDirectory()) walk(path.join(dir, e.name), inside || e.name, out); else if (/\.glb$/i.test(e.name)) out.push({ file: path.join(dir, e.name), folder: inside, id: toId(e.name.slice(0, -4)) }); }
  return out;
}
/** All .glb files in the asset folder and its subfolders. The first subfolder is the category. */
function findAssets() {
  const all = new Map(), double = [];
  for (const a of walk(ASSETS).sort((x, y) => (x.folder ? 0 : 1) - (y.folder ? 0 : 1) || x.file.localeCompare(y.file))) { if (!a.id) continue; if (all.has(a.id)) double.push(`Two files have the asset name "${a.id}". The editor uses ${rel(all.get(a.id).file)}, not ${rel(a.file)}.`); else all.set(a.id, a); }
  return { all, double };
}
export const assetProblems = () => findAssets().double;
export function assetFile(id, make = false) {
  if (!goodId(id)) throw new Error('The asset name is not correct. Use a-z, 0-9 and _.');
  const file = findAssets().all.get(id)?.file; if (!file && !make) throw new Error(`There is no asset with the name "${id}".`);
  return file || path.join(ASSETS, `${id}.glb`);
}
export const mountOf = (id, info = {}) => info.mount || (/^wall_/.test(id) ? 'wall' : /^ceiling_/.test(id) ? 'ceiling' : undefined);
/** Optional facts beside the model: ID.asset.json or ID.json. Fields: label (or name), category, tags, places, mount. */
const SIDE = ['.asset.json', '.json'];
function sidecar(file) { for (const s of SIDE) { try { const o = readJson(file.replace(/\.glb$/i, s), null); if (o) return o; } catch { /* damaged file: use the names */ } } return {}; }
export function listAssets() {
  return [...findAssets().all.values()].sort((a, b) => a.id.localeCompare(b.id)).map(({ id, file, folder }) => {
    const info = sidecar(file);
    return { id, label: info.label || info.name || nice(id), category: nice(toId(info.category || folder || 'other')), tags: [].concat(info.tags || [], info.places || []).join(' '), mount: mountOf(id, info), path: rel(file), rev: revision(file) };
  });
}
const glbOf = (file) => { const b = fs.readFileSync(file); return readGlb(b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength)); };
export const describeAsset = (id) => describeGlb(glbOf(assetFile(id)));
export function fixAsset(id) { const f = assetFile(id), g = glbOf(f); if (fixForGodot(g)) writeFile(f, Buffer.from(writeGlb(g))); } // see fixForGodot

/** Triangles, origin, size, collision and names. */
export function checkAsset(id) {
  const info = listAssets().find((a) => a.id === id), d = describeAsset(id), errors = [], warnings = [], room = /^(rooms?|interiors?|buildings?)$/i.test(info.category), { min, max, size } = d;
  if (!d.parts.length) errors.push('There is no visible mesh.');
  if (info.mount === 'wall') { if (Math.abs(max[1]) > 0.05) warnings.push(`The back is at y = ${max[1]} m. For a wall asset, put the origin on the back face, at its centre.`); }
  else if (info.mount === 'ceiling') { if (Math.abs(max[2]) > 0.05) warnings.push(`The top is at z = ${max[2]} m. For a ceiling asset, put the origin at the top.`); }
  else if (min[2] > 0.05 || (min[2] < -0.05 && !room)) warnings.push(`The lowest point is at z = ${min[2]} m. Put the origin on the ground, at the centre of the base.`);
  if (Math.abs(min[0] + max[0]) > size[0] * 0.3 + 0.1 || (info.mount !== 'wall' && Math.abs(min[1] + max[1]) > size[1] * 0.3 + 0.1)) warnings.push('The origin is not near the centre of the model.');
  if (!d.collisions.length) warnings.push('There is no "-colonly" mesh. The Godot script will use one box as the collision.' + (room ? ' For a room this is wrong: the player cannot go in.' : ''));
  if (d.triangles > 2000 && !room) warnings.push(`${d.triangles} triangles. The limit for a prop is 2000.`);
  if (Math.max(...size) > 60 || Math.max(...size) < 0.05) warnings.push('The size looks wrong. The unit is the metre.');
  if (d.materials.some((m) => /^(Material(\.\d+)?|material_\d+)$/.test(m))) warnings.push('Give clear names to the materials. The user sees these names in the editor.');
  return { id, category: info.category, file: info.path, ...d, errors, warnings, pass: !errors.length };
}
/** Copies all .glb files of a folder into the library. The first subfolder is the category. */
export function importFolder(from, category) {
  const done = [], listFile = ['assets.json', '../assets.json'].map((f) => path.join(from, f)).find((f) => fs.existsSync(f)), rows = listFile ? readJson(listFile, []) : [], facts = new Map((Array.isArray(rows) ? rows : rows.assets || []).map((a) => [a.id, a])); // the asset list, if there is one
  for (const { file, folder, id } of walk(from)) {
    const line = { id, state: 'new' }; done.push(line);
    try {
      if (!id) throw new Error('The file name has no letters or numbers.'); if (done.filter((d) => d.id === id).length > 1) throw new Error(`Two files have the name "${id}". Only the first file is used.`);
      const g = glbOf(file); if (!describeGlb(g).parts.length) throw new Error('There is no visible mesh.'); fixForGodot(g);
      const old = findAssets().all.get(id)?.file, group = toId(category || folder) || (old ? path.relative(ASSETS, path.dirname(old)) : 'other'), to = path.join(ASSETS, group, `${id}.glb`), data = Buffer.from(writeGlb(g));
      if (path.resolve(file) === path.resolve(to)) { line.state = 'same'; continue; }
      if (old) { if (path.resolve(old) === path.resolve(to) && fs.readFileSync(old).equals(data)) line.state = 'same'; else { backup(old, id); line.state = 'replaced'; } }
      if (line.state !== 'same') writeFile(to, data); for (const s of SIDE) { const f = file.replace(/\.glb$/i, s); if (fs.existsSync(f)) writeFile(to.replace(/\.glb$/, s), fs.readFileSync(f)); }
      const row = facts.get(id); if (row && !SIDE.some((s) => fs.existsSync(file.replace(/\.glb$/i, s)))) writeFile(to.replace(/\.glb$/, '.json'), JSON.stringify({ name: row.name, category: row.category, tags: row.tags, places: row.places, mount: row.mount }) + '\n');
      if (old && path.resolve(old) !== path.resolve(to)) { fs.unlinkSync(old); for (const s of [...SIDE, '.glb.import']) fs.rmSync(old.replace(/\.glb$/i, s), { force: true }); }
      line.warnings = checkAsset(id).warnings;
    } catch (e) { line.state = 'error'; line.error = e.message; }
  }
  return done;
}
/** Puts a new room in each empty interior that its sidecar names in "places". */
export function fillRooms(ids) {
  const out = [];
  for (const id of ids) {
    const file = findAssets().all.get(id); if (!file || !/^rooms?$/i.test(file.folder)) continue;
    for (const place of [].concat(sidecar(file.file).places || [])) {
      if (place === TOWN || !goodId(place) || !fs.existsSync(mapFile(place))) continue; const map = loadMap(place); if (map.objects.length) continue;
      const { size } = describeAsset(id); map.objects.push({ id: newId(new Set()), name: 'Room', kind: 'asset', asset: id, position: [0, 0, 0], rotation: [0, 0, 0], scale: [1, 1, 1]});
      setFloor(map, { width: Math.max(map.floor.width, Math.ceil(size[0]) + 2), depth: Math.max(map.floor.depth, Math.ceil(size[1]) + 2) }); saveMap(map, place); out.push(`${place}: the room is now "${id}".`);
    }
  }
  return out;
}
/** Changes the asset of all copies, in the town and in all interiors. */
export function replaceAsset(old, now) {
  assetFile(now); const out = {};
  for (const { id } of listMaps()) { const map = loadMap(id), hit = map.objects.filter((o) => o.asset === old); hit.forEach((o) => { o.asset = now; }); if (hit.length) { saveMap(map, id); out[id] = hit.length; } }
  return out;
}

// ------------------------------------------------------------ check

const r3 = (v) => Math.round(v * 1000) / 1000;
/** Corrects small faults and lists the problems. `drop: true` puts an object on the ground. */
export function checkMap(map, terrain) {
  const problems = [], ids = new Set(), assets = new Set(findAssets().all.keys()), places = new Set(listMaps().map((m) => m.id));
  let changed = false; const net = map.kind !== 'interior' && map.objects.some((o) => o.marker === 'street') ? makeNetwork(map) : null;
  map.objects.forEach((o, n) => {
    if (!o.id || ids.has(o.id)) { const old = o.id; o.id = newId(ids); changed = true; if (old) problems.push(`Object ${n} had the same id as another object (${old}). The new id is ${o.id}.`); }
    ids.add(o.id);
    if (!['asset', 'block', 'marker'].includes(o.kind)) problems.push(`${o.id}: the kind "${o.kind}" does not exist.`);
    if (o.kind === 'asset' && !assets.has(o.asset)) problems.push(`${o.id}: there is no asset with the name "${o.asset}".`);
    if (o.to && !places.has(o.to)) problems.push(`${o.id} (${o.name}): there is no place with the name "${o.to}".`);
    if (o.at && !map.objects.some((q) => q.marker === 'door' && q.name === o.at)) problems.push(`${o.id} (${o.name}): there is no door with the name "${o.at}" in this place.`);
    for (const [key, base] of [['position', 0], ['rotation', 0], ['scale', 1]]) {
      if (!Array.isArray(o[key]) || o[key].length !== 3 || o[key].some((v) => !Number.isFinite(v))) { if (o[key] !== undefined) problems.push(`${o.id}: "${key}" was not three numbers.`); o[key] = [base, base, base]; changed = true; }
    }
    if (!o.name) { o.name = o.asset || o.kind; changed = true; }
    if (o.drop) { o.position[2] = r3(terrain.height(o.position[0], o.position[1]) + (net && o.marker !== 'street' ? net.above(o.position[0], o.position[1]) : 0)); delete o.drop; changed = true; }
    if (!terrain.inside(o.position[0], o.position[1])) problems.push(`${o.id} (${o.name}) is outside the ground.`);
  });
  return { problems, changed };
}
export function newId(used) { for (;;) { const id = crypto.randomBytes(4).toString('hex'); if (!used.has(id)) return id; } }
