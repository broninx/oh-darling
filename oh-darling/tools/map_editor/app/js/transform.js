// Move, rotate and scale with the mouse and the keyboard, as in Blender (G, R, S).
import * as THREE from 'three';
import * as V from './view.js';
import { state, mapCtx, DEG, refresh, endTag, inside, others, support, mountOf, socketNear, byId, assets } from './doc.js';

export let op = null;
const vec = (x, y, z) => new THREE.Vector3(x, y, z), AX = { x: vec(1, 0, 0), y: vec(0, 1, 0), z: vec(0, 0, 1) }, COLOR = { x: '#ee5a55', y: '#8fcf4a', z: '#5b9df5' };
const guides = new THREE.Group(); V.overlay.add(guides);
const line = (a, b, color) => { const l = new THREE.Line(new THREE.BufferGeometry().setFromPoints([a, b]), new THREE.LineBasicMaterial({ color, depthTest: false, transparent: true, opacity: 0.9 })); l.renderOrder = 9; return l; };

let last = null; // the last finished transform, for Shift+R
/** type: move | rotate | scale. options: { onCancel, before, name, stick, tag } */
export function startTransform(type, mouse, options = {}) {
  const ctx = state.ctx, inSel = (o) => { for (let p = o.parent; p; p = p.parent) if ([...ctx.sel].some((i) => ctx.node(i) === p)) return true; return false; };
  const ids = [...ctx.sel].filter((i) => ctx.node(i) && !inSel(ctx.node(i))); if (!ids.length) return false;
  const items = ids.map((id) => {
    const o = ctx.node(id); o.updateWorldMatrix(true, false); const p = vec(), q = new THREE.Quaternion(), s = vec(); o.matrixWorld.decompose(p, q, s); o.getWorldQuaternion(q);
    const inv = o.parent.matrixWorld.clone().invert(), pq = o.parent.getWorldQuaternion(new THREE.Quaternion()).invert();
    return { id, o, p, q, s0: o.scale.clone(), inv, pq, lift: ctx === mapCtx ? p.z - state.terrain.height(p.x, p.y) : 0 };
  });
  const pivot = vec(); if (state.pivot === 'cursor') pivot.copy(state.cursor); else if (state.pivot === 'active' && items.some((i) => i.id === ctx.active)) pivot.copy(items.find((i) => i.id === ctx.active).p); else { items.forEach((i) => pivot.add(i.p)); pivot.divideScalar(items.length); }
  const c = V.toScreen(pivot);
  op = { type, ctx, ids, items, pivot, center: c, before: options.before || ctx.begin(), name: options.name || { move: 'Move', rotate: 'Rotate', scale: 'Scale' }[type], onCancel: options.onCancel, stick: options.stick, tag: options.tag, from: { ...mouse }, at: { ...mouse }, last: { ...mouse }, axis: null, plane: false, space: state.orient, nums: ['', '', ''], n: 0, turn: 0, ball: [0, 0], angle: Math.atan2(c.y - mouse.y, mouse.x - c.x), text: '', run: null };
  state.moving = true; if (ctx === mapCtx) { op.skip = new Set(ids); if (inside()) for (const i of items) i.rest = i.p.z - support(i.p.x, i.p.y, i.p.z + 0.05, op.skip); }
  apply(); return true;
}
export function moveTransform(mouse, e) {
  const k = e.shiftKey ? 0.1 : 1, dx = (mouse.x - op.last.x) * k, dy = (mouse.y - op.last.y) * k; op.at.x += dx; op.at.y += dy; op.last = { ...mouse };
  const a = Math.atan2(op.center.y - op.at.y, op.at.x - op.center.x); let d = a - op.angle; if (d > Math.PI) d -= 2 * Math.PI; if (d < -Math.PI) d += 2 * Math.PI; op.turn += d; op.angle = a; op.ball[0] += dx; op.ball[1] += dy;
  if (op.picking) pick(op.picking === 'plane'); op.ctrl = e.ctrlKey || e.metaKey; op.shift = e.shiftKey; apply();
}
/** Middle mouse button during a transform: the axis that is nearest to the mouse movement. With Shift: the plane. */
export function pickAxis(plane) { if (op.axis) { op.axis = null; op.plane = false; apply(); } else { op.picking = plane ? 'plane' : 'line'; pick(plane); apply(); } }
export const pickEnd = () => { if (op) op.picking = null; };
function pick(plane) {
  const m = op.type === 'move' ? [op.at.x - op.from.x, op.at.y - op.from.y] : [op.at.x - op.center.x, op.at.y - op.center.y]; if (Math.hypot(...m) < 5) return; const B = axes(op.space, op.items[0]); let best = null, most = -1;
  for (const c of 'xyz') { const q = V.toScreen(op.pivot.clone().addScaledVector(B[c], V.nav.dist * 0.05)), v = [q.x - op.center.x, q.y - op.center.y], l = Math.hypot(...v); if (l < 0.5) continue; const f = Math.abs(v[0] * m[0] + v[1] * m[1]) / l; if (f > most) { most = f; best = c; } }
  op.axis = best; op.plane = plane && op.type !== 'rotate';
}
export function keyTransform(key, e) {
  if (key === 'Enter' || key === ' ') return confirm(); if (key === 'Escape') return cancel();
  if ('xyz'.includes(key) && key.length === 1) { // first press: the orientation. Second press: the other one. Third press: free
    const plane = e.shiftKey && op.type !== 'rotate', other = state.orient === 'global' ? 'local' : 'global';
    if (op.axis !== key || op.plane !== plane) Object.assign(op, { axis: key, plane, space: state.orient }); else if (op.space === state.orient) op.space = other; else Object.assign(op, { axis: null, plane: false, space: state.orient }); op.trackball = false; return apply();
  }
  const now = op.nums[op.n];
  if (/^[0-9.,]$/.test(key)) { op.nums[op.n] += key.replace(',', '.'); return apply(); }
  if (key === '-') { op.nums[op.n] = now.startsWith('-') ? now.slice(1) : `-${now}`; return apply(); }
  if (key === '/') { op.nums[op.n] = now.includes('/') ? now.replace('1/', '') : now.startsWith('-') ? `-1/${now.slice(1)}` : `1/${now}`; return apply(); }
  if (key === 'Backspace') { if (!op.nums.some(Boolean)) { op.tabbed = false; op.n = 0; return apply(); } op.nums[op.n] = e.ctrlKey || e.metaKey ? '' : now.replace(/(1\/|.)$/, ''); return apply(); }
  if (key === 'Tab' && e.shiftKey && !e.ctrlKey) { toggleSnap(); return apply(); }
  if (key === 'c' && !e.ctrlKey) { Object.assign(op, { axis: null, plane: false, space: state.orient }); return apply(); }
  if (key === 'Tab') { if (op.type === 'rotate' || (op.axis && !op.plane)) return; const k = op.plane ? 2 : 3; op.tabbed = true; op.n = (op.n + (e.ctrlKey ? k - 1 : 1)) % k; return apply(); }
  if (key === 'r' && op.type === 'rotate') { op.trackball = !op.trackball; op.axis = null; op.ball = [0, 0]; op.turn = 0; return apply(); }
  const next = { g: 'move', r: 'rotate', s: 'scale' }[key];
  if (next && next !== op.type) { if (!op.stick) op.items.forEach((i) => put(i)); const { before, onCancel, name, last: m, tag } = op; op = null; startTransform(next, m, { before, onCancel, tag, name: onCancel ? name : undefined }); }
}
const put = (i, p = i.p, q = i.q, s = i.s0) => { i.o.position.copy(p).applyMatrix4(i.inv); i.o.quaternion.copy(i.pq).multiply(q); i.o.scale.copy(s); };
/** The X, Y and Z directions of an orientation. In "local", each object has its own. */
function axes(space, item) { const q = space === 'local' ? item.q : space === 'view' ? V.camera().quaternion : new THREE.Quaternion(); return { x: AX.x.clone().applyQuaternion(q), y: AX.y.clone().applyQuaternion(q), z: AX.z.clone().applyQuaternion(q) }; }
const onPlane = (m, n) => { const r = V.rayAt(m.x, m.y), d = r.direction.dot(n); return Math.abs(d) < 1e-4 ? null : r.origin.clone().addScaledVector(r.direction, op.pivot.clone().sub(r.origin).dot(n) / d); };
const onLine = (m, a) => { const r = V.rayAt(m.x, m.y), w = op.pivot.clone().sub(r.origin), b = a.dot(r.direction), k = 1 - b * b; return k < 1e-3 ? null : (b * r.direction.dot(w) - a.dot(w)) / k; };
const read = (t) => { const v = t.includes('/') ? 1 / parseFloat(t.replace('1/', '')) : parseFloat(t); return Number.isFinite(v) ? v : null; };

function apply() {
  const main = op.items.find((i) => i.id === op.ctx.active) || op.items[0], space = op.axis || op.type === 'move' || op.type === 'scale' ? op.space : 'global', B = axes(space, main), of = (i) => (space === 'local' ? axes('local', i) : B), typed = op.nums.map(read), hasTyped = typed.some((v) => v !== null), view = AX.z.clone().applyQuaternion(V.camera().quaternion);
  const free = op.axis ? (op.plane ? 'xyz'.replace(op.axis, '') : op.axis) : 'xyz', where = op.axis ? ` ${op.plane ? 'locking' : 'along'} ${space} ${op.axis.toUpperCase()}` : space === 'global' ? '' : ` ${space}`, field = (k) => (op.n === k && (op.nums[k] || op.tabbed) ? `[${op.nums[k] || '0'}]` : op.nums[k] || '0');
  const surface = op.ctx === mapCtx && (op.stick || (state.snap && !op.ctrl)), steps = op.ctrl && (op.stick || !state.snap || op.type !== 'move'), alone = state.pivot === 'individual';
  op.run = null;
  if (op.type === 'move' && !op.axis && !hasTyped && surface && onSurface()) { guides.clear(); const i = op.items[0], d = i.o.getWorldPosition(vec()).sub(i.p); op.run = (j) => put(j, j.p.clone().add(d)); V.shadows(); return refresh(); }
  if (op.type === 'move') {
    let along = null, d = vec(); // along: distance on each axis
    if (hasTyped) along = Object.fromEntries([...free].map((c, k) => [c, typed[k] || 0]));
    else if (op.axis && !op.plane) { const a = B[op.axis], p = onLine(op.from, a), q = onLine(op.at, a); let t = p === null || q === null ? (op.from.y - op.at.y) * V.nav.dist * 0.001 : q - p; if (steps) t = step(t, op.shift ? 0.1 : 1); along = { [op.axis]: t }; }
    else {
      const ground = surface && !op.plane, n = op.plane ? B[op.axis] : view; let p, q;
      if (ground) { p = op.stick ? op.pivot.clone() : V.groundAt(state.terrain, op.from.x, op.from.y) || onPlane(op.from, AX.z); q = V.groundAt(state.terrain, op.at.x, op.at.y) || onPlane(op.at, AX.z); } else { p = onPlane(op.from, n); q = onPlane(op.at, n); }
      if (p && q) d = q.sub(p); if (steps) d.set(...d.toArray().map((v) => step(v, op.shift ? 0.1 : 1))); if (op.plane) along = Object.fromEntries([...free].map((c) => [c, d.dot(B[c])]));
    }
    const shift = (i) => { if (!along) return d; const A = of(i), v = vec(); for (const c in along) v.addScaledVector(A[c], along[c]); return v; }, lands = surface && !(op.axis === 'z' && !op.plane) && !hasTyped;
    op.run = (i) => { const p = i.p.clone().add(shift(i)); if (lands) p.z = inside() ? (i.rest <= 0.3 ? support(p.x, p.y, p.z + 0.4, op.skip || new Set([i.id])) + i.rest : p.z) : state.terrain.height(p.x, p.y) + i.lift; put(i, p); };
    const show = along || { x: d.x, y: d.y, z: d.z }; op.text = `Move ${hasTyped || op.nums.some(Boolean) || op.tabbed ? [...free].map((c, k) => `${c.toUpperCase()}: ${field(k)}`).join('  ') : [...free].map((c) => `${c.toUpperCase()}: ${show[c].toFixed(3)}`).join('  ')} m${where}${lands ? '  (snap)' : ''}`;
  } else if (op.type === 'rotate' && op.trackball) {
    const k = op.ctrl ? (v) => step(v, 5) : (v) => v, [x, y] = op.ball.map((v) => k(v * 0.5)), Q = V.camera().quaternion, q = new THREE.Quaternion().setFromAxisAngle(AX.y.clone().applyQuaternion(Q), x * DEG).multiply(new THREE.Quaternion().setFromAxisAngle(AX.x.clone().applyQuaternion(Q), y * DEG));
    op.run = (i, c) => put(i, alone ? i.p : i.p.clone().sub(c).applyQuaternion(q).add(c), q.clone().multiply(i.q)); op.text = `Trackball ${x.toFixed(1)}°, ${y.toFixed(1)}°`;
  } else if (op.type === 'rotate') {
    const dir = op.axis ? B[op.axis] : view; let t = typed[0] !== null ? typed[0] * DEG : op.turn * (dir.dot(view) < 0 ? -1 : 1); if (op.ctrl && !hasTyped) t = step(t, (op.shift ? 1 : 5) * DEG);
    op.run = (i, c) => { const q = new THREE.Quaternion().setFromAxisAngle(op.axis ? of(i)[op.axis] : view, op.axis || !hasTyped ? t : -t); put(i, alone ? i.p : i.p.clone().sub(c).applyQuaternion(q).add(c), q.multiply(i.q)); }; op.text = `Rotate ${op.nums[0] ? field(0) : (t / DEG).toFixed(2)}°${where}`;
  } else {
    const from = [op.from.x - op.center.x, op.from.y - op.center.y], at = [op.at.x - op.center.x, op.at.y - op.center.y]; let f = Math.hypot(...at) / Math.max(4, Math.hypot(...from)); if (from[0] * at[0] + from[1] * at[1] < 0) f = -f; if (op.ctrl) f = step(f, op.shift ? 0.01 : 0.1);
    const k = { x: 1, y: 1, z: 1 }, one = hasTyped && !op.tabbed && op.nums[0] !== ''; [...free].forEach((c, n) => { k[c] = (hasTyped ? (one ? typed[0] : typed[n] ?? 1) : f) || 0.0001; });
    op.run = (i, c) => {
      const A = of(i), R = new THREE.Matrix4().makeBasis(A.x, A.y, A.z), S = R.clone().multiply(new THREE.Matrix4().makeScale(k.x, k.y, k.z)).multiply(R.clone().transpose()), s = i.s0.clone();
      if (k.x === k.y && k.y === k.z) s.multiplyScalar(k.x); else for (const n of 'xyz') { const u = AX[n].clone().applyQuaternion(i.q), w = u.clone().applyMatrix4(S); s[n] *= w.length() * (w.dot(u) < 0 ? -1 : 1); }
      put(i, alone ? i.p : i.p.clone().sub(c).applyMatrix4(S).add(c), i.q, s);
    }; op.text = `Scale ${hasTyped || op.tabbed ? (one ? field(0) : [...free].map((c, n) => `${c.toUpperCase()}: ${field(n)}`).join('  ')) : f.toFixed(4)}${where}`;
  }
  for (const i of op.items) op.run(i, op.pivot);
  guides.clear(); if (op.axis) for (const i of space === 'local' ? op.items : [main]) { const A = of(i), o = space === 'local' ? i.p : op.pivot; for (const c of free) guides.add(line(o.clone().addScaledVector(A[c], -2000), o.clone().addScaledVector(A[c], 2000), COLOR[c])); }
  V.shadows(); refresh();
}
/** Interiors: objects stand on the surface under the mouse (floor, table, shelf) or hang on a wall. Doors go into door openings, also in the town. */
function onSurface() {
  const o = op.items.length === 1 ? byId(op.items[0].id) : null, door = o?.kind === 'asset' && /^doors?$/i.test(assets.get(o.asset)?.category), room = inside(), roots = [V.mapRoot], accept = others(op.skip); if (!room && !door) return false; if (!room && !op.stick && !state.snap) return false;
  const hit = V.surfaceAt(op.at.x, op.at.y, roots, accept), g = V.groundAt(state.terrain, op.at.x, op.at.y), q = hit || (g && { point: g, normal: AX.z.clone() }); if (!q) return room;
  if (door) { const s = socketNear(q.point, op.skip); if (s) { put(op.items[0], s.point, new THREE.Quaternion().setFromAxisAngle(AX.z, s.turn)); op.text = 'Door opening'; return true; } if (!room) return false; }
  const mount = mountOf(o), i = op.items[0], snap = (v) => (op.ctrl ? step(v, op.shift ? 0.01 : 0.1) : v);
  if (mount === 'wall') { const wall = Math.abs(q.normal.z) < 0.5, p = q.point.clone(); if (wall) { p.z = snap(p.z); put(i, p.addScaledVector(q.normal, 0.004), new THREE.Quaternion().setFromAxisAngle(AX.z, Math.atan2(q.normal.x, -q.normal.y))); } else put(i, p.setZ(p.z + 1.5)); op.text = wall ? `On the wall, ${p.z.toFixed(2)} m high` : 'Point at a wall'; return true; }
  const side = q.normal.z < 0.6; if (side) q.point.addScaledVector(q.normal, 0.05);
  op.hit0 ||= op.stick ? op.pivot.clone() : (V.surfaceAt(op.from.x, op.from.y, roots, accept)?.point || V.groundAt(state.terrain, op.from.x, op.from.y) || q.point.clone());
  const dx = snap(q.point.x - op.hit0.x), dy = snap(q.point.y - op.hit0.y); let z = 0;
  for (const i of op.items) { const p = i.p.clone(); p.x += dx; p.y += dy; if (mount === 'ceiling' && op.stick) p.z = state.map.floor.height; else if (op.stick || i.rest <= 0.3) p.z = support(p.x, p.y, q.point.z + (side ? 0 : 0.4), op.skip) + (op.stick ? 0 : i.rest); put(i, p); z = p.z; }
  op.text = `Move ${dx.toFixed(2)}, ${dy.toFixed(2)} m  (${z.toFixed(2)} m high)`; return true;
}
const step = (v, s) => Math.round(v / s) * s;
export function confirm() { const o = op; op = null; state.moving = false; guides.clear(); if (o.run && !o.stick) last = { type: o.type, run: o.run, copy: o.tag === 'duplicate' }; o.ctx.commit(o.name, o.before, o.ids, o.tag); }
export function cancel() { const o = op; op = null; state.moving = false; guides.clear(); if (o.onCancel) o.onCancel(); else { o.items.forEach((i) => put(i)); if (o.tag) endTag(); V.shadows(); refresh(); } }
/** Ctrl and Shift work at once, also when the mouse does not move. */
export function modifiers(e) { if (!op) return; op.ctrl = e.ctrlKey || e.metaKey; op.shift = e.shiftKey; apply(); }
let toggleSnap = () => {}; export const onSnapKey = (f) => { toggleSnap = f; };
export const redraw = () => op && apply();
/** Shift+R: does the last transform again. After Shift+D it also makes a new copy. */
export async function repeat() {
  if (!last || op || !state.ctx.sel.size) return false; const { type, run, copy } = last; if (copy) await state.ctx.duplicate([...state.ctx.sel]);
  if (!startTransform(type, { x: 0, y: 0 }, copy ? { tag: 'duplicate' } : {})) return false; op.items.forEach((i) => run(i, op.pivot)); op.run = run; confirm(); return true;
}
