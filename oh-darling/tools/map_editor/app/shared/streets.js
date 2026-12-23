// Streets: one continuous network from simple lines. Used by the browser editor and by cli.mjs.
// Each street is a list of points. This file joins all streets, then cuts clean borders between the surfaces:
//   road > lane > pavement > square > path > walk > trail     (a surface on the left cuts a surface on the right)
// A road has a raised kerb. The kerb goes down at each lane, path and crossing. Coordinates: Blender axes, metres.
import { ClipperLib as C, earcut } from '../vendor/geometry/geometry.js';
import { curvePoints } from './terrain.js';

export const STREET_TYPES = {
  road: { label: 'Road with pavements', width: 5, side: 1.6 },
  lane: { label: 'Lane, stone setts', width: 3.6 },
  path: { label: 'Gravel path', width: 2 },
  walk: { label: 'Flagstone walk', width: 1.3 },
  trail: { label: 'Earth trail', width: 1.1 },
  square: { label: 'Square (area)', area: true },
  paving: { label: 'Pavement (area)', area: true },
  court: { label: 'Setts (area)', area: true },
  gravel: { label: 'Gravel (area)', area: true },
  crossing: { label: 'Crossing', width: 2.6 },
};
const Z = { road: 0.05, lane: 0.06, kerb: 0.16, pavement: 0.155, square: 0.155, path: 0.05, walk: 0.06, trail: 0.03, low: 0.07 };
const hex = (h) => [1, 3, 5].map((i) => { const v = parseInt(h.slice(i, i + 2), 16) / 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; });
const COLOR = Object.fromEntries(Object.entries({ road: '#5b5d60', lane: '#8c857b', pavement: '#b7ae9e', square: '#c8b99c', band: '#a3937b', path: '#c2ad86', walk: '#b3aa9b', trail: '#8d7150', kerb: '#d0c9bc', edging: '#8f877a', paint: '#e6e1d3', skirt: '#857c6d' }).map(([k, v]) => [k, hex(v)]));

// ---------------------------------------------------------------- polygons (clipper works with whole numbers)

const S = 1000, toC = (p) => p.map(([x, y]) => ({ X: Math.round(x * S), Y: Math.round(y * S) })), fromC = (p) => p.map((q) => [q.X / S, q.Y / S]);
const { ctUnion, ctDifference, ctIntersection } = C.ClipType, NZ = C.PolyFillType.pftNonZero;
function bool(type, a, b = []) { const c = new C.Clipper(), out = new C.Paths(); if (!a.length) return []; c.AddPaths(a, C.PolyType.ptSubject, true); if (b.length) c.AddPaths(b, C.PolyType.ptClip, true); c.Execute(type, out, NZ, NZ); return C.Clipper.CleanPolygons(out, 3).filter((p) => p.length > 2 && Math.abs(C.Clipper.Area(p)) > 0.004 * S * S); }
const union = (...a) => bool(ctUnion, a.flat()), minus = (a, ...b) => bool(ctDifference, a, b.flat()), both = (a, b) => (b.length ? bool(ctIntersection, a, b) : []);
function grow(paths, d, end = C.EndType.etClosedPolygon, join = C.JoinType.jtRound) { if (!paths.length) return []; const o = new C.ClipperOffset(3, 0.012 * S), out = new C.Paths(); o.AddPaths(paths, join, end); o.Execute(out, d * S); return out; }
/** Rounds the inner corners of the joints, as a real kerb does. */
const fillet = (paths, r) => grow(grow(paths, r), -r);
const ribbon = (line, w) => union(grow([toC(line)], w / 2, C.EndType.etOpenButt));
/** Outer rings with their holes. */
function islands(paths) {
  const c = new C.Clipper(), tree = new C.PolyTree(), out = []; if (!paths.length) return out; c.AddPaths(paths, C.PolyType.ptSubject, true); c.Execute(ctUnion, tree, NZ, NZ);
  const walk = (n) => { for (const k of n.Childs()) { if (!k.IsHole()) out.push([k.Contour(), ...k.Childs().map((h) => h.Contour())].map(fromC)); walk(k); } }; walk(tree); return out;
}
class Edges { // distance to the border of polygons, with a grid for speed
  constructor(paths, reach) { this.r = reach; this.cells = new Map(); this.paths = paths; for (const p of paths.map(fromC)) p.forEach((a, i) => { const b = p[(i + 1) % p.length]; for (let x = Math.floor((Math.min(a[0], b[0]) - reach) / 4); x <= Math.floor((Math.max(a[0], b[0]) + reach) / 4); x++) for (let y = Math.floor((Math.min(a[1], b[1]) - reach) / 4); y <= Math.floor((Math.max(a[1], b[1]) + reach) / 4); y++) { const k = x * 100003 + y; if (!this.cells.has(k)) this.cells.set(k, []); this.cells.get(k).push([a, b]); } }); }
  border(x, y) { let best = this.r; for (const [a, b] of this.cells.get(Math.floor(x / 4) * 100003 + Math.floor(y / 4)) || []) best = Math.min(best, segment(x, y, a, b)); return best; }
  has(x, y) { return contains(this.paths, x, y); }
  far(x, y) { return this.has(x, y) ? 0 : this.border(x, y); }
}
const segment = (x, y, a, b) => { const dx = b[0] - a[0], dy = b[1] - a[1], t = Math.min(1, Math.max(0, ((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy || 1))); return Math.hypot(x - a[0] - dx * t, y - a[1] - dy * t); };
const contains = (paths, x, y) => { const q = { X: Math.round(x * S), Y: Math.round(y * S) }; let n = 0; for (const p of paths) { const r = C.Clipper.PointInPolygon(q, p); if (r === -1) return true; if (r) n++; } return n % 2 === 1; };
const mix = (a, b, t) => a + (b - a) * Math.min(1, Math.max(0, t));
const noise = (x, y) => { const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); };

// ---------------------------------------------------------------- the network

/** The points of a street are objects of the map: { kind: 'marker', marker: 'street', street: ID, type, width, side, n: ORDER }. The first point gives the type and the width. */
export function streetLines(map) {
  const by = new Map(); for (const o of map.objects) if (o.marker === 'street') { if (!by.has(o.street)) by.set(o.street, []); by.get(o.street).push(o); }
  return [...by].map(([id, list]) => { list.sort((a, b) => (a.n || 0) - (b.n || 0)); const o = list[0], t = STREET_TYPES[o.type] || STREET_TYPES.path, p = list.map((q) => [q.position[0], q.position[1]]), s = { id, type: o.type || 'path', area: t.area, width: o.width || t.width, side: o.side ?? t.side ?? 0, straight: o.straight }; return { ...s, points: p, line: s.area || s.straight || p.length < 3 ? p : curvePoints(p, 0.5) }; }).filter((s) => s.line.length > (s.area ? 2 : 1));
}
const near = (line, p) => { let best = { d: Infinity }; for (let i = 0; i < line.length - 1; i++) { const [a, b] = [line[i], line[i + 1]], dx = b[0] - a[0], dy = b[1] - a[1], t = Math.min(1, Math.max(0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy || 1))), q = [a[0] + dx * t, a[1] + dy * t], d = Math.hypot(p[0] - q[0], p[1] - q[1]); if (d < best.d) best = { d, q, dir: [dx, dy], edge: (i === 0 && t === 0) || (i === line.length - 2 && t === 1) }; } return best; };

export function makeNetwork(map) {
  const all = streetLines(map), of = (...t) => all.filter((s) => t.includes(s.type)), roads = of('road'), lanes = of('lane'), mouths = [];
  // A road or lane that stops near another road continues to its centre line: no gap in a joint.
  for (const s of [...roads, ...lanes]) for (const end of [0, 1]) {
    const p = end ? s.line.at(-1) : s.line[0]; let hit = null;
    for (const r of roads) if (r !== s) { const n = near(r.line, p); if (n.d < r.width / 2 + r.side + 1.5 && (!hit || n.d < hit.n.d)) hit = { n, r }; }
    if (!hit) continue; if (hit.n.d > 0.01) end ? s.line.push(hit.n.q) : s.line.unshift(hit.n.q); if (!hit.n.edge) mouths.push({ s, end, road: hit.r });
  }
  const strip = (list, extra = 0) => union(...list.map((s) => ribbon(s.line, s.width + extra * 2)), []), areas = (t) => union(of(t).map((s) => C.Clipper.Orientation(toC(s.points)) ? toC(s.points) : toC(s.points).reverse()));
  const road = fillet(strip(roads), 2.6);
  const hard = fillet(union(road, strip(lanes), areas('court')), 1.6), lane = minus(hard, road);
  const wide = fillet(union(...roads.map((s) => ribbon(s.line, s.width + s.side * 2)), areas('paving'), road), 1.2);
  const pavement = minus(wide, road, lane), square = minus(areas('square'), road, lane, pavement), paved = union(road, lane, pavement, square);
  const pathRaw = fillet(union(strip(of('path')), areas('gravel')), 0.9), path = minus(pathRaw, paved), p2 = union(paved, path);
  const walk = minus(strip(of('walk')), p2), p3 = union(p2, walk), trail = minus(wobble(strip(of('trail'))), p3), whole = union(p3, trail);
  const cross = of('crossing').map((s) => ({ ...s, zone: ribbon(s.line, s.width) })), crossing = union(...cross.map((c) => c.zone), []);
  const L = new Edges(union(lane, crossing), 3), R = new Edges(road, 3), P = new Edges(union(pavement, square), 3), H = new Edges(paved, 3), H3 = new Edges(p3, 3), W = new Edges(whole, 3);
  const Rm = new Edges(road, 0.1), soft = new Edges(union(path, walk, trail), 0.1), Sq = new Edges(union(pavement, square), 0.1);
  const net = { all, roads, lanes, cross, mouths, road, lane, pavement, square, path, walk, trail, paved, whole, W, H, H3, R };
  /** Height of a surface above the ground. A pavement goes down to a lane or a crossing; a path goes up to a pavement. */
  net.lift = (kind, x, y) => {
    if (kind === 'road') return Z.road; if (kind === 'lane') return Z.lane;
    if (kind === 'pavement' || kind === 'square' || kind === 'kerb') { const z = Z[kind] - 0.155, d = Math.max(L.far(x, y), (R.border(x, y) - 1.1) * 1.2); return mix(Z.low, 0.155, (d - 0.15) / 1.1) + z; }
    const up = P.far(x, y), at = Z[kind]; return up < 1.2 ? mix(net.lift('pavement', x, y), at, up / 1.2) : at;
  };
  /** Height of the street surface above the ground at a point, or 0. */
  net.above = (x, y) => (!W.has(x, y) ? 0 : Rm.has(x, y) ? Z.road : contains(lane, x, y) ? Z.lane : Sq.has(x, y) ? net.lift('pavement', x, y) : soft.has(x, y) ? net.lift(contains(path, x, y) ? 'path' : contains(walk, x, y) ? 'walk' : 'trail', x, y) : 0);
  return net;
}
/** An earth trail has no straight border. */
function wobble(paths) { return union(paths.map((p) => { const f = fromC(p), out = []; f.forEach((a, i) => { const b = f[(i + 1) % f.length], n = Math.max(1, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 0.6)); for (let k = 0; k < n; k++) { const x = a[0] + ((b[0] - a[0]) * k) / n, y = a[1] + ((b[1] - a[1]) * k) / n, j = 0.22; out.push([x + (noise(x, y) - 0.5) * j, y + (noise(y, x) - 0.5) * j]); } }); return toC(out); })); }

// ---------------------------------------------------------------- triangles

class Mesh { constructor() { this.p = []; this.n = []; this.c = []; } tri(a, b, c, color, normal) { for (const v of [a, b, c]) { this.p.push(...v); this.n.push(...normal(v)); this.c.push(...color); } } get count() { return this.p.length / 9; } }
const cutDiagonal = (poly, k, low) => { const f = (p) => p[0] - p[1] - k, out = []; for (let i = 0; i < poly.length; i++) { const a = poly[i], b = poly[(i + 1) % poly.length], da = f(a), db = f(b), ia = low ? da <= 0 : da >= 0, ib = low ? db <= 0 : db >= 0; if (ia) out.push(a); if (ia !== ib && Math.abs(da - db) > 1e-9) { const t = da / (da - db); out.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); } } return out; };
const areaOf = (p) => { let s = 0; for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length]; s += a[0] * b[1] - b[0] * a[1]; } return s / 2; };

/** Cuts polygons along the ground triangles and along the stones, so that each piece lies on the ground. */
function pieces(paths, terrain, gx, gy, visit) {
  if (!paths.length) return; const cell = terrain.cell, ox = -terrain.width / 2, oy = -terrain.depth / 2, lines = paths.map(fromC), all = lines.flat();
  const range = (list, k, o, g) => [Math.floor((Math.min(...list.map((p) => p[k])) - o) / g), Math.ceil((Math.max(...list.map((p) => p[k])) - o) / g)], rect = (x0, y0, x1, y1) => [toC([[x0, y0], [x1, y0], [x1, y1], [x0, y1]])];
  let lo = [Infinity, Infinity], hi = [-Infinity, -Infinity]; for (const p of all) { lo = [Math.min(lo[0], p[0]), Math.min(lo[1], p[1])]; hi = [Math.max(hi[0], p[0]), Math.max(hi[1], p[1])]; }
  const edge = new Set(), key = (a, b) => a * 65536 + b; // cells that a border crosses
  for (const p of lines) p.forEach((a, i) => { const b = p[(i + 1) % p.length], [x0, x1] = range([a, b], 0, ox, gx), [y0, y1] = range([a, b], 1, oy, gy); for (let x = x0 - 1; x <= x1; x++) for (let y = y0 - 1; y <= y1; y++) if (x1 - x0 < 2 || y1 - y0 < 2 || segment(ox + (x + 0.5) * gx, oy + (y + 0.5) * gy, a, b) <= Math.hypot(gx, gy) * 0.51) edge.add(key(x, y)); });
  const give = (q, a, b) => { const k = (Math.floor(((a + 0.5) * gx) / cell) - Math.floor(((b + 0.5) * gy) / cell)) * cell + ox - oy; for (const low of [true, false]) { const w = cutDiagonal(q, k, low); if (w.length > 2 && areaOf(w) > 1e-6) visit(w, a, b); } };
  for (let a = Math.floor((lo[0] - ox) / gx); a * gx + ox < hi[0]; a++) {
    const x0 = ox + a * gx, x1 = x0 + gx, y0 = Math.floor((lo[1] - oy) / gy), y1 = Math.ceil((hi[1] - oy) / gy), col = bool(ctIntersection, paths, rect(x0, lo[1] - 1, x1, hi[1] + 1)); if (!col.length) continue;
    for (let b = y0; b < y1; b++) {
      const c0 = oy + b * gy, c1 = c0 + gy; if (!edge.has(key(a, b))) { if (contains(col, x0 + gx / 2, c0 + gy / 2)) give([[x0, c0], [x1, c0], [x1, c1], [x0, c1]], a, b); continue; }
      const c = new C.Clipper(), part = new C.Paths(); c.AddPaths(col, C.PolyType.ptSubject, true); c.AddPaths(rect(x0, c0, x1, c1), C.PolyType.ptClip, true); c.Execute(ctIntersection, part, NZ, NZ); if (!part.length) continue;
      for (const rings of part.length === 1 ? [[fromC(part[0])]] : islands(part)) { const flat = [], holes = []; rings.forEach((r, i) => { if (i) holes.push(flat.length / 2); r.forEach((p) => flat.push(...p)); }); const t = earcut(flat, holes); for (let i = 0; i < t.length; i += 3) { const T = [0, 1, 2].map((k) => [flat[t[i + k] * 2], flat[t[i + k] * 2 + 1]]), s = areaOf(T); if (Math.abs(s) < 1e-6) continue; if (s < 0) T.reverse(); give(T, a, b); } }
    }
  }
}

/** Makes the triangles. Returns { surface, collision }: arrays p (positions), n (normals), c (linear colours). */
export function buildStreets(map, terrain, net = makeNetwork(map)) {
  const surface = new Mesh(), solid = new Mesh(), g = (x, y) => terrain.height(x, y), e = terrain.cell;
  const slope = ([x, y]) => { const a = (g(x - e, y) - g(x + e, y)) / (2 * e), b = (g(x, y - e) - g(x, y + e)) / (2 * e), l = 1 / Math.hypot(a, b, 1); return [a * l, b * l, l]; };
  const at = (kind, p, more = 0) => [p[0], p[1], g(p[0], p[1]) + net.lift(kind, p[0], p[1]) + more], shade = (c, v) => c.map((q) => q * v);
  const fan = (m, w, z, color, normal) => { const v = w.map(z); for (let i = 1; i < v.length - 1; i++) m.tri(v[0], v[i], v[i + 1], color, normal); };
  const lay = (kind, paths, gx, gy, color) => pieces(paths, terrain, gx, gy, (w, a, b) => { fan(surface, w, (p) => at(kind, p), color(a, b), slope); });
  lay('road', net.road, 1, 1, (a, b) => shade(COLOR.road, 0.97 + noise(a >> 1, b >> 1) * 0.06));
  lay('lane', net.lane, 0.25, 0.5, (a, b) => shade(COLOR.lane, 0.8 + noise(a, b + (a & 1) * 0.5) * 0.34));
  lay('pavement', net.pavement, 0.5, 0.5, (a, b) => shade(COLOR.pavement, 0.9 + noise((a + (b & 1)) >> 1, b) * 0.15));
  lay('square', net.square, 0.5, 0.5, (a, b) => { const u = ((a % 10) + 10) % 10, v = ((b % 10) + 10) % 10; return !u || !v ? shade(COLOR.band, 0.95 + noise(a, b) * 0.1) : shade(COLOR.square, 0.88 + noise((a - (u ? 1 : 0)) / 3 | 0, (b - (v ? 1 : 0)) / 3 | 0) * 0.17); });
  lay('path', net.path, 1, 1, (a, b) => shade(COLOR.path, 0.95 + noise(a, b) * 0.09));
  lay('walk', net.walk, 0.5, 0.5, (a, b) => shade(COLOR.walk, 0.86 + noise(a, b) * 0.2));
  lay('trail', net.trail, 0.5, 0.5, (a, b) => shade(COLOR.trail, 0.92 + noise(a, b) * 0.14));

  // Borders: kerb stones, edging stones and the hidden sides. `run` gives pieces of a border with the surface on the left.
  const run = (paths, step, visit) => { for (const rings of islands(paths)) for (const r of rings) { let n = 0; r.forEach((a, i) => { const b = r[(i + 1) % r.length], l = Math.hypot(b[0] - a[0], b[1] - a[1]), k = Math.max(1, Math.round(l / step)), nx = (b[1] - a[1]) / (l || 1), ny = (a[0] - b[0]) / (l || 1); for (let j = 0; j < k; j++) visit([a[0] + ((b[0] - a[0]) * j) / k, a[1] + ((b[1] - a[1]) * j) / k], [a[0] + ((b[0] - a[0]) * (j + 1)) / k, a[1] + ((b[1] - a[1]) * (j + 1)) / k], [nx, ny], n++); }); } };
  const quad = (m, a, b, c, d, color, normal) => { m.tri(a, b, c, color, normal); m.tri(a, c, d, color, normal); }, push = (p, n, d) => [p[0] + n[0] * d, p[1] + n[1] * d];
  const outer = (paths, d) => { const o = grow(paths, d); return o; };
  const ringBand = (paths, d, visit) => { const inner = paths, band = d > 0 ? minus(outer(inner, d), inner) : minus(inner, grow(inner, d)); visit(band); };
  // Kerb: a band of stones around the road, with an upright face. The kerb is not made where the map has no pavement or lane.
  const paveKerb = both(minus(outer(net.road, 0.17), net.road), union(net.pavement, net.lane, net.square));
  pieces(paveKerb, terrain, 1, 1, (w, a, b) => fan(surface, w, (p) => at('kerb', p, 0.004), shade(COLOR.kerb, 0.93 + noise(a, b) * 0.1), slope));
  const ends = new Edges(net.whole, 0.2);
  run(net.road, 0.8, (a, b, n) => { const m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], q = push(m, n, 0.05), face = net.W.has(q[0], q[1]); const nn = () => [-n[0] * 0.9, -n[1] * 0.9, 0.44]; if (face) quad(surface, at('kerb', b, 0.004), at('road', b, -0.02), at('road', a, -0.02), at('kerb', a, 0.004), shade(COLOR.kerb, 0.86), nn); });
  // Edging stones: only where a surface meets the grass.
  const edging = (area, holder, w, kind, color) => { const band = both(area, minus(holder, grow(holder, -w))); pieces(band, terrain, 1, 1, (q, a, b) => fan(surface, q, (p) => at(kind, p, 0.012), shade(color, 0.92 + noise(a, b) * 0.12), slope)); };
  edging(net.pavement, net.paved, 0.14, 'pavement', COLOR.kerb); edging(net.square, net.paved, 0.3, 'square', COLOR.band); edging(net.lane, net.paved, 0.22, 'lane', COLOR.kerb); edging(net.path, union(net.paved, net.path), 0.12, 'path', COLOR.edging);
  const jointLine = both(net.square, minus(outer(net.pavement, 0.22), net.pavement)); pieces(jointLine, terrain, 1, 1, (q) => fan(surface, q, (p) => at('square', p, 0.008), COLOR.band, slope));
  const kindAt = (x, y) => (net.R.has(x, y) ? 'road' : contains(net.lane, x, y) ? 'lane' : contains(net.pavement, x, y) || contains(net.square, x, y) ? 'pavement' : contains(net.path, x, y) ? 'path' : contains(net.walk, x, y) ? 'walk' : 'trail');
  run(net.whole, 0.8, (a, b, n) => { const i = [(a[0] + b[0]) / 2 - n[0] * 0.04, (a[1] + b[1]) / 2 - n[1] * 0.04], k = kindAt(...i); if (k === 'trail') return; const low = (p) => [p[0], p[1], g(p[0], p[1]) - 0.35], nn = () => [n[0] * 0.8, n[1] * 0.8, 0.6]; quad(surface, at(k, a, 0.012), low(a), low(b), at(k, b, 0.012), COLOR.skirt, nn); });

  // Painted lines.
  const paint = (paths) => pieces(both(paths, net.road), terrain, 1, 1, (w) => fan(surface, w, (p) => at('road', p, 0.008), COLOR.paint, slope));
  const crossings = outer(net.cross.map((c) => c.zone).flat(), 1), DASH = 2, GAP = 2, at2 = (l, d) => { for (let i = 0; i < l.length - 1; i++) { const [a, b] = [l[i], l[i + 1]], q = Math.hypot(b[0] - a[0], b[1] - a[1]); if (d <= q || i === l.length - 2) { const f = q ? Math.min(1, d / q) : 0; return [a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f]; } d -= q; } return l[0]; };
  // Centre line. It goes on past a side street. It stops only at a crossing, and where this road gives way to another road.
  // Each part has only full dashes, with the same space at its two ends.
  for (const r of net.roads) {
    if (r.width < 4.5 || r.line_paint === false) continue; const l = r.line, length = l.slice(1).reduce((n, p, i) => n + Math.hypot(p[0] - l[i][0], p[1] - l[i][1]), 0), ends = net.mouths.filter((m) => m.s === r), dash = [];
    const free = (d) => { const p = at2(l, d); return !contains(crossings, ...p) && ends.every((m) => (m.end ? length - d : d) > 25 || near(m.road.line, p).d > m.road.width / 2 + 1.2); };
    for (let d = 0, from = null; d <= length + 0.1; d += 0.1) {
      const ok = d <= length && free(d); if (ok) { from ??= d; continue; } if (from === null) continue;
      const size = d - from, n = Math.floor((size + GAP - 0.6) / (DASH + GAP)); let q = from + (size - n * DASH - (n - 1) * GAP) / 2; from = null;
      for (let k = 0; k < n; k++, q += DASH + GAP) dash.push(ribbon([0, 1, 2, 3, 4].map((e) => at2(l, q + (DASH * e) / 4)), 0.11));
    }
    paint(union(...dash, []));
  }
  for (const { s, end, road } of net.mouths) { // give-way lines where a street meets a road: along the edge of that road, on the half where the traffic arrives
    if (s.type !== 'road') continue; const l = end ? [...s.line].reverse() : s.line, q = []; let k = 0; while (k < l.length - 2 && near(road.line, l[k]).d < road.width / 2 + 0.5) k++; const [a, b] = [l[k], l[k + 1]], d = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, u = [(b[0] - a[0]) / d, (b[1] - a[1]) / d], side = [u[1], -u[0]];
    const edge = (t, far) => { let p = [a[0] - side[0] * t - u[0] * 3, a[1] - side[1] * t - u[1] * 3]; for (let i = 0; i < 160 && near(road.line, p).d < far; i++) p = [p[0] + u[0] * 0.05, p[1] + u[1] * 0.05]; return p; };
    let half = 0.5; while (half < s.width / 2 + 2.5 && net.R.has(...edge(half + 0.1, road.width / 2 + 0.6))) half += 0.1; const n = Math.max(1, Math.floor(half / 0.75)), t0 = (half - n * 0.75 + 0.25) / 2; for (let i = 0; i < n; i++) for (const f of [0.2, 0.5]) q.push(ribbon([edge(t0 + i * 0.75, road.width / 2 + f), edge(t0 + i * 0.75 + 0.5, road.width / 2 + f)], 0.13)); paint(union(...q, []));
  }
  for (const c of net.cross) { // zebra: full stripes only, the same space at the two kerbs
    const [a, b] = [c.line[0], c.line.at(-1)], d = Math.hypot(b[0] - a[0], b[1] - a[1]), u = [(b[0] - a[0]) / d, (b[1] - a[1]) / d], q = [], v = [u[1] * c.width * 0.45, -u[0] * c.width * 0.45]; let t0 = Infinity, t1 = 0;
    for (let t = 0; t <= d; t += 0.05) { const p = [a[0] + u[0] * t, a[1] + u[1] * t]; if ([-1, 0, 1].every((e) => net.R.has(p[0] + v[0] * e, p[1] + v[1] * e))) { t0 = Math.min(t0, t); t1 = Math.max(t1, t); } } if (t1 <= t0) continue;
    const n = Math.max(2, Math.floor((t1 - t0 - 0.2 + 0.5) / 1)), s0 = t0 + (t1 - t0 - (n - 0.5)) / 2; for (let i = 0; i < n; i++) q.push(ribbon([[a[0] + u[0] * (s0 + i), a[1] + u[1] * (s0 + i)], [a[0] + u[0] * (s0 + i + 0.5), a[1] + u[1] * (s0 + i + 0.5)]], c.width)); paint(union(...q, []));
  }

  // Collision: the same surfaces, but a ramp in place of the kerb and of the outer side. The player does not stop at a kerb.
  const inner = grow(net.road, -0.3), ramp = minus(net.road, inner), rim = new Edges(net.road, 0.5), up = () => [0, 0, 1], put = (paths, z) => pieces(paths, terrain, 1, 1, (w) => fan(solid, w, z, COLOR.road, up));
  put(inner, (p) => at('road', p)); put(ramp, (p) => { const d = rim.border(...p), q = [p[0], p[1]], k = net.W.border(...p) < 0.02 ? 0.05 : net.lift('kerb', ...q); return [p[0], p[1], g(...p) + mix(k, Z.road, d / 0.28)]; });
  for (const k of ['lane', 'pavement', 'square', 'path', 'walk']) put(net[k], (p) => at(k === 'square' ? 'pavement' : k, p));
  run(net.whole, 1, (a, b, n) => { const i = [(a[0] + b[0]) / 2 - n[0] * 0.04, (a[1] + b[1]) / 2 - n[1] * 0.04], k = kindAt(...i); if (k === 'trail') return; const o = (p) => { const q = push(p, n, 0.35); return [q[0], q[1], g(...q) - 0.03]; }; quad(solid, at(k, a), o(a), o(b), at(k, b), COLOR.road, up); });
  return { surface, solid, net };
}

/** A .glb file for Godot: the visible mesh, and a mesh with "-colonly" for the collision. */
export function streetsGlb({ surface, solid }) {
  const buffers = [], views = [], accessors = []; let size = 0;
  const add = (data, type, ctype, extra = {}) => { const bytes = new Uint8Array(data.buffer, data.byteOffset, data.byteLength); views.push({ buffer: 0, byteOffset: size, byteLength: bytes.length }); buffers.push(bytes); size += bytes.length; const pad = (4 - (size % 4)) % 4; if (pad) { buffers.push(new Uint8Array(pad)); size += pad; } accessors.push({ bufferView: views.length - 1, componentType: ctype, count: data.length / { VEC3: 3, VEC4: 4, SCALAR: 1 }[type], type, ...extra }); return accessors.length - 1; };
  const byte = (v) => Math.round(255 * Math.min(1, Math.max(0, v)));
  const mesh = (m, look) => { // equal corners are stored one time
    const seen = new Map(), index = new Uint32Array(m.p.length / 3), p = [], n = [], c = [], lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
    for (let i = 0; i < index.length; i++) {
      const k = i * 3, at = [m.p[k], m.p[k + 2], -m.p[k + 1]].map(Math.fround), up = look ? [m.n[k], m.n[k + 2], -m.n[k + 1]].map((v) => Math.round(v * 100) / 100) : [], tint = look ? [byte(m.c[k]), byte(m.c[k + 1]), byte(m.c[k + 2])] : [], key = `${at.map((v) => Math.round(v * 2000))}|${up}|${tint}`; let q = seen.get(key);
      if (q === undefined) { q = seen.size; seen.set(key, q); p.push(...at); n.push(...up); if (look) c.push(...tint, 255); at.forEach((v, a) => { lo[a] = Math.min(lo[a], v); hi[a] = Math.max(hi[a], v); }); } index[i] = q;
    }
    const a = { POSITION: add(new Float32Array(p), 'VEC3', 5126, { min: lo, max: hi }) }; if (look) { a.NORMAL = add(new Float32Array(n), 'VEC3', 5126); a.COLOR_0 = add(new Uint8Array(c), 'VEC4', 5121, { normalized: true }); } return { primitives: [{ attributes: a, indices: add(index, 'SCALAR', 5125), ...(look ? { material: 0 } : {}) }] };
  };
  const meshes = [mesh(surface, true), mesh(solid, false)], bin = new Uint8Array(size); let q = 0; for (const b of buffers) { bin.set(b, q); q += b.length; }
  return { json: { asset: { version: '2.0', generator: 'map_editor streets' }, scene: 0, scenes: [{ nodes: [0, 1] }], nodes: [{ name: 'Streets', mesh: 0 }, { name: 'Streets_ground-colonly', mesh: 1 }], meshes, materials: [{ name: 'Streets', pbrMetallicRoughness: { baseColorFactor: [1, 1, 1, 1], metallicFactor: 0, roughnessFactor: 1 } }], accessors, bufferViews: views, buffers: [{ byteLength: size }] }, bin };
}
