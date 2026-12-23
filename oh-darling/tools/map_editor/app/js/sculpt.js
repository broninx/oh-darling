// Terrain mode: brushes, path curve, random generator.
import * as THREE from 'three';
import * as V from './view.js';
import { brush as dab, carvePath, curvePoints, generate, autoPaint, SHAPES, GENERATOR_DEFAULTS, groundIndex } from '../shared/terrain.js';
import { state, snapshot, commit, refresh, lastTag, endTag, syncAll, r3, byId, mapCtx, toast } from './doc.js';

export const BRUSHES = [
  { id: 'draw', label: 'Raise', key: 'X', help: 'Raises the ground. Hold Ctrl to lower it.' },
  { id: 'smooth', label: 'Smooth', key: 'S', help: 'Makes the ground smooth. Hold Shift with any brush for the same effect.' },
  { id: 'flatten', label: 'Flatten', key: 'Shift T', help: 'Makes the ground level, at the height where you start.' },
  { id: 'grab', label: 'Grab', key: 'G', help: 'Pulls the ground up or down with the mouse.' },
  { id: 'noise', label: 'Rough', key: 'N', help: 'Adds small random bumps. Hold Ctrl for the opposite.' },
  { id: 'path', label: 'Path', key: 'P', help: 'Click points to draw a curve. Enter makes a level path. Esc cancels.' },
  { id: 'paint', label: 'Paint', key: 'B', help: 'Paints the selected ground type.' },
];
export const tool = { kind: 'draw', radius: 8, strength: 0.5, ground: groundIndex('gravel'), width: 4, soft: 3, level: true, paintPath: true };
export const gen = { ...GENERATOR_DEFAULTS, ...SHAPES.hills, shape: 'hills' }; delete gen.label;
export let stroke = null, adjust = null; export const path = { points: [] };
let hover = null;

const lifts = () => new Map(state.map.objects.map((o) => [o.id, o.position[2] - state.terrain.height(o.position[0], o.position[1])]));
const follow = (l) => { for (const o of state.map.objects) { const z = state.terrain.height(o.position[0], o.position[1]) + l.get(o.id), n = mapCtx.node(o.id); if (n) n.position.z = z; } };
const settle = (l) => { for (const o of state.map.objects) o.position[2] = r3(state.terrain.height(o.position[0], o.position[1]) + l.get(o.id)); state.cursor.z = state.terrain.height(state.cursor.x, state.cursor.y); };
/** Runs a change of the whole ground. All objects keep their distance to the ground. */
export function groundChange(name, run, options) { const b = snapshot(true), l = lifts(), old = state.terrain; run(); V.forgetRange(); old === state.terrain ? V.updateGround(state.terrain) : V.buildGround(state.terrain); settle(l); V.updateWater(state.terrain, state.map.water); commit(name, b, options); syncAll(); refresh(); }

export function hoverAt(m) { hover = m && V.groundAt(state.terrain, m.x, m.y); ring(); if (tool.kind === 'path') drawPath(); }
export function ring(p = hover) {
  const on = state.mode === 'terrain' && p, u = V.groundUniforms; const r = tool.kind === 'path' ? tool.width / 2 : tool.radius;
  if (on) u.uBrush.value.set(p.x, p.y, r, tool.kind === 'paint' || tool.kind === 'path' ? 0.4 : 0.2 + tool.strength); else u.uBrush.value.w = 0; u.uPaint.value = stroke?.kind === 'smooth' ? 1 : 0; V.invalidate();
}
export function startStroke(m, e) {
  const p = V.groundAt(state.terrain, m.x, m.y);
  if (tool.kind === 'path') { if (p) { path.points.push([r3(p.x), r3(p.y)]); drawPath(); refresh(); } return; }
  if (!p) return; const kind = e.shiftKey ? 'smooth' : tool.kind; endTag();
  stroke = { kind, last: p, before: snapshot(true), lifts: lifts(), y: m.y, start: kind === 'grab' ? state.terrain.heights.slice() : null, level: state.terrain.height(p.x, p.y), noise: null, rest: 0 };
  if (kind !== 'grab') one(p, e);
}
function one(p, e) {
  const s = stroke, r = tool.radius, sign = e.ctrlKey || e.metaKey ? -1 : 1, amount = { draw: tool.strength * r * 0.035 * sign, noise: tool.strength * r * 0.03 * sign, smooth: Math.max(0.15, tool.strength), flatten: tool.strength * 0.5, paint: 1 }[s.kind];
  const box = dab(state.terrain, s.kind, p.x, p.y, r, amount, { level: s.level, ground: tool.ground, get noise() { return s.noise; }, set noise(v) { s.noise = v; } }); if (box) V.updateGround(state.terrain, box);
}
export function moveStroke(m, e) {
  if (!stroke) return hoverAt(m);
  if (stroke.kind === 'grab') {
    const k = (2 * V.nav.dist * Math.tan((V.nav.fov * Math.PI) / 360)) / V.size.h / Math.max(0.6, Math.abs(Math.sin((V.nav.tilt * Math.PI) / 180))); let h = (stroke.y - m.y) * k * (e.shiftKey ? 0.1 : 1); if (e.ctrlKey || e.metaKey) h = Math.round(h * 2) / 2; stroke.text = `Grab ${h.toFixed(2)} m`;
    const box = dab(state.terrain, 'grab', stroke.last.x, stroke.last.y, tool.radius, h, { start: stroke.start }); if (box) V.updateGround(state.terrain, box); ring(stroke.last);
  } else {
    const p = V.groundAt(state.terrain, m.x, m.y); if (!p) return; const gap = Math.max(state.terrain.cell * 0.3, tool.radius * 0.1), a = stroke.last, d = Math.hypot(p.x - a.x, p.y - a.y), n = Math.floor((d + stroke.rest) / gap);
    for (let i = 1; i <= Math.min(n, 60); i++) { const f = Math.min(1, (i * gap - stroke.rest) / d); one({ x: a.x + (p.x - a.x) * f, y: a.y + (p.y - a.y) * f }, e); }
    stroke.rest = d + stroke.rest - n * gap; stroke.last = p; hover = p; ring();
  }
  V.forgetRange(); follow(stroke.lifts); V.invalidate();
}
export function endStroke() { const s = stroke; if (!s) return; stroke = null; settle(s.lifts); V.forgetRange(); commit(BRUSHES.find((b) => b.id === s.kind).label, s.before); syncAll(); refresh(); ring(); }

// F and Shift+F: size and strength with the mouse
export function startAdjust(what, m) { if (tool.kind === 'path') what = 'width'; adjust = { what, x: m.x, old: tool[what], at: hover?.clone() || state.cursor.clone() }; refresh(); }
export function moveAdjust(m) { const d = m.x - adjust.x, k = (2 * V.nav.dist * Math.tan((V.nav.fov * Math.PI) / 360)) / V.size.h; tool[adjust.what] = adjust.what === 'strength' ? Math.min(1, Math.max(0.02, adjust.old + d / 300)) : Math.min(80, Math.max(0.5, adjust.old + d * k * (adjust.what === 'width' ? 2 : 1))); ring(adjust.at); refresh(); }
export function endAdjust(keep) { if (!keep) tool[adjust.what] = adjust.old; adjust = null; ring(); refresh(); }

const pathGroup = new THREE.Group(); V.overlay.add(pathGroup);
export function drawPath() {
  pathGroup.clear(); if (state.mode !== 'terrain' || tool.kind !== 'path' || !path.points.length) return V.invalidate();
  const t = state.terrain, up = ([x, y]) => new THREE.Vector3(x, y, t.height(x, y) + 0.12), all = hover ? [...path.points, [hover.x, hover.y]] : path.points, mid = curvePoints(all, 0.5), side = (s) => mid.map((p, i) => { const a = mid[Math.max(0, i - 1)], b = mid[Math.min(mid.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return up([p[0] - ((b[1] - a[1]) / l) * s, p[1] + ((b[0] - a[0]) / l) * s]); });
  const line = (pts, color) => { const l = new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts), new THREE.LineBasicMaterial({ color, depthTest: false })); l.renderOrder = 8; pathGroup.add(l); };
  if (mid.length > 1) { line(mid.map(up), '#ffb14a'); line(side(tool.width / 2), '#fff'); line(side(-tool.width / 2), '#fff'); }
  const dots = new THREE.Points(new THREE.BufferGeometry().setFromPoints(path.points.map(up)), new THREE.PointsMaterial({ color: '#ff7a1a', size: 9, sizeAttenuation: false, depthTest: false })); dots.renderOrder = 9; pathGroup.add(dots); V.invalidate();
}
export function finishPath() { if (path.points.length < 2) return toast('A path needs two points or more.'); const p = path.points; path.points = []; groundChange('Path', () => carvePath(state.terrain, p, { width: tool.width, soft: tool.soft, ground: tool.paintPath ? tool.ground : null, level: tool.level })); drawPath(); }
export function cancelPath() { path.points = []; drawPath(); refresh(); }

const waterLevel = () => (state.map.water.enabled ? state.map.water.level : null);
export const canTune = () => lastTag() === 'generator';
export function makeGround() { groundChange('Random ground', () => generate(state.terrain, gen, waterLevel()), { tag: 'generator' }); }
export const paintAll = () => groundChange('Paint by slope', () => autoPaint(state.terrain, waterLevel(), gen.seed));
export const flatAll = () => groundChange('Flat ground', () => { state.terrain.heights.fill(0); state.terrain.ground.fill(0); });
export const resizeGround = (w, d, c) => groundChange('Ground size', () => { state.terrain = state.terrain.resized(w, d, c); });
export { byId };
