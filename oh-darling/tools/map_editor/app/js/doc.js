// The map: objects, ground, assets, undo, save. Two "contexts" use the same commands:
// `mapCtx` works on the objects of the map, `assetCtx` (asset.js) works on the parts of one asset.
import * as THREE from 'three';
import { GLTFLoader } from '../vendor/loaders/GLTFLoader.js';
import { clone as cloneRig } from '../vendor/utils/SkeletonUtils.js';
import { Terrain } from '../shared/terrain.js';
import { STREET_TYPES, makeNetwork, buildStreets } from '../shared/streets.js';
import { isCollision } from '../shared/glb.js';
import { call } from './net.js';
import * as V from './view.js';

export const state = { mode: 'object', map: { objects: [], water: { enabled: false, level: -1 } }, terrain: new Terrain(), cursor: new THREE.Vector3(), snap: false, orient: 'global', pivot: 'median', ctx: null, saving: false, dirtyMap: false, dirtyGround: false, revisions: {}, project: '', programs: {}, mapId: 'town', maps: [], exterior: false, moving: false, streets: false, net: null };
export const inside = () => state.map.kind === 'interior';
export const placeInfo = (id) => state.maps.find((m) => m.id === id);
const hooks = { refresh: [], toast: () => {} };
export const onRefresh = (f) => hooks.refresh.push(f);
export const refresh = () => { hooks.refresh.forEach((f) => f()); V.invalidate(); };
export const setToast = (f) => { hooks.toast = f; };
export const toast = (...a) => hooks.toast(...a);

export const DEG = Math.PI / 180, r3 = (v) => Math.round(v * 1000) / 1000 || 0;
export const MARKERS = { player_start: ['Player start', '#d9a441'], spot: ['NPC spot', '#6fb3c8'], door: ['Door', '#c98a5e'], location: ['Location', '#b08bc4'], street: ['Street', '#f0b63f'] };

// ---------------------------------------------------------------- assets

export const assets = new Map(); // id -> { id, label, category, rev, proto, error }
const loader = new GLTFLoader(); loader.register((p) => { p.textureLoader = new THREE.TextureLoader(p.options.manager); return { name: 'pictures' }; }); // pictures load without fetch(): the published page does not permit it
export const parseGlb = (buffer) => loader.parseAsync(buffer, '');
/** Puts a glTF scene (Y up) into a group with Blender axes (Z up). */
export function wrap(gltf) {
  const g = new THREE.Group(); g.rotation.x = Math.PI / 2; g.add(gltf.scene);
  gltf.scene.traverse((o) => { if (o.isMesh) { o.castShadow = o.receiveShadow = true; } if (o.isLight || o.isCamera) o.visible = false; });
  gltf.scene.traverse((o) => { if (isCollision(o.name) || isCollision(o.userData.name)) { o.visible = false; o.traverse((c) => { c.visible = false; }); } });
  return g;
}
/** Takes the new list of files. A model is read only when a map or the asset library needs it, so the library can be large. */
export async function loadAssets(list) {
  const seen = new Set(), changed = [], again = [];
  for (const info of list) {
    seen.add(info.id); const old = assets.get(info.id); if (!old || old.rev !== info.rev || old.label !== info.label || old.category !== info.category) changed.push(info.id);
    if (!old) { assets.set(info.id, { ...info }); continue; }
    const fresh = old.rev === info.rev; Object.assign(old, info, { mount: info.mount }); if (!fresh) { old.error = null; old.job = null; if (old.proto) again.push(info.id); }
  }
  for (const id of [...assets.keys()]) if (!seen.has(id)) { assets.delete(id); changed.push(id); }
  await Promise.all(again.map(need)); await loadUsed(); syncAll(); return changed;
}
export function need(id) {
  const a = assets.get(id); if (!a || a.error || (a.proto && a.protoRev === a.rev)) return Promise.resolve(a); if (a.job) return a.job;
  const rev = a.rev, job = (async () => {
    try { const gltf = await parseGlb(await call('GET', `assets/${id}`)), proto = wrap(gltf), clips = gltf.animations.filter((c) => /loop/i.test(c.name)); if (clips.length) proto.userData.clips = clips.map((c) => THREE.AnimationClip.toJSON(c)); if (a.job === job) { a.proto = proto; a.protoRev = rev; } }
    catch (e) { if (a.job === job) { a.error = e.message; toast(`The asset "${a.label}" does not open: ${e.message}`, true); } }
    if (a.job === job) a.job = null; return a;
  })(); return (a.job = job);
}
export const loadUsed = () => Promise.all([...new Set(state.map.objects.map((o) => o.asset))].filter(Boolean).map(need));
let soon = null; const syncSoon = () => { clearTimeout(soon); soon = setTimeout(() => (state.moving ? syncSoon() : (syncAll(), refresh())), 60); };

// ---------------------------------------------------------------- 3D nodes of the map objects

// A clip with "loop" in its name (for example the water of the fountain) plays always, while its object is in the picture.
const plays = new Set(), ball = new THREE.Sphere(), sight = new THREE.Frustum(), sightM = new THREE.Matrix4();
function play(node, clips) { const mixer = new THREE.AnimationMixer(node); clips.forEach((c) => mixer.clipAction(THREE.AnimationClip.parse(c)).play()); plays.add({ node, mixer }); }
let then = performance.now(); setInterval(() => {
  const now = performance.now(), dt = Math.min(0.2, (now - then) / 1000); then = now; if (!plays.size || document.hidden) return; const cam = V.camera(); sight.setFromProjectionMatrix(sightM.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse)); let seen = false;
  for (const p of plays) { let top = p.node; while (top.parent) top = top.parent; if (top !== V.scene) { p.gone = (p.gone || 0) + dt; if (p.gone > 5) { p.mixer.stopAllAction(); plays.delete(p); } continue; } p.gone = 0; p.node.getWorldPosition(ball.center); ball.radius = 3; if (sight.intersectsSphere(ball)) { p.mixer.update(dt); seen = true; } }
  if (seen) V.invalidate();
}, 40);

const nodes = new Map();
const matCache = new Map();
const mat = (c, extra) => { const k = c + JSON.stringify(extra || 0); if (!matCache.has(k)) matCache.set(k, new THREE.MeshLambertMaterial({ color: c, ...extra })); return matCache.get(k); };
const boxG = new THREE.BoxGeometry(1, 1, 1).translate(0, 0, 0.5), cylG = new THREE.CylinderGeometry(0.5, 0.5, 1, 24).rotateX(Math.PI / 2).translate(0, 0, 0.5);
const roofG = (() => { const s = new THREE.BufferGeometry(), v = [[-.5, -.5, 0], [.5, -.5, 0], [.5, .5, 0], [-.5, .5, 0], [-.5, 0, 1], [.5, 0, 1]], f = [[0, 2, 1], [0, 3, 2], [0, 1, 5], [0, 5, 4], [2, 3, 4], [2, 4, 5], [1, 2, 5], [3, 0, 4]]; s.setAttribute('position', new THREE.Float32BufferAttribute(f.flat().flatMap((i) => v[i]), 3)); s.computeVertexNormals(); return s; })();
export const SHAPE = { box: boxG, cylinder: cylG, roof: roofG };
const poleG = new THREE.CylinderGeometry(0.05, 0.05, 1.8, 8).rotateX(Math.PI / 2).translate(0, 0, 0.9), headG = new THREE.SphereGeometry(0.28, 16, 12).translate(0, 0, 2), arrowG = new THREE.ConeGeometry(0.22, 0.7, 12).translate(0, -0.75, 0.12);
const discG = new THREE.CylinderGeometry(0.42, 0.42, 0.08, 20).rotateX(Math.PI / 2).translate(0, 0, 0.25);
function label(text, color) {
  const c = document.createElement('canvas'), g = c.getContext('2d'), font = '600 34px Ui, sans-serif'; g.font = font; c.width = Math.min(700, g.measureText(text).width + 28); c.height = 50; g.font = font;
  g.fillStyle = '#20272ce0'; g.fillRect(0, 0, c.width, c.height); g.fillStyle = color; g.fillRect(0, 0, 6, 50); g.fillStyle = '#fff'; g.textBaseline = 'middle'; g.fillText(text, 16, 27, 670);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, depthTest: false, sizeAttenuation: false })); s.scale.set((c.width / 50) * 0.015, 0.015, 1); s.position.z = 2.7; s.userData.noPick = true; return s;
}
function build(o) {
  const g = new THREE.Group(), add = (geo, m) => { const q = new THREE.Mesh(geo, m); q.castShadow = q.receiveShadow = true; g.add(q); return q; };
  if (o.kind === 'asset') { const a = assets.get(o.asset); if (a?.proto) { let rig = false; a.proto.traverse((c) => { rig ||= c.isSkinnedMesh; }); const c = rig ? cloneRig(a.proto) : a.proto.clone(true); g.add(c); if (a.proto.userData.clips) play(c, a.proto.userData.clips); if (inside() && !state.exterior) c.traverse((q) => { if (/_exterior$/i.test(q.name)) q.traverse((w) => { w.visible = false; }); }); } else if (a && !a.error) { add(boxG, mat('#8a8a8a')); need(o.asset).then(syncSoon); } else { add(boxG, mat('#d14fa0')); g.add(label(`Missing: ${o.asset}`, '#d14fa0')); } }
  else if (o.kind === 'block') { const m = add(SHAPE[o.shape] || boxG, mat(o.color || '#9aa7b0')); m.scale.set(...(o.size || [1, 1, 1])); }
  else if (o.marker === 'street') { const m = add(discG, mat('#f0b63f', { depthTest: false, transparent: true })); m.castShadow = false; m.renderOrder = 5; }
  else { const [, color] = MARKERS[o.marker] || ['', '#fff']; add(poleG, mat(color)); add(headG, mat(color)); add(arrowG, mat(color)); g.add(label(o.name, color)); }
  return g;
}
const sign = (o) => [o.kind, o.asset, assets.get(o.asset)?.protoRev, assets.has(o.asset), inside() && state.exterior, o.shape, o.size, o.color, o.marker, o.kind === 'marker' && o.name].join('|');
export function place(node, o) { node.position.set(...o.position); node.rotation.set(o.rotation[0] * DEG, o.rotation[1] * DEG, o.rotation[2] * DEG, 'ZYX'); node.scale.set(...o.scale); node.visible = !o.hidden && (o.marker !== 'street' || state.streets) && !(state.walking && (o.kind === 'marker' || o.asset === 'mc')) && !(localView && !localView.has(o.id)); }
let localView = null;
export function syncAll() {
  const used = new Set();
  for (const o of state.map.objects) {
    used.add(o.id); let n = nodes.get(o.id); const s = sign(o);
    if (!n || n.userData.sign !== s) { if (n) V.mapRoot.remove(n); n = build(o); n.userData = { id: o.id, sign: s }; nodes.set(o.id, n); V.mapRoot.add(n); }
    place(n, o);
  }
  for (const [id, n] of nodes) if (!used.has(id)) { V.mapRoot.remove(n); nodes.delete(id); }
  for (const id of [...mapCtx.sel]) if (!used.has(id)) mapCtx.sel.delete(id);
  if (!used.has(mapCtx.active)) mapCtx.active = null;
  syncStreets(); V.shadows();
}
// The street surface: made again only when a street point or the ground changed.
const streetMesh = new THREE.Mesh(new THREE.BufferGeometry(), new THREE.MeshLambertMaterial({ vertexColors: true })); streetMesh.name = 'streets'; streetMesh.receiveShadow = true; streetMesh.userData.noPick = true; streetMesh.visible = false; V.scene.add(streetMesh);
let streetSign = '', streetGround = null, groundCount = 0;
function syncStreets() {
  const list = state.map.objects.filter((o) => o.marker === 'street'), s = list.map((o) => [o.street, o.n, o.type, o.width, o.side, o.straight, o.position[0], o.position[1]].join()).join(';') + groundCount; streetMesh.visible = list.length > 0 && !inside();
  if (s === streetSign && streetGround === state.terrain) return; streetSign = s; streetGround = state.terrain; if (!list.length || inside()) { state.net = null; return; }
  try { state.net = makeNetwork(state.map); const { surface: m } = buildStreets(state.map, state.terrain, state.net), g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(m.p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(m.n, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(m.c, 3)); streetMesh.geometry.dispose(); streetMesh.geometry = g; } catch (e) { toast(`The streets have a problem: ${e.message}`, true); }
  V.invalidate();
}
export const showStreets = (on) => { state.streets = on; if (!on) for (const id of [...mapCtx.sel]) if (byId(id)?.marker === 'street') mapCtx.sel.delete(id); syncAll(); refresh(); };
/** Height of the ground, or of the street surface on it. */
export const groundZ = (x, y) => state.terrain.height(x, y) + (state.net && !inside() ? state.net.above(x, y) : 0);
const streetOf = (o) => state.map.objects.filter((q) => q.marker === 'street' && q.street === o.street).sort((a, b) => a.n - b.n);
export function setStreet(o, key, v) { change('Street', () => { for (const q of streetOf(o)) { if (v === undefined) delete q[key]; else q[key] = v; if (key === 'type') { delete q.width; delete q.side; } } }); }
/** A new street with two points (an area: four points). */
export function addStreet(type, at) { const id = newId(), a = STREET_TYPES[type].area, P = a ? [[-4, -4], [4, -4], [4, 4], [-4, 4]] : [[-5, 0], [5, 0]]; state.streets = true; change('Add', () => { mapCtx.sel.clear(); P.forEach(([x, y], n) => { const o = { id: newId(), name: STREET_TYPES[type].label, kind: 'marker', marker: 'street', street: id, type, n, position: [r3(at.x + x), r3(at.y + y), r3(state.terrain.height(at.x + x, at.y + y))], rotation: [0, 0, 0], scale: [1, 1, 1] }; state.map.objects.push(o); mapCtx.sel.add(o.id); mapCtx.active = o.id; }); }); }

// ---------------------------------------------------------------- undo

export const newId = () => [...crypto.getRandomValues(new Uint8Array(4))].map((b) => b.toString(16).padStart(2, '0')).join('');
export const byId = (id) => state.map.objects.find((o) => o.id === id);
const past = [], future = [], stash = new Map(); // stash: undo steps and view of the maps that are not open
export function snapshot(withGround = false) { return { objects: JSON.stringify(state.map.objects), water: JSON.stringify(state.map.water), sel: [...mapCtx.sel], active: mapCtx.active, ground: withGround ? state.terrain.clone() : null }; }
export function commit(name, before, { tag = null, keepDirty = true } = {}) {
  if (before.ground) groundCount++;
  const after = snapshot(!!before.ground);
  if (before.objects === after.objects && before.water === after.water && !before.ground) return;
  if (tag && past.at(-1)?.tag === tag) past.at(-1).after = after; else past.push({ name, before, after, tag });
  if (past.length > 120) past.shift(); future.length = 0;
  if (keepDirty) markDirty(before.objects !== after.objects || before.water !== after.water, !!before.ground);
}
export const lastTag = () => past.at(-1)?.tag;
export const endTag = () => { if (past.at(-1)) past.at(-1).tag = null; };
function restore(s) {
  state.map.objects = JSON.parse(s.objects); state.map.water = JSON.parse(s.water); mapCtx.sel = new Set(s.sel); mapCtx.active = s.active;
  if (s.ground) { const same = s.ground.nx === state.terrain.nx && s.ground.ny === state.terrain.ny && s.ground.cell === state.terrain.cell; state.terrain = s.ground.clone(); V.forgetRange(); same ? V.updateGround(state.terrain) : V.buildGround(state.terrain); }
  V.updateWater(state.terrain, state.map.water); markDirty(true, !!s.ground); syncAll(); refresh();
}
export function change(name, run, tag = null) { const b = snapshot(); run(); commit(name, b, { tag }); syncAll(); refresh(); }

// ---------------------------------------------------------------- save, and changes that Claude makes in the files

let base = [], baseWater = '', timer = null, busy = Promise.resolve();
export function markDirty(map, ground) { state.dirtyMap ||= map; state.dirtyGround ||= ground; clearTimeout(timer); timer = setTimeout(function go() { if (state.moving) timer = setTimeout(go, 300); else save(); }, 1500); refresh(); }
export function save() { clearTimeout(timer); busy = busy.then(saveNow).catch((e) => toast(e.message, true)); return busy; }
async function saveNow() {
  for (let go = 0; go < 4 && (state.dirtyMap || state.dirtyGround); go++) {
    const map = state.dirtyMap ? structuredClone(state.map) : null, ground = state.dirtyGround ? state.terrain.toJSON() : null;
    state.dirtyMap = state.dirtyGround = false; state.saving = true; refresh();
    try {
      const r = await call('PUT', 'map', { id: state.mapId, map, terrain: ground, base: state.revisions });
      if (r.status === 409) { state.dirtyMap ||= !!map; state.dirtyGround ||= !!ground; await pullNow(); }
      else { state.revisions = r.revisions; if (map) { base = map.objects; baseWater = JSON.stringify(map.water); } }
    } catch (e) { state.dirtyMap ||= !!map; state.dirtyGround ||= !!ground; state.saving = false; refresh(); throw e; }
    state.saving = false;
  }
  refresh();
}
const still = async () => { while (state.moving) await new Promise((r) => setTimeout(r, 150)); }; // a file change must not replace the object that the user moves
export function pull(all) { busy = busy.then(async () => { await still(); const rev = all?.[state.mapId]; if (all && !rev) { state.dirtyMap = state.dirtyGround = false; toast('This interior was deleted. The editor shows the town.'); return openNow('town', false); } if (!rev || rev.map !== state.revisions.map || rev.terrain !== state.revisions.terrain) await pullNow(); }).catch((e) => toast(e.message, true)); return busy; }
async function pullNow() {
  const r = await call('GET', `map?id=${state.mapId}`); r.map.water ||= { enabled: false, level: -1 }; const groundNew = r.revisions.terrain !== state.revisions.terrain, before = snapshot(groundNew), theirs = r.map.objects;
  if (state.dirtyMap) { // three-way merge: a change in the file wins, all other objects stay as they are here
    const B = new Map(base.map((o) => [o.id, JSON.stringify(o)])), T = new Map(theirs.map((o) => [o.id, o])), O = new Map(state.map.objects.map((o) => [o.id, o])), out = [];
    for (const o of theirs) { const mine = O.get(o.id), changed = B.get(o.id) !== JSON.stringify(o); if (mine) out.push(changed ? o : mine); else if (changed) out.push(o); }
    for (const o of state.map.objects) if (!T.has(o.id) && B.get(o.id) !== JSON.stringify(o)) out.push(o);
    state.map.objects = out; if (JSON.stringify(r.map.water) !== baseWater) state.map.water = r.map.water;
  } else { state.map.objects = theirs; state.map.water = r.map.water; }
  state.revisions = r.revisions; base = structuredClone(theirs); baseWater = JSON.stringify(r.map.water);
  if (groundNew) { const mine = state.dirtyGround; state.terrain = Terrain.fromJSON(r.terrain); state.dirtyGround = false; V.forgetRange(); V.buildGround(state.terrain); if (mine) toast('The ground file changed. The editor now shows the new ground. Press Ctrl+Z to get your ground back.'); }
  V.updateWater(state.terrain, state.map.water); const { objects: _, water: __, ...head } = r.map; Object.assign(state.map, head); commit('Change from the file', before, { keepDirty: false }); await loadUsed(); syncAll(); refresh();
}
function adopt(data) { // makes one map the open map
  const old = stash.get(data.id), same = old && old.rev.map === data.revisions.map && old.rev.terrain === data.revisions.terrain;
  state.mapId = data.id; state.map = { water: { enabled: false, level: -1 }, ...data.map }; state.terrain = Terrain.fromJSON(data.terrain); state.revisions = data.revisions; base = structuredClone(state.map.objects); baseWater = JSON.stringify(state.map.water);
  past.splice(0, Infinity, ...(same ? old.past : [])); future.splice(0, Infinity, ...(same ? old.future : [])); mapCtx.sel.clear(); mapCtx.active = null; localView = null;
  V.plate(inside()); V.groundUniforms.uGrid.value = old ? old.grid : inside() ? 1 : 0; V.forgetRange(); V.buildGround(state.terrain); V.updateWater(state.terrain, state.map.water); state.cursor.set(0, 0, state.terrain.height(0, 0));
}
export async function start(data) {
  state.maps = data.maps; state.project = data.project; state.programs = data.programs; adopt(data); await loadAssets(data.assets);
}
/** Saves the open map, then opens the other one. Returns the view that the user had there before. */
export function openMap(id) { const job = busy.then(() => openNow(id, true)); busy = job.catch((e) => toast(e.message, true)); return busy; }
async function openNow(id, keep) {
  if (id === state.mapId) return; let data;
  do { if (keep) { await saveNow(); if (state.dirtyMap || state.dirtyGround) throw new Error('The editor could not save this map, so it stays open.'); } data = await call('GET', `map?id=${id}`); } while (keep && (state.dirtyMap || state.dirtyGround));
  if (keep) stash.set(state.mapId, { rev: state.revisions, past: [...past], future: [...future], grid: V.groundUniforms.uGrid.value, nav: state.walking ? stash.get(state.mapId)?.nav : { ...V.nav, target: V.nav.target.clone() } });
  adopt(data); await loadUsed(); syncAll(); hooks.opened?.(stash.get(id)?.nav); refresh(); if (data.problems.length) toast(data.problems.slice(0, 6).join('\n'), true);
}
/** The normal view of the open map, after the walk mode. */
export const showMap = () => hooks.opened?.(stash.get(state.mapId)?.nav);
export const onOpened = (f) => { hooks.opened = f; };
export const showExterior = (on) => { state.exterior = on; syncAll(); refresh(); };

// ---------------------------------------------------------------- surfaces: floors, tables, shelves, walls

/** Accepts all meshes that are not markers and not in `skip` (object ids). */
export const others = (skip) => (mesh) => { const id = mapCtx.idOf(mesh); return id !== undefined && !skip.has(id) && byId(id)?.kind !== 'marker'; };
export const support = (x, y, z, skip) => V.supportAt(new THREE.Vector3(x, y, z), [V.mapRoot], others(skip)) ?? groundZ(x, y);
export const mountOf = (o) => (o?.kind === 'asset' ? assets.get(o.asset)?.mount : undefined);
/** Door openings of rooms and buildings: empties with the name SOCKET_door_N. */
export function socketNear(p, skip) { let best = null, far = 1; const v = new THREE.Vector3(); for (const [id, n] of nodes) if (!skip.has(id)) n.traverse((q) => { if (/^SOCKET_door/i.test(q.name)) { const d = q.getWorldPosition(v).distanceTo(p); if (d < far) { far = d; best = q; } } }); return best && { point: best.getWorldPosition(new THREE.Vector3()), turn: new THREE.Euler().setFromQuaternion(best.getWorldQuaternion(new THREE.Quaternion()).multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(1, 0, 0), -Math.PI / 2)), 'ZYX').z }; }

// ---------------------------------------------------------------- commands on the map objects

const CLEAR = { position: null, rotation: [0, 0, 0], scale: [1, 1, 1] };
export const mapCtx = {
  sel: new Set(), active: null, root: () => V.mapRoot,
  ids: () => state.map.objects.filter((o) => o.marker !== 'street' || state.streets).map((o) => o.id), node: (id) => nodes.get(id), name: (id) => byId(id)?.name,
  idOf(mesh) { let o = mesh; while (o && !o.userData.id) o = o.parent; return o?.userData.id; },
  selectable: (id) => nodes.get(id)?.visible && !byId(id)?.locked,
  begin: () => snapshot(),
  commit(name, before, ids, tag = null) {
    for (const id of ids) { const o = byId(id), n = nodes.get(id); o.position = n.position.toArray().map(r3); const e = new THREE.Euler().setFromQuaternion(n.quaternion, 'ZYX'); o.rotation = [e.x, e.y, e.z].map((v) => r3(v / DEG)); o.scale = n.scale.toArray().map(r3); }
    commit(name, before, { tag }); if (tag) endTag(); syncAll(); refresh();
  },
  reset() { state.map.objects.forEach((o) => place(nodes.get(o.id), o)); V.shadows(); refresh(); },
  remove(ids) { change('Delete', () => { state.map.objects = state.map.objects.filter((o) => !ids.includes(o.id)); }); },
  async duplicate(ids) { const made = []; change('Duplicate', () => { const fresh = new Map(), whole = (o) => streetOf(o).every((q) => ids.includes(q.id)); for (const [id, w] of ids.map((i) => [i, byId(i).marker === 'street' && whole(byId(i))])) { const c = structuredClone(byId(id)); c.id = newId(); if (c.marker !== 'street') c.name = nextName(c.name); else if (w) { if (!fresh.has(c.street)) fresh.set(c.street, newId()); c.street = fresh.get(c.street); } else { const l = streetOf(c), i = l.findIndex((q) => q.id === id); c.n = i === 0 && l.length > 1 && !STREET_TYPES[c.type]?.area ? l[0].n - 1 : i < l.length - 1 ? (l[i].n + l[i + 1].n) / 2 : l[i].n + 1; } state.map.objects.push(c); made.push(c.id); } mapCtx.sel = new Set(made); mapCtx.active = made.at(-1); }, 'duplicate'); return made; },
  rename(id, name) { change('Rename', () => { byId(id).name = name; }); },
  hide(ids, hidden) { change(hidden ? 'Hide' : 'Show', () => { for (const id of ids) { const o = byId(id); if (hidden) o.hidden = true; else delete o.hidden; } if (hidden) ids.forEach((i) => mapCtx.sel.delete(i)); }); },
  hidden: () => state.map.objects.filter((o) => o.hidden).map((o) => o.id), isHidden: (id) => !!byId(id)?.hidden,
  lock(ids, on) { change(on ? 'Lock' : 'Unlock', () => { for (const id of ids) { if (on) byId(id).locked = true; else delete byId(id).locked; } }); },
  clear(key, ids) { change('Clear', () => { for (const id of ids) { const o = byId(id); o[key] = key === 'position' ? [0, 0, r3(state.terrain.height(0, 0))] : [...CLEAR[key]]; } }); },
  local(ids) { localView = localView ? null : new Set(ids); syncAll(); refresh(); return !!localView; }, isLocal: () => !!localView,
  undo() { const e = past.pop(); if (!e) return false; future.push(e); restore(e.before); return e.name; },
  redo() { const e = future.pop(); if (!e) return false; past.push(e); restore(e.after); return e.name; },
};
state.ctx = mapCtx;
export function nextName(name) { const m = /^(.*?)(?:\.(\d{3}))?$/.exec(name), used = new Set(state.map.objects.map((o) => o.name)); if (!used.has(name)) return name; for (let i = 1; ; i++) { const n = `${m[1]}.${String(i).padStart(3, '0')}`; if (!used.has(n)) return n; } }
export function addObject(data, at) {
  const o = { id: newId(), name: '', kind: 'asset', position: [r3(at.x), r3(at.y), r3(at.z)], rotation: [0, 0, 0], scale: [1, 1, 1], ...data };
  o.name = nextName(o.name || assets.get(o.asset)?.label || MARKERS[o.marker]?.[0] || 'Block'); state.map.objects.push(o); mapCtx.sel = new Set([o.id]); mapCtx.active = o.id; syncAll(); return o;
}
