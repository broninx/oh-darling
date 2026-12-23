// Asset mode: one asset alone. You change its parts and its materials. The result goes back into the .glb file.
import * as THREE from 'three';
import { readGlb, writeGlb, isCollision, removeUnusedNodes, fixForGodot, SPARE } from '../shared/glb.js';
import { call } from './net.js';
import * as V from './view.js';
import { state, assets, parseGlb, wrap, refresh, mapCtx, toast, loadAssets, inside } from './doc.js';

export const edit = { id: null, json: null, bin: null, dirty: false, collision: false, rev: null };
let nodes = new Map(), materials = new Map(), past = [], future = [];
const wire = new THREE.MeshBasicMaterial({ color: '#7fe0c0', wireframe: true });
const snap = () => ({ json: JSON.stringify(edit.json), bin: edit.bin, sel: [...assetCtx.sel], active: assetCtx.active });

async function rebuild() {
  const gltf = await parseGlb(writeGlb(edit)), links = gltf.parser.associations, group = wrap(gltf);
  V.assetRoot.clear(); V.assetRoot.add(group); nodes = new Map(); materials = new Map();
  gltf.scene.traverse((o) => {
    const l = links.get(o); if (l?.nodes !== undefined && edit.json.nodes[l.nodes].mesh !== undefined && edit.json.nodes[l.nodes].name !== SPARE && !nodes.has(l.nodes)) { nodes.set(l.nodes, o); o.userData.part = l.nodes; }
    if (o.isMesh) { const m = links.get(o.material)?.materials; if (m !== undefined) { if (!materials.has(m)) materials.set(m, new Set()); materials.get(m).add(o.material); } }
  });
  for (const [i, o] of nodes) {
    const c = isCollision(edit.json.nodes[i].name);
    o.traverse((q) => { if (q.userData.part !== undefined && q !== o) return; q.visible = c ? edit.collision : !hiddenParts.has(i); if (c && q.isMesh) { q.material = wire; q.castShadow = false; q.userData.noBox = true; } });
    if (c && edit.collision) { let p = o.parent; while (p && p !== group) { p.visible = true; p = p.parent; } }
  }
  for (const i of [...assetCtx.sel]) if (!nodes.has(i)) assetCtx.sel.delete(i); if (!nodes.has(assetCtx.active)) assetCtx.active = null;
  V.shadows(); refresh();
}
let hiddenParts = new Set();
async function apply(name, run) { const before = snap(); await run(); past.push({ name, before, after: snap() }); future = []; edit.dirty = true; await rebuild(); }
async function restore(s) { edit.json = JSON.parse(s.json); edit.bin = s.bin; assetCtx.sel = new Set(s.sel); assetCtx.active = s.active; edit.dirty = true; await rebuild(); }

export async function openAsset(id) {
  V.plate(false);
  const buffer = await call('GET', `assets/${id}`); Object.assign(edit, readGlb(buffer), { id, dirty: false, rev: assets.get(id)?.rev }); past = []; future = []; hiddenParts = new Set(); assetCtx.sel.clear(); assetCtx.active = null;
  state.ctx = assetCtx; state.mode = 'asset'; V.mapRoot.visible = false; V.ground.visible = false; V.water.visible = false; V.assetRoot.visible = true; await rebuild();
}
export async function saveAsset() {
  if (!edit.id || !edit.dirty) return;
  const out = { json: removeUnusedNodes(structuredClone(edit.json)), bin: edit.bin }; fixForGodot(out); edit.dirty = false;
  try { edit.rev = (await call('PUT', `assets/${edit.id}`, writeGlb(out))).rev; } catch (e) { edit.dirty = true; toast(e.message, true); throw e; }
  await loadAssets((await call('GET', 'assets')).list); refresh();
}
export async function closeAsset() {
  await saveAsset(); edit.id = null; V.assetRoot.clear(); V.assetRoot.visible = false; V.mapRoot.visible = V.ground.visible = true; V.plate(inside()); V.updateWater(state.terrain, state.map.water); state.ctx = mapCtx; V.shadows();
}
/** Claude or Blender wrote a new file while the asset is open. */
export async function fileChanged() {
  const now = assets.get(edit.id); if (!edit.id || !now || now.rev === edit.rev) return;
  const before = snap(), data = readGlb(await call('GET', `assets/${edit.id}`)); edit.json = data.json; edit.bin = data.bin; edit.rev = now.rev; assetCtx.sel.clear(); assetCtx.active = null; past.push({ name: 'New file', before, after: snap() }); future = [];
  if (edit.dirty) toast('The file of this asset changed. The editor shows the new file. Press Ctrl+Z to get your version back.'); edit.dirty = false; await rebuild();
}
export function showCollision(on) { edit.collision = on; rebuild(); }

// ---------------------------------------------------------------- materials (the file uses linear colours)

export const materialList = () => (edit.json?.materials || []).map((m, i) => { const p = m.pbrMetallicRoughness || {}, f = p.baseColorFactor || [1, 1, 1, 1]; return { i, name: m.name || `Material ${i + 1}`, color: `#${new THREE.Color(f[0], f[1], f[2]).getHexString()}`, roughness: p.roughnessFactor ?? 1, metallic: p.metallicFactor ?? 1, emissive: `#${new THREE.Color(...(m.emissiveFactor || [0, 0, 0])).getHexString()}`, textured: !!p.baseColorTexture }; });
export function materialsOf(id) { const s = new Set(), m = edit.json.nodes[id]?.mesh; if (m !== undefined) edit.json.meshes[m].primitives.forEach((p) => { if (p.material !== undefined) s.add(p.material); }); return s; }
let open = null;
/** `done` is false while the user moves the control, and true at the end. */
export function setMaterial(i, key, value, done) {
  open ||= snap(); const m = edit.json.materials[i], p = (m.pbrMetallicRoughness ||= {});
  if (key === 'color') { const c = new THREE.Color(value); p.baseColorFactor = [c.r, c.g, c.b, p.baseColorFactor?.[3] ?? 1]; materials.get(i)?.forEach((q) => q.color.copy(c)); }
  if (key === 'emissive') { const c = new THREE.Color(value); m.emissiveFactor = [c.r, c.g, c.b]; materials.get(i)?.forEach((q) => q.emissive?.copy(c)); }
  if (key === 'roughness') { p.roughnessFactor = value; materials.get(i)?.forEach((q) => { q.roughness = value; }); }
  if (key === 'metallic') { p.metallicFactor = value; materials.get(i)?.forEach((q) => { q.metalness = value; }); }
  edit.dirty = true; V.invalidate(); if (done) { past.push({ name: 'Material', before: open, after: snap() }); future = []; open = null; refresh(); }
}

// ---------------------------------------------------------------- the same commands as for the map, on parts

const parentOf = (i) => edit.json.nodes.findIndex((n) => n.children?.includes(i));
export const assetCtx = {
  sel: new Set(), active: null, root: () => V.assetRoot,
  ids: () => [...nodes.keys()].filter((i) => edit.collision || !isCollision(edit.json.nodes[i].name)), node: (i) => nodes.get(i), name: (i) => edit.json.nodes[i]?.name || `Part ${i}`,
  idOf(mesh) { let o = mesh; while (o && o.userData.part === undefined) o = o.parent; return o?.userData.part; },
  selectable: (i) => nodes.get(i)?.visible,
  begin: snap,
  commit(name, before, ids, tag = null) {
    for (const i of ids) { const n = edit.json.nodes[i], o = nodes.get(i); delete n.matrix; n.translation = o.position.toArray(); n.rotation = o.quaternion.toArray(); n.scale = o.scale.toArray(); }
    if (tag && past.length) past.at(-1).after = snap(); else past.push({ name, before, after: snap() }); future = []; edit.dirty = true; V.shadows(); refresh();
  },
  reset: () => rebuild(),
  remove: (ids) => apply('Delete part', () => { for (const i of ids) { const p = parentOf(i), up = edit.json.nodes[p], kids = edit.json.nodes[i].children || []; if (kids.length) { delete edit.json.nodes[i].mesh; continue; } if (up) { up.children = up.children.filter((c) => c !== i); if (!up.children.length) delete up.children; } else edit.json.scenes.forEach((s) => { s.nodes = s.nodes.filter((c) => c !== i); }); } }),
  async duplicate(ids) { const made = []; await apply('Duplicate part', () => { for (const i of ids) { const c = structuredClone(edit.json.nodes[i]); delete c.children; c.name = `${(c.name || 'part').replace(/_copy\d*$/, '')}_copy${edit.json.nodes.length}`; const n = edit.json.nodes.push(c) - 1, p = edit.json.nodes[parentOf(i)]; if (p) p.children.push(n); else edit.json.scenes[edit.json.scene || 0].nodes.push(n); made.push(n); } assetCtx.sel = new Set(made); assetCtx.active = made.at(-1); }); return made; },
  rename: (i, name) => apply('Rename part', () => { edit.json.nodes[i].name = name; }),
  hide(ids, hidden) { ids.forEach((i) => { if (hidden) { hiddenParts.add(i); assetCtx.sel.delete(i); } else hiddenParts.delete(i); }); rebuild(); }, hidden: () => [...hiddenParts], isHidden: (i) => hiddenParts.has(i),
  clear: (key, ids) => apply('Clear', () => { for (const i of ids) { const n = edit.json.nodes[i]; delete n.matrix; delete n[{ position: 'translation', rotation: 'rotation', scale: 'scale' }[key]]; } }),
  local: () => false, isLocal: () => false,
  async undo() { const e = past.pop(); if (!e) return false; future.push(e); await restore(e.before); return e.name; },
  async redo() { const e = future.pop(); if (!e) return false; past.push(e); await restore(e.after); return e.name; },
};
