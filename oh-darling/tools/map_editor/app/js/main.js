// Mouse and keyboard, the same as in Blender.
import * as THREE from 'three';
import * as V from './view.js';
import * as D from './doc.js';
import { STREET_TYPES } from '../shared/streets.js';
import * as A from './asset.js';
import * as T from './sculpt.js';
import * as X from './transform.js';
import * as U from './ui.js';
import * as C from './claude.js';
import * as W from './walk.js';
import { call, events, notice } from './net.js';
const $ = (s) => document.querySelector(s), { state, mapCtx, refresh } = D, view = $('#viewport'), act = U.actions;
const MAC = /Mac/.test(navigator.platform), mouse = { x: 0, y: 0, inside: false }; let drag = null, clip = [];
const keep = (k, v) => { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch { return null; } };
let pad = keep('trackpad') || 'auto';
const at = (e) => { const r = view.getBoundingClientRect(); return { x: e.clientX - r.left, y: e.clientY - r.top }; };

// ---------------------------------------------------------------- 3D cursor
const cursor = new THREE.Group(); { const p = (c, ...v) => cursor.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints(v.map((q) => new THREE.Vector3(...q))), new THREE.LineBasicMaterial({ color: c, depthTest: false }))); const ring = Array.from({ length: 33 }, (_, i) => [Math.cos(i * 0.19635) * 0.6, Math.sin(i * 0.19635) * 0.6, 0]); p('#ff5a4a', ...ring); for (const [x, y] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) p('#ffffff', [x * 0.35, y * 0.35, 0], [x * 0.95, y * 0.95, 0]); } V.overlay.add(cursor);
V.onDraw(() => {}); const showCursor = () => { cursor.position.copy(state.cursor); cursor.position.z += 0.05; cursor.visible = state.mode === 'object'; V.invalidate(); }; D.onRefresh(showCursor);

// ---------------------------------------------------------------- commands
async function setMode(m, asset) {
  if ((m === state.mode && !asset) || (m === 'terrain' && D.inside())) return; if (X.op) X.cancel(); if (T.path.points.length) T.cancelPath();
  if (state.mode === 'asset') { await A.closeAsset(); if (saved) { Object.assign(V.nav, saved); V.nav.target = saved.target; saved = null; V.updateCamera(); } }
  if (m === 'asset') { const id = asset || (D.byId(mapCtx.active)?.kind === 'asset' && D.byId(mapCtx.active).asset); if (!id || !(await D.need(id))?.proto) return D.toast('Select an asset first. Then press Tab to edit it.'); saved = { ...V.nav, target: V.nav.target.clone() }; try { await A.openAsset(id); act.frame(true); } catch (e) { state.mode = 'object'; D.toast(e.message, true); } } else state.mode = m;
  T.hoverAt(null); refresh(); V.resize();
}
let saved = null;
Object.assign(act, {
  transform(type) { X.startTransform(type, mouse) || D.toast('Select an object first.'); },
  async duplicate() { const ids = [...state.ctx.sel]; if (!ids.length) return; await state.ctx.duplicate(ids); X.startTransform('move', mouse, { tag: 'duplicate' }); },
  remove(now) { const ids = [...state.ctx.sel]; if (!ids.length) return; const go = () => state.ctx.remove(ids); if (now) go(); else { const r = view.getBoundingClientRect(); U.menu([{ title: ids.length > 1 ? `Delete ${ids.length} objects?` : `Delete "${state.ctx.name(ids[0])}"?` }, { label: 'Delete', key: 'Enter', run: go }], mouse.x + r.left - 20, mouse.y + r.top - 40); } },
  frame(all) { const b = new THREE.Box3(), c = state.ctx; if (state.mode === 'terrain' || (all && state.mode === 'object')) b.setFromObject(V.ground); else (all || !c.sel.size ? c.ids() : [...c.sel]).forEach((i) => { const n = c.node(i); if (n?.visible) b.union(V.boxOf(n)); if (D.byId(i)?.marker === 'street' && state.mode === 'object') b.expandByScalar(5); }); if (b.isEmpty()) b.setFromObject(V.ground); V.frame(b); },
  editAsset: (id) => setMode('asset', id), closeAsset: () => setMode('object'),
  async blender(id = A.edit.id) { try { await A.saveAsset(); const r = await call('POST', `assets/${id}/blender`); D.toast(r.source === 'blend' ? 'Blender opens the source file of this asset. To finish, export the .glb again over the old file.' : 'Blender opens. To finish, export as glTF binary (.glb) over the old file in the assets folder.'); } catch (e) { D.toast(e.message, true); } },
  drop() { D.change('Put on the ground', () => mapCtx.sel.forEach((id) => { const o = D.byId(id), [x, y, z] = o.position; o.position[2] = D.r3(D.inside() ? D.support(x, y, z + 0.1, mapCtx.sel) : D.groundZ(x, y)); })); },
  async openPlace(id) { if (id === state.mapId) return; if (X.op) X.cancel(); if (state.mode !== 'object') await setMode('object'); await D.openMap(id); },
  newPlace() { U.form('New interior', [['label', 'Name', ''], ['room', 'Room', '', 'asset']], 'Make', async (v) => { try { const r = await call('POST', 'interiors', v); state.maps = r.maps; await act.openPlace(r.id); } catch (e) { D.toast(e.message, true); } }); },
  placeMenu(m, e) {
    const put = async (v) => { try { await D.save(); state.maps = (await call('PUT', `interiors/${m.id}`, v)).maps; refresh(); } catch (err) { D.toast(err.message, true); } }, list = state.maps.filter((q) => q.kind !== 'town'), i = list.findIndex((q) => q.id === m.id);
    const move = (d) => async () => { const a = [...list]; a.splice(i + d, 0, ...a.splice(i, 1)); try { for (const [n, q] of a.entries()) state.maps = (await call('PUT', `interiors/${q.id}`, { order: n + 1 })).maps; } catch (err) { D.toast(err.message, true); } refresh(); };
    U.menu([{ title: m.label }, { label: 'Name and size', run: () => U.form(m.label, [['label', 'Name', m.label], ['width', 'Width (X)', m.floor.width, 'number'], ['depth', 'Depth (Y)', m.floor.depth, 'number'], ['height', 'Ceiling', m.floor.height, 'number']], 'Save', put) }, i > 0 && { label: 'Move left', run: move(-1) }, i < list.length - 1 && { label: 'Move right', run: move(1) }, '-', { label: 'Delete this interior', run: () => U.menu([{ title: `Delete "${m.label}"?` }, { label: 'Delete', run: async () => { try { if (state.mapId === m.id) await act.openPlace('town'); state.maps = (await call('DELETE', `interiors/${m.id}`)).maps; D.toast('Deleted. A copy is in tools/map_editor/.backup.'); refresh(); } catch (err) { D.toast(err.message, true); } } }], e.clientX, e.clientY) }].filter(Boolean), e.clientX, e.clientY);
  },
  async walk() { if (X.op) X.cancel(); if (state.mode !== 'object') await setMode('object'); await W.start(); },
  brush(id) { if (id !== 'path') T.cancelPath(); T.tool.kind = id; T.ring(); refresh(); },
  /** Puts a new object under the mouse. Click to confirm, or drag from the shelf and release. */
  async place(data, e) {
    if (state.mode !== 'object') await setMode('object'); if (data.asset) await D.need(data.asset); const before = D.snapshot(), m = e ? at(e) : { ...mouse }, p = (e ? null : V.groundAt(state.terrain, m.x, m.y)) || state.cursor.clone(); D.addObject(structuredClone(data), p);
    X.startTransform('move', m, { before, name: 'Add', stick: true, onCancel: () => { const s = JSON.parse(before.objects); state.map.objects = s; mapCtx.sel.clear(); mapCtx.active = null; D.syncAll(); refresh(); } });
    if (e) { const start = { x: e.clientX, y: e.clientY }, up = (u) => { removeEventListener('pointerup', up, true); if (X.op && Math.hypot(u.clientX - start.x, u.clientY - start.y) > 12) { const q = at(u); if (q.x > 0 && q.y > 0 && q.x < V.size.w && q.y < V.size.h) X.confirm(); else X.cancel(); u.stopPropagation(); } }; addEventListener('pointerup', up, true); }
  },
  addMenu() { const r = view.getBoundingClientRect(), a = [...D.assets.values()].filter((q) => !q.error).sort((p, q) => p.label.localeCompare(q.label)); U.menu([{ title: 'Add' }, ...a.map((q) => ({ label: q.label, run: () => act.place({ kind: 'asset', asset: q.id }) })), a.length ? '-' : null, ...[['box', [4, 4, 3], 'Box'], ['cylinder', [2, 2, 3], 'Cylinder'], ['roof', [5, 5, 2], 'Roof']].map(([shape, size, name]) => ({ label: name, run: () => act.place({ kind: 'block', shape, size, color: '#9aa7b0', name }) })), '-', ...Object.entries(D.MARKERS).filter(([k]) => k !== 'street').map(([k, [l]]) => ({ label: l, run: () => act.place({ kind: 'marker', marker: k }) })), ...(D.inside() ? [] : ['-', ...Object.entries(STREET_TYPES).map(([k, q]) => ({ label: `Street: ${q.label}`, run: () => D.addStreet(k, V.groundAt(state.terrain, mouse.x, mouse.y) || state.cursor) }))])].filter(Boolean), r.left + mouse.x - 10, r.top + mouse.y - 10, { search: true }); },
  modeMenu() { const r = view.getBoundingClientRect(); U.menu([{ title: 'Mode' }, { label: 'Map', run: () => setMode('object') }, ...(D.inside() ? [] : [{ label: 'Terrain', run: () => setMode('terrain') }]), { label: 'Asset', run: () => setMode('asset') }], r.left + mouse.x, r.top + mouse.y); },
  snap() { state.snap = !state.snap; keep('snap', state.snap ? '1' : '0'); refresh(); },
  orientMenu() { const r = view.getBoundingClientRect(); U.menu([{ title: 'Transform orientation' }, ...['global', 'local', 'view'].map((k) => ({ label: `${k[0].toUpperCase()}${k.slice(1)}`, key: state.orient === k ? '✓' : '', run: () => { state.orient = k; refresh(); } }))], r.left + mouse.x, r.top + mouse.y); },
  snapMenu() {
    const r = view.getBoundingClientRect(), c = state.ctx, v = new THREE.Vector3(), at = (i) => c.node(i).getWorldPosition(new THREE.Vector3()), grid = (p) => p.set(...p.toArray().map(Math.round)), move = (name, f) => () => { if (!c.sel.size) return D.toast('Select an object first.'); const b = c.begin(), ids = [...c.sel]; for (const i of ids) { const n = c.node(i); n.position.copy(n.parent.worldToLocal(f(at(i)))); } c.commit(name, b, ids); }, cur = (f) => () => { f(); refresh(); };
    U.menu([{ title: 'Snap' }, { label: 'Selection to grid', run: move('Snap', grid) }, { label: 'Selection to cursor', run: move('Snap', () => state.cursor.clone()) }, '-', { label: 'Cursor to world origin', run: cur(() => state.cursor.set(0, 0, 0)) }, { label: 'Cursor to selected', run: cur(() => { if (!c.sel.size) return; v.set(0, 0, 0); for (const i of c.sel) v.add(at(i)); state.cursor.copy(v.divideScalar(c.sel.size)); }) }, { label: 'Cursor to active', run: cur(() => { if (c.active !== null && c.sel.has(c.active)) state.cursor.copy(at(c.active)); }) }, { label: 'Cursor to grid', run: cur(() => grid(state.cursor)) }], r.left + mouse.x, r.top + mouse.y);
  },
  similarMenu() { const r = view.getBoundingClientRect(), o = D.byId(mapCtx.active); if (!o || !mapCtx.sel.has(o.id)) return D.toast('Select an object first.'); const all = (f) => () => { state.map.objects.filter((q) => f(q) && mapCtx.selectable(q.id)).forEach((q) => mapCtx.sel.add(q.id)); refresh(); }, cat = (q) => D.assets.get(q.asset)?.category; U.menu([{ title: 'Select similar' }, { label: 'Same asset', run: all((q) => q.kind === o.kind && q.asset === o.asset) }, { label: 'Same category', run: all((q) => q.kind === o.kind && cat(q) === cat(o)) }, { label: 'Same type', run: all((q) => q.kind === o.kind) }], r.left + mouse.x, r.top + mouse.y); },
  pivotMenu() { const r = view.getBoundingClientRect(); U.menu([{ title: `Pivot point (now: ${state.pivot})` }, ...[['median', 'Median point'], ['individual', 'Individual origins'], ['active', 'Active object'], ['cursor', '3D cursor']].map(([k, l]) => ({ label: l, run: () => { state.pivot = k; refresh(); } }))], r.left + mouse.x, r.top + mouse.y); },
  viewMenu(e) { const w = view.getBoundingClientRect(), b = e?.currentTarget.getBoundingClientRect() || { left: w.left + mouse.x, bottom: w.top + mouse.y }, v = (n) => () => { V.viewAxis(n); refresh(); }; U.menu([{ label: 'Frame selected', key: 'Numpad .', run: () => act.frame() }, { label: 'Frame all', key: 'Home', run: () => act.frame(true) }, { label: 'Only the selection', key: '/', run: () => local() }, '-', { label: 'Front', key: '1', run: v('front') }, { label: 'Right', key: '3', run: v('right') }, { label: 'Top', key: '7', run: v('top') }, { label: 'Perspective or orthographic', key: '5', run: () => { V.toggleOrtho(); refresh(); } }, { label: 'Game camera', key: '0', run: () => { V.gameView(); refresh(); } }, '-', { label: 'Properties', key: 'N', run: U.toggleSide }, { label: 'Assets', key: 'T', run: () => U.toggleShelf() }, { label: 'Hide all controls', key: 'Ctrl Space', run: U.toggleHud }, '-', ...[['auto', 'automatic'], ['on', 'orbits the view'], ['off', 'zooms the view']].map(([k, l]) => ({ label: `Two-finger scroll: ${l}${pad === k ? '  ✓' : ''}`, run: () => { pad = k; keep('trackpad', k); } })), '-', { label: 'All keys', key: '?', run: U.keyHelp }], b.left, b.bottom + 4); },
});
const local = () => { state.ctx.sel.size || state.ctx.isLocal() ? (state.ctx.local([...state.ctx.sel]), act.frame()) : D.toast('Select an object first.'); };
const undo = async (redo) => { const n = await (redo ? state.ctx.redo() : state.ctx.undo()); if (!n) D.toast(redo ? 'There is nothing to redo.' : 'There is nothing to undo.'); };
const saveAll = async () => { if (state.mode === 'asset') await A.saveAsset().catch(() => {}); await D.save(); };

// ---------------------------------------------------------------- mouse
let lastClick = null;
/** Click: selects the nearest object. A second click in the same place selects the object behind it. */
function select(m, e) {
  const c = state.ctx, map = state.mode === 'object', g = map ? V.groundAt(state.terrain, m.x, m.y) : null, reach = g ? g.distanceTo(V.rayAt(m.x, m.y).origin) + 0.3 : Infinity;
  const all = [...new Set(V.pickAll(m.x, m.y, [c.root()], () => true).filter((h) => h.distance <= reach).map((h) => c.idOf(h.object)))].filter((i) => i !== undefined), open = all.filter((i) => !map || !D.byId(i)?.locked);
  const again = lastClick && Math.hypot(m.x - lastClick.x, m.y - lastClick.y) < 4 && lastClick.mode === state.mode; lastClick = { ...m, mode: state.mode }; let id = open[0]; if (again && open.length > 1 && c.sel.has(c.active) && open.includes(c.active)) id = open[(open.indexOf(c.active) + 1) % open.length];
  if (id === undefined) { if (!e.shiftKey) c.sel.clear(); if (all.length) D.toast(`"${c.name(all[0])}" is locked. To unlock it, click the lock in the list of objects.`); }
  else if (e.shiftKey) { if (c.sel.has(id) && c.active === id) c.sel.delete(id); else { c.sel.add(id); c.active = id; } } else { c.sel.clear(); c.sel.add(id); c.active = id; } refresh();
}
const put = (id, on) => { const c = state.ctx; if (!on) c.sel.delete(id); else { c.sel.add(id); c.active = id; } };
/** Box: each object with a visible part in the box. mode: set, add, subtract. */
function boxSelect(a, b, mode) {
  const c = state.ctx, [x0, x1, y0, y1] = [Math.min(a.x, b.x), Math.max(a.x, b.x), Math.min(a.y, b.y), Math.max(a.y, b.y)], v = new THREE.Vector3(), hit = new Set(), test = (p) => p.front && p.x >= x0 && p.x <= x1 && p.y >= y0 && p.y <= y1; if (mode === 'set') c.sel.clear();
  for (let i = 1; i < 6; i++) for (let j = 1; j < 6; j++) { const h = V.pick(x0 + ((x1 - x0) * i) / 6, y0 + ((y1 - y0) * j) / 6, [c.root()]), id = h && c.idOf(h.object); if (id !== undefined && id !== null) hit.add(id); }
  for (const id of c.ids()) { if (!c.selectable(id)) continue; let on = hit.has(id); if (!on) c.node(id).traverse((o) => { const P = o.isMesh && o.visible && o.geometry.attributes.position; if (on || !P) return; const jump = Math.max(1, Math.floor(P.count / 800)); for (let i = 0; i < P.count && !on; i += jump) on = test(V.toScreen(v.fromBufferAttribute(P, i).applyMatrix4(o.matrixWorld))); }); if (on) put(id, mode !== 'subtract'); }
  refresh();
}
/** Circle (C) and lasso: the origin of each object, as in Blender. */
const origins = (test, on) => { const c = state.ctx, v = new THREE.Vector3(); for (const id of c.ids()) if (c.selectable(id)) { const p = V.toScreen(c.node(id).getWorldPosition(v)); if (p.front && test(p)) put(id, on); } refresh(); };
let circle = null; const shape = (html) => { $('#draw').innerHTML = html; };
const drawCircle = () => shape(circle ? `<circle cx="${mouse.x}" cy="${mouse.y}" r="${circle.r}"/>` : ''), endCircle = () => { circle = null; drag = null; drawCircle(); U.tip(''); };
const paintCircle = (m, on) => { const h = V.pick(m.x, m.y, [state.ctx.root()], (q) => state.ctx.selectable(state.ctx.idOf(q))); if (h) put(state.ctx.idOf(h.object), on); origins((p) => Math.hypot(p.x - m.x, p.y - m.y) <= circle.r, on); };
const inLasso = (pts) => (p) => { let on = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const a = pts[i], b = pts[j]; if (a.y > p.y !== b.y > p.y && p.x < ((b.x - a.x) * (p.y - a.y)) / (b.y - a.y) + a.x) on = !on; } return on; };
function endBox() { boxNext = false; view.classList.remove('cross'); U.tip(''); }
view.addEventListener('mousedown', (e) => { if (e.button === 1) e.preventDefault(); });
view.addEventListener('contextmenu', (e) => e.preventDefault());
view.addEventListener('pointerdown', (e) => {
  if (e.target.closest('#ask,#talk,#axes')) return; const m = at(e); Object.assign(mouse, m, { inside: true }); if (document.activeElement !== view) { document.activeElement?.blur?.(); view.focus({ preventScroll: true }); }
  if (X.op && e.button === 1 && !e.altKey) { e.preventDefault(); drag = { kind: 'axis' }; view.setPointerCapture(e.pointerId); return X.pickAxis(e.shiftKey); }
  if (circle && !e.altKey) { e.preventDefault(); if (e.button === 2) return endCircle(); drag = { kind: 'circle', on: e.button === 0 && !e.shiftKey }; view.setPointerCapture(e.pointerId); return paintCircle(m, drag.on); }
  if (boxNext && e.button === 2) return endBox();
  if (boxNext && e.button === 1) { e.preventDefault(); drag = { kind: 'select', start: m, box: true, mode: 'subtract' }; view.setPointerCapture(e.pointerId); return endBox(); }
  if (e.button === 2 && (e.ctrlKey || e.metaKey) && !X.op && state.mode !== 'terrain') { drag = { kind: 'lasso', points: [m], on: !e.shiftKey }; view.setPointerCapture(e.pointerId); return; }
  if (e.button === 1 || (e.button === 0 && e.altKey && !X.op)) { e.preventDefault(); drag = { kind: e.shiftKey ? 'pan' : e.ctrlKey || e.metaKey ? 'zoom' : 'orbit', last: m }; view.setPointerCapture(e.pointerId); return; }
  if (X.op) { if (e.button === 0) X.confirm(); else if (e.button === 2) X.cancel(); return; } if (T.adjust) { T.endAdjust(e.button === 0); return; }
  if (e.button === 2) { if (e.shiftKey) { const p = V.groundAt(state.terrain, m.x, m.y); if (p) { state.cursor.copy(p); refresh(); } } else if (state.mode === 'terrain') { if (T.path.points.length) T.cancelPath(); } else { if (!state.ctx.sel.size) select(m, e); contextMenu(e); } return; }
  if (e.button !== 0) return; view.setPointerCapture(e.pointerId);
  if (state.mode === 'terrain') { drag = { kind: 'brush' }; T.startStroke(m, e); } else drag = { kind: 'select', start: m, box: boxNext, mode: boxNext ? (e.shiftKey ? 'subtract' : 'set') : e.shiftKey ? 'add' : e.ctrlKey ? 'subtract' : 'set' }; endBox();
});
let boxNext = false, clipFrom = null; const circleSize = 40; state.snap = keep('snap') === '1';
function contextMenu(e) {
  const c = state.ctx, n = c.sel.size; if (!n) return act.addMenu(); const o = state.mode === 'object' && D.byId(mapCtx.active);
  U.menu([{ title: n > 1 ? `${n} objects` : c.name([...c.sel][0]) }, o?.kind === 'asset' && { label: 'Edit asset', key: 'Tab', run: () => setMode('asset') }, { label: 'Duplicate', key: 'Shift D', run: () => act.duplicate() }, state.mode === 'object' && { label: 'Put on the ground', run: () => act.drop() }, { label: 'Rename', key: 'F2', run: () => U.renameDialog(c.active) }, { label: 'Hide', key: 'H', run: () => c.hide([...c.sel], true) }, '-', { label: 'Write to Claude about this', key: 'Space', run: C.focusAsk }, '-', { label: 'Delete', key: 'X', run: () => act.remove(true) }].filter(Boolean), e.clientX, e.clientY);
}
addEventListener('pointermove', (e) => {
  const m = at(e); Object.assign(mouse, m, { inside: view.contains(e.target) });
  if (drag && ['orbit', 'pan', 'zoom'].includes(drag.kind)) { const dx = m.x - drag.last.x, dy = m.y - drag.last.y; drag.last = m; if (drag.kind === 'orbit') V.orbit(dx, dy); else if (drag.kind === 'pan') V.pan(dx, dy); else V.zoom(1.01 ** dy); X.redraw(); refresh(); return; }
  if (circle) { drawCircle(); if (drag?.kind === 'circle') paintCircle(m, drag.on); return; } if (drag?.kind === 'lasso') { drag.points.push(m); return shape(`<polygon points="${drag.points.map((p) => `${p.x},${p.y}`).join(' ')}"/>`); }
  if (X.op) return X.moveTransform(m, e); if (T.adjust) return T.moveAdjust(m); if (drag?.kind === 'brush') return T.moveStroke(m, e); if (state.mode === 'terrain') return T.hoverAt(mouse.inside ? m : null);
  if (drag?.kind === 'select' && (drag.moved ||= Math.hypot(m.x - drag.start.x, m.y - drag.start.y) > 4)) { const a = drag.start; $('#box').style.cssText = `display:block;left:${Math.min(a.x, m.x)}px;top:${Math.min(a.y, m.y)}px;width:${Math.abs(a.x - m.x)}px;height:${Math.abs(a.y - m.y)}px`; }
});
const release = (e) => { const d = drag; drag = null; if (!d) return; if (d.kind === 'axis') return X.pickEnd(); if (d.kind === 'lasso') { shape(''); if (d.points.length > 2) { origins(inLasso(d.points), d.on); } return; } if (d.kind === 'brush') T.endStroke(); if (d.kind === 'select') { $('#box').style.display = 'none'; const m = at(e); if (e.type === 'pointercancel') return; d.moved ? boxSelect(d.start, m, d.mode) : d.box || select(m, e); } };
addEventListener('pointerup', release); addEventListener('pointercancel', release);
view.addEventListener('wheel', (e) => {
  if (e.target.closest('#talk-log,textarea')) return; e.preventDefault(); if (circle) { circle.r = Math.min(400, Math.max(5, circle.r * (e.deltaY > 0 ? 1.15 : 1 / 1.15))); return drawCircle(); } const touch = pad === 'on' || (pad === 'auto' && MAC && (e.deltaX !== 0 || (e.wheelDeltaY && e.wheelDeltaY === -3 * e.deltaY))), k = e.deltaMode === 1 ? 33 : 1;
  if (touch) { if (e.ctrlKey || e.metaKey) V.zoom(1.012 ** e.deltaY); else if (e.shiftKey) V.pan(-e.deltaX, -e.deltaY); else V.orbit(-e.deltaX * 0.7, -e.deltaY * 0.7); }
  else if (e.shiftKey) V.pan(0, -(e.deltaY || e.deltaX) * k * 0.4); else if (e.ctrlKey) V.pan(-e.deltaY * k * 0.4, 0); else V.zoom(1.2 ** (Math.sign(e.deltaY) * Math.min(1, Math.abs(e.deltaY * k) / 60)));
  X.redraw(); T.ring(); refresh();
}, { passive: false });

// ---------------------------------------------------------------- keyboard
addEventListener('keydown', (e) => {
  if (U.menuOpen()) return U.menuKey(e); if (e.target.matches('input:not([type=range]):not([type=checkbox]),textarea,select')) { if (e.key === 'Escape') e.target.blur(); return; }
  const letter = /^Key[A-Z]$/.test(e.code), k = letter && (e.altKey || e.key.length > 1) ? e.code[3].toLowerCase() : e.key.length === 1 ? e.key.toLowerCase() : e.key, ctrl = e.ctrlKey || e.metaKey, { shiftKey: shift, altKey: alt } = e, c = state.ctx, used = () => e.preventDefault();
  if (X.op) { used(); if (['Control', 'Shift', 'Meta'].includes(e.key)) return X.modifiers(e); return void X.keyTransform(k, e); } if (T.adjust) { used(); if (k === 'Enter') T.endAdjust(true); if (k === 'Escape') T.endAdjust(false); return; } if (drag?.kind === 'brush') return used();
  if (circle) { used(); if (['Escape', 'Enter'].includes(k)) endCircle(); if (k === '+' || k === '-') { circle.r = Math.min(400, Math.max(5, circle.r * (k === '+' ? 1.15 : 1 / 1.15))); drawCircle(); } return; } if (boxNext && k === 'Escape') { used(); return endBox(); }
  if (ctrl && k === 's') { used(); return void saveAll(); } if (ctrl && k === 'z') { used(); return void undo(shift); } if (ctrl && k === 'y') { used(); return void undo(true); }
  if (k === 'Tab') { used(); if (ctrl) return act.modeMenu(); if (shift) return act.snap(); const o = D.byId(mapCtx.active); return void setMode(state.mode !== 'object' ? 'object' : o?.kind === 'asset' && mapCtx.sel.has(o.id) ? 'asset' : 'terrain'); }
  if ((k === 'PageUp' || k === 'PageDown') && state.mode !== 'asset') { used(); const i = state.maps.findIndex((m) => m.id === state.mapId) + (k === 'PageUp' ? -1 : 1), n = state.maps.length; return void act.openPlace(state.maps[(i + n) % n].id); }
  // view: numpad, or the number keys above the letters
  const n = /^(?:Numpad|Digit)(\d)$/.exec(e.code)?.[1];
  if (n && !alt && !shift && !(state.mode !== 'terrain' && T.path.points.length)) { used(); const s = 15 / 0.4, go = { 1: () => V.viewAxis(ctrl ? 'back' : 'front'), 3: () => V.viewAxis(ctrl ? 'left' : 'right'), 7: () => V.viewAxis(ctrl ? 'bottom' : 'top'), 9: () => V.orbit(180 / 0.4, 0), 5: V.toggleOrtho, 0: V.gameView, 4: () => (ctrl ? V.pan(60, 0) : V.orbit(s, 0)), 6: () => (ctrl ? V.pan(-60, 0) : V.orbit(-s, 0)), 8: () => (ctrl ? V.pan(0, 60) : V.orbit(0, s)), 2: () => (ctrl ? V.pan(0, -60) : V.orbit(0, -s)) }[n]; go?.(); return refresh(); }
  if (e.code === 'NumpadDecimal') { used(); return act.frame(); } if (e.code === 'Backquote' || e.code === 'IntlBackslash') { used(); return shift ? act.walk() : act.viewMenu(); } if (k === 'Home') { used(); return act.frame(true); } if (e.code === 'NumpadAdd') return V.zoom(1 / 1.2); if (e.code === 'NumpadSubtract') return V.zoom(1.2);
  if (k === ' ' && ctrl) { used(); return U.toggleHud(); } if (k === ' ') { used(); return C.focusAsk(); } if (k === '?') { used(); return U.keyHelp(); } if (k === 'n' && !ctrl && (state.mode !== 'terrain')) return U.toggleSide(); if (k === 't' && !ctrl && !shift && state.mode === 'object') return U.toggleShelf();
  if (shift && k === 's' && !ctrl && state.mode !== 'terrain') { used(); return act.snapMenu(); } if (shift && k === 'c' && !ctrl) { state.cursor.set(0, 0, state.terrain.height(0, 0)); act.frame(true); return refresh(); }
  if (state.mode === 'terrain') {
    if (ctrl) return; if (T.path.points.length) { if (k === 'Enter') return T.finishPath(); if (k === 'Escape') return T.cancelPath(); if (k === 'Backspace') { used(); T.path.points.pop(); T.drawPath(); return refresh(); } }
    if (k === 'f') { used(); return T.startAdjust(shift ? 'strength' : 'radius', mouse); } if (k === '[' || k === ']') { T.tool.radius = Math.min(80, Math.max(0.5, T.tool.radius * (k === ']' ? 1.15 : 1 / 1.15))); T.ring(); return refresh(); }
    const b = shift ? (k === 't' ? 'flatten' : null) : { x: 'draw', v: 'draw', s: 'smooth', g: 'grab', n: 'noise', p: 'path', b: 'paint' }[k]; if (b) act.brush(b); return;
  }
  if (ctrl) { if (k === 'c') { clip = state.mode === 'object' ? [...c.sel].map((i) => structuredClone(D.byId(i))) : []; clipFrom = state.mapId; if (clip.length) D.toast(`Copied: ${clip.length}`); } if (k === 'v' && clip.length && state.mode === 'object') { used(); const far = clipFrom !== state.mapId, mid = [0, 1].map((n) => clip.reduce((s, o) => s + o.position[n], 0) / clip.length), low = Math.min(...clip.map((o) => o.position[2])); D.change('Paste', () => { mapCtx.sel.clear(); for (const o of clip) { const q = { ...structuredClone(o), id: D.newId(), name: D.nextName(o.name) }; if (far) q.position = [q.position[0] - mid[0] + state.cursor.x, q.position[1] - mid[1] + state.cursor.y, q.position[2] - low + state.cursor.z].map(D.r3); state.map.objects.push(q); mapCtx.sel.add(q.id); mapCtx.active = q.id; } }); } if (k === 'i') { used(); const s = c.ids().filter((i) => c.selectable(i) && !c.sel.has(i)); c.sel.clear(); s.forEach((i) => c.sel.add(i)); refresh(); } if (k === 'a') used(); return; }
  if (alt) { used(); const key = { g: 'position', r: 'rotation', s: 'scale' }[k]; if (key && c.sel.size) return void c.clear(key, [...c.sel]); if (k === 'a') { c.sel.clear(); return refresh(); } if (k === 'h') { const s = c.hidden(); if (s.length) c.hide(s, false); s.forEach((i) => c.sel.add(i)); return refresh(); } if (k === 'd') return void act.duplicate(); return; }
  if (shift) { if (k === 'a') { used(); return state.mode === 'object' ? act.addMenu() : undefined; } if (k === 'd') return void act.duplicate(); if (k === 'r') return void X.repeat().then((ok) => ok || D.toast('There is no transform to repeat.')); if (k === 'l' || k === 'g') return state.mode === 'object' ? act.similarMenu() : undefined; if (k === 'h') return c.hide(c.ids().filter((i) => !c.sel.has(i)), true); if (k === '/') return local(); return; }
  switch (k) {
    case 'g': case 'r': case 's': if (c.sel.size) act.transform({ g: 'move', r: 'rotate', s: 'scale' }[k]); break;
    case 'e': if (D.byId(mapCtx.active)?.marker === 'street' && c.sel.size === 1) act.duplicate(); break;
    case 'a': c.ids().filter((i) => c.selectable(i)).forEach((i) => c.sel.add(i)); if (!c.sel.has(c.active)) c.active = [...c.sel][0] ?? null; refresh(); break;
    case 'b': boxNext = true; view.classList.add('cross'); U.tip('Box: drag to select   Shift or middle mouse: deselect   Esc: cancel'); break; case 'c': circle = { r: circleSize }; drawCircle(); U.tip('Circle: drag to select   Shift or middle mouse: deselect   Wheel: size   Esc: finish'); break; case ',': act.orientMenu(); break; case 'w': break; case 'h': if (c.sel.size) c.hide([...c.sel], true); break; case 'x': used(); act.remove(false); break; case 'Delete': act.remove(true); break; case 'Backspace': if (MAC) act.remove(true); break;
    case '.': act.pivotMenu(); break; case '/': used(); local(); break; case 'F2': used(); if (c.active !== null && c.sel.has(c.active)) U.renameDialog(c.active); break; case 'Escape': C.showTalk(false); break;
  }
});

addEventListener('keyup', (e) => { if (X.op && ['Control', 'Shift', 'Meta'].includes(e.key)) X.modifiers(e); }); X.onSnapKey(() => act.snap());

// ---------------------------------------------------------------- start
document.querySelectorAll('.modes button').forEach((b) => { b.onclick = () => setMode(b.dataset.mode); });
$('#t-snap').onclick = () => act.snap(); const flip = (u) => () => { V.groundUniforms[u].value = V.groundUniforms[u].value ? 0 : 1; refresh(); }; $('#t-grid').onclick = flip('uGrid'); $('#t-lines').onclick = flip('uLines'); $('#t-streets').onclick = () => D.showStreets(!state.streets); $('#t-out').onclick = () => D.showExterior(!state.exterior);
$('#t-walk').onclick = () => act.walk(); $('#menu-view').onclick = act.viewMenu; $('#dock-show').onclick = () => U.toggleShelf(true); $('#t-list').onclick = U.toggleList; $('#back').onclick = () => setMode('object'); $('#help').onclick = U.keyHelp;
$('#godot').onclick = async (e) => { const b = e.currentTarget; b.disabled = true; b.classList.add('busy'); try { await saveAll(); const r = await call('POST', 'godot'); D.toast(r.lines.join('\n'), !r.ok); } catch (err) { D.toast(err.message, true); } b.disabled = false; b.classList.remove('busy'); };
addEventListener('beforeunload', (e) => { if (state.dirtyMap || state.dirtyGround || A.edit.dirty) { saveAll(); e.preventDefault(); } });
new ResizeObserver(() => { V.resize(); V.draw(); }).observe(view);
try {
  D.onOpened((nav) => { if (nav) { Object.assign(V.nav, nav); V.nav.target = nav.target.clone(); V.updateCamera(); } else { Object.assign(V.nav, { yaw: 45, tilt: 50, fov: 39.6, ortho: false, auto: false, game: null }); act.frame(true); V.zoom(0.75); } T.hoverAt(null); });
  const data = await call('GET', 'start'); await document.fonts.load('600 34px Ui').catch(() => {}); await D.start(data); $('#godot').hidden = !data.godot_project; document.title = `Map editor: ${data.project}`; C.init(data); U.drawShelf(); V.resize(); act.frame(true); if (data.map.view) { Object.assign(V.nav, data.map.view); V.nav.target.fromArray(data.map.view.target_xyz); } V.updateCamera(); refresh(); V.loop(); if (notice()) D.toast(notice(), true); if (location.hash === '#walk') act.walk(); if (data.problems.length) D.toast(data.problems.slice(0, 6).join('\n'), true);
  const ev = events(); let lost = false; ev.addEventListener('map', (m) => { const d = JSON.parse(m.data); state.maps = d.maps; refresh(); D.pull(d.revisions); }); ev.addEventListener('claude', (m) => C.add(JSON.parse(m.data))); ev.addEventListener('claude_status', (m) => C.setBusy(JSON.parse(m.data).busy));
  let q = Promise.resolve(); ev.addEventListener('assets', () => { q = q.then(async () => { const changed = await D.loadAssets((await call('GET', 'assets')).list); if (changed.length) { U.drawShelf(); await A.fileChanged(); refresh(); } }).catch((e) => D.toast(e.message, true)); });
  ev.onerror = () => { if (!lost) { lost = true; D.toast('The editor server stopped. Start it again, then reload this page.', true); } }; ev.onopen = () => { lost = false; };
} catch (e) { D.toast(e.message, true); }
globalThis.editor = { W, D, V, T, X, A, U, setMode, THREE }; // for tests and for the browser console
