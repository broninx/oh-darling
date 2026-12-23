// Makes the first version of the compact town, with the tools of the map editor. It replaces data/maps/town_map.json and town_terrain.json.
import fs from 'node:fs'; import crypto from 'node:crypto';
import * as S from '../package/tools/map_editor/lib/store.mjs';
import { Terrain, generate, carvePath, groundIndex } from '../package/tools/map_editor/app/shared/terrain.js';
import { makeNetwork, streetLines, STREET_TYPES } from '../package/tools/map_editor/app/shared/streets.js';
const F = JSON.parse(fs.readFileSync(new URL('./frames.json', import.meta.url))), R = Math.PI / 180, r3 = (v) => Math.round(v * 1000) / 1000;
let seed = 7; const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; }, pickOne = (l) => l[Math.floor(rnd() * l.length)];
const O = []; let count = 0; const id = () => crypto.createHash('sha1').update(`town2/${count++}`).digest('hex').slice(0, 8);
const add = (asset, x, y, rz = 0, name, more = {}) => { const o = { id: id(), name: name || asset, kind: 'asset', asset, position: [r3(x), r3(y), 0], rotation: [0, 0, r3(rz)], scale: [1, 1, 1], drop: true, ...more }; O.push(o); return o; };
const marker = (kind, x, y, rz, name, more = {}) => { const o = { id: id(), name, kind: 'marker', marker: kind, position: [r3(x), r3(y), 0], rotation: [0, 0, r3(rz)], scale: [1, 1, 1], drop: true, ...more }; O.push(o); return o; };
const street = (sid, type, pts, more = {}) => pts.forEach(([x, y], n) => O.push({ id: id(), name: sid.replaceAll('_', ' '), kind: 'marker', marker: 'street', street: sid, type, n, ...more, position: [x, y, 0], rotation: [0, 0, 0], scale: [1, 1, 1], drop: true }));

// ---------------------------------------------------------------- streets
street('high_street', 'road', [[-94, -33], [-62, -27], [-42, -18.5], [-26, -13.5], [-10, -11.8], [8, -11.8], [22, -10.6], [33, -7], [41, 0.5], [44, 11], [43, 23], [40.5, 34], [43, 50], [50, 84]], { width: 5.4, side: 1.8 });
street('low_road', 'road', [[-41, -18], [-43.5, -26], [-37, -33], [-24, -36.6], [-8, -37.6], [5, -35], [12.5, -27.5], [15, -19], [15, -11.4]], { width: 4.6, side: 1.4 });
street('hill_lane', 'lane', [[-28.5, -14], [-30.3, -6], [-33.4, 3], [-34.3, 13], [-31, 22.5], [-24.6, 27.4], [-17.6, 28.4]], { width: 3.6 });
street('hill_court', 'court', [...Array(16).keys()].map((k) => [r3(-17.2 + 3.8 * Math.cos(k * 22.5 * R)), r3(26.7 + 3.8 * Math.sin(k * 22.5 * R))]));
street('town_square', 'square', [[-15.5, -12], [15.5, -12], [15.5, 12.4], [13.6, 17.5], [-7.6, 17.5], [-12.4, 18.6], [-19, 12.6], [-15.5, 11]]);
street('park_north', 'path', [[24, -13.5], [23.4, -19], [26.6, -23.2]], { width: 2.2 });
street('park_ring', 'path', [...Array(12).keys(), 12].map((k) => [r3(30 + 6.4 * Math.cos((k * 30 + 15) * R)), r3(-28.6 + 6.4 * Math.sin((k * 30 + 15) * R))]), { width: 2 });
street('park_west', 'path', [[13.4, -25.5], [18.5, -28.2], [24, -28.6]], { width: 2.2 });
street('park_east', 'path', [[41.5, -1.5], [42, -8], [40.4, -14], [38, -19.6], [35.4, -24.8]], { width: 2 });
street('play_path', 'path', [[38.4, -18.4], [42.6, -19]], { width: 1.8 });
street('shelter_trail', 'trail', [[32, -34.6], [34.5, -39.5], [41, -42], [48, -40.5], [53.5, -42.5], [57.3, -40]], { width: 1.1 });
street('margins_trail', 'trail', [[-43, -28.5], [-48.5, -33], [-55, -36.4]], { width: 1.2 });
street('crossing_square', 'crossing', [[-3, -8.6], [-3, -15]], { width: 2.8 });
street('crossing_park', 'crossing', [[24.4, -6.8], [25.6, -13.2]], { width: 2.8 });
street('crossing_low', 'crossing', [[11.8, -19.5], [18.2, -18.7]], { width: 2.4 });
street('crossing_homes', 'crossing', [[-12.3, -34], [-12.3, -41]], { width: 2.4 });

// ---------------------------------------------------------------- buildings along the streets
const lines = new Map(streetLines({ objects: O }).map((s) => [s.id, s])), B = [];
const inFrame = (c, a, u, l) => [c[0] + Math.cos(a) * u - Math.sin(a) * l, c[1] + Math.sin(a) * u + Math.cos(a) * l];
function put(asset, x, y, front, name) { const f = F[asset], a = front * R; add(asset, x, y, front - f.front, name); const b = { asset, name, x, y, a, f, door: inFrame([x, y], a, ...f.door), gate: inFrame([x, y], a, f.F, f.door[1]) }; B.push(b); return b; }
/** Puts a building on the left side of a street. `near` is a point on the street; the front looks at the street. */
function along(sid, near, asset, name, { gap = 0.12, turn = 0, front = 'F' } = {}) {
  const s = lines.get(sid), f = F[asset], half = s.width / 2 + (s.side || 0.25); let best = 0; s.line.forEach((p, i) => { if (Math.hypot(p[0] - near[0], p[1] - near[1]) < Math.hypot(s.line[best][0] - near[0], s.line[best][1] - near[1])) best = i; });
  const p = s.line[best], q0 = s.line[Math.max(0, best - 8)], q1 = s.line[Math.min(s.line.length - 1, best + 8)], t = Math.atan2(q1[1] - q0[1], q1[0] - q0[0]), a = t - Math.PI / 2 + turn * R, mid = (f.l0 + f.l1) / 2;
  let d = half + gap + f[front]; for (let k = 0; k < 60; k++) { const c = inFrame(p, a, -d, -mid), ok = [f.l0, mid, f.l1, f.door[1]].every((l) => { const e = inFrame(c, a, f[front], l); return s.line.every((w) => Math.hypot(w[0] - e[0], w[1] - e[1]) > half + gap); }); if (ok) return put(asset, ...c, (a / R + 720) % 360, name); d += 0.1; }
  throw new Error(asset);
}
const hall = put('town_hall', 2.6, 22.2, 270, 'Town Hall'), coffee = put('coffee', -21.7, 6.3, 0, 'Coffee shop'), lav = put('store_a', -19.7, -1.1, 0, 'Lavender & Co'), storeB = put('store_b', -17.2, 17.9, 318, 'Flower and gift shop');
const padma = along('high_street', [26.5, -9.6], 'neon_padma', 'The Neon Padma', { front: 'wallF', gap: 0.15 }), bakery = along('high_street', [-38.6, -17], 'bakery', 'Bakery', { front: 'wallF', gap: 0.1 });
const mayor = along('high_street', [43.3, 20], 'home_hs_n1', "Mayor's home"), contractor = along('high_street', [41.2, 31], 'home_sr_1', "Head Contractor's home");
const h1 = along('hill_lane', [-33.9, 6.6], 'home_hs_s2', 'House on the hill 1'), h2 = along('hill_lane', [-33.9, 16], 'home_sr_e1', 'House on the hill 2'), h3 = along('hill_lane', [-29.6, 24.2], 'home_hs_s1', 'House on the hill 3'), h4 = along('hill_lane', [-19.6, 28.4], 'home_cl_2', 'House on the hill 4');
const mc = along('low_road', [4, -35.3], 'home_mc', "Protagonist's home"), pr = along('low_road', [-8, -37.6], 'home_cl_1', "PR agent's home"), s1 = along('low_road', [-19.4, -37.2], 'home_sr_e2', 'House on Low Road 1'), s2 = along('low_road', [-31, -35], 'home_sr_2', 'House on Low Road 2');

// ---------------------------------------------------------------- ground
const T = new Terrain(200, 180, 1); generate(T, { shape: 'hills', seed: 12, height: 7, size: 42, detail: 0.25, flat_centre: 0, edge: 7, erosion: 0.1, paint: false });
const C = [[-94, -33, 3], [-62, -27, 2.4], [-42, -18.5, 2.6], [-26, -13.5, 3.4], [-10, -11.8, 4], [8, -11.8, 4], [22, -10.6, 3.6], [33, -7, 3.4], [41, 0.5, 3.9], [44, 11, 4.9], [43, 23, 6], [40.5, 34, 6.6], [43, 50, 7], [50, 84, 8],
  [-43.5, -26, 1.7], [-37, -33, 1.1], [-24, -36.6, 0.8], [-8, -37.6, 0.8], [5, -35, 1.2], [12.5, -27.5, 2], [15, -19, 3.1],
  [-30.3, -6, 4.5], [-33.4, 3, 5.6], [-34.3, 13, 6.7], [-31, 22.5, 7.3], [-23, 28, 7.5], [-17, 29, 7.4], [-10, 17, 4.4],
  [0, -7, 4.1], [-13, 0, 4.2], [14, 0, 4.2], [0, 10, 4.4], [2, 22, 4.5], [-21, 6, 4.3], [-20, -1, 4.2], [-17, 17.5, 4.5], [25, 3, 4], [2, 36, 6.4],
  [24, -19, 2.7], [30, -22, 2.2], [30, -28.6, 2.1], [24, -28.6, 2.1], [40.4, -14, 2.8], [38, -20, 2.3], [47, -20, 2.3], [34, -39, 1.1], [41, -42, 0.3], [48, -40.5, -0.5], [57, -37, -1.3], [57, -42, -1.3],
  [-48, -32, 1.5], [-57, -38, 1.2], [-45, 6, 6.2], [-46, 16, 7], [-32, 34, 7.9], [-17, 38, 7.8], [34, 17, 5.4], [33, 28, 6.4], [0, -23, 2.2], [-20, -23, 2], [-24, -31, 1.1], [0, -30, 1.4], [-12, -31, 1.1], [-48, -8, 4.2], [16, -45, -0.6], [-15, -48, -1.2], [-40, -44, -0.6], [55, -10, 1.5], [58, 10, 3.5]];
for (let j = 0; j < T.ny; j++) for (let i = 0; i < T.nx; i++) { const x = T.x(i), y = T.y(j); let w = 0, z = 0, d0 = 1e9; for (const [a, b, h] of C) { const d = Math.hypot(a - x, b - y), q = 1 / (d + 0.8) ** 3.2; w += q; z += q * h; d0 = Math.min(d0, d); } const k = Math.min(1, Math.max(0, (d0 - 9) / 22)), s = k * k * (3 - 2 * k), n = j * T.nx + i; T.heights[n] = (z / w) * (1 - s) + (T.heights[n] + 1.5) * s; }
for (let n = 0; n < 3; n++) { const c = T.heights.slice(); for (let j = 1; j < T.ny - 1; j++) for (let i = 1; i < T.nx - 1; i++) { const k = j * T.nx + i; T.heights[k] = c[k] * 0.4 + (c[k - 1] + c[k + 1] + c[k - T.nx] + c[k + T.nx]) * 0.15; } }
const flat = (inside, z, soft, keep = () => false) => { for (let j = 0; j < T.ny; j++) for (let i = 0; i < T.nx; i++) { const x = T.x(i), y = T.y(j), d = inside(x, y); if (d > soft || keep(x, y)) continue; const t = Math.max(0, d / soft), s = t * t * (3 - 2 * t), k = j * T.nx + i; T.heights[k] = z(x, y) * (1 - s) + T.heights[k] * s; } };
const box = (x0, y0, x1, y1) => (x, y) => Math.hypot(Math.max(x0 - x, 0, x - x1), Math.max(y0 - y, 0, y - y1));
flat(box(-14, -7, 15, 17), (x, y) => 4.15 + (y + 7) * 0.012, 3);
const done = []; /** Level across, and an even slope along the street. The ends join the streets that are ready. */
function grade(l, soft) {
  const L = l.line, half = l.width / 2 + (l.side || 0) + 0.7, s = [0]; for (let i = 1; i < L.length; i++) s.push(s[i - 1] + Math.hypot(L[i][0] - L[i - 1][0], L[i][1] - L[i - 1][1]));
  const fixed = L.map((p) => done.some((q) => q(...p) < 0.05)), raw = L.map((p, i) => (fixed[i] ? T.height(...p) : T0.height(...p))), z = raw.slice(), pull = l.type === 'trail' ? 0.02 : 0.0025;
  for (let n = 0; n < 6000; n++) for (let i = 0; i < z.length; i++) if (!fixed[i]) z[i] = ((z[Math.max(0, i - 1)] + z[Math.min(z.length - 1, i + 1)]) / 2) * (1 - pull) + raw[i] * pull;
  const near = (x, y) => { let b = 1e9, n = 0; L.forEach((p, i) => { const d = (p[0] - x) ** 2 + (p[1] - y) ** 2; if (d < b) { b = d; n = i; } }); return [Math.sqrt(b), n]; }, tie = (x, y) => done.reduce((m, q) => Math.min(m, q(x, y)), 9);
  const h = T.heights.slice(); for (let j = 0; j < T.ny; j++) for (let i = 0; i < T.nx; i++) { const x = T.x(i), y = T.y(j), [d, n] = near(x, y); if (d > half + soft) continue; const f = (t) => { t = Math.min(1, Math.max(0, t)); return t * t * (3 - 2 * t); }, k = j * T.nx + i, w = (1 - f((d - half) / soft)) * f(tie(x, y) / 2.5); h[k] = T.heights[k] + (z[n] - T.heights[k]) * w; }
  T.heights.set(h); done.push((x, y) => Math.max(0, near(x, y)[0] - half));
}
const T0 = T.clone(); done.push(box(-13.5, -8, 15, 17)); for (const n of ['high_street', 'low_road', 'hill_lane']) grade(lines.get(n), n === 'hill_lane' ? 2.5 : 4);
flat(box(-20, 24, -14.4, 30.2), () => T.height(-19.4, 28.3), 2); done.push(box(-20, 24, -14.4, 30.2));
{ const ring = (x, y) => Math.max(0, Math.hypot(x - 30, y + 28.6) - 8.2); flat(ring, () => 2.1, 4, (x, y) => done.some((q) => q(x, y) < 0.05)); done.push(ring); }
const spots = [[box(41.6, -25, 52.6, -15), [47, -20]], [box(53, -40.6, 62, -32), [57.2, -38]], [box(-66, -43.5, -51, -33.5), [-58, -38.5]]];
for (const n of ['park_north', 'park_west', 'park_east', 'play_path', 'shelter_trail', 'margins_trail']) grade(lines.get(n), 2);
for (const [f, c] of spots) { const z = T.height(...c); flat(f, () => z, 4, (x, y) => done.slice(0, 3).some((q) => q(x, y) < 0.05)); }
const net0 = makeNetwork({ objects: O }), nearStreet = (x, y) => { for (const [a, b] of [[0, 0], [0.8, 0], [-0.8, 0], [0, 0.8], [0, -0.8]]) if (net0.W.has(x + a, y + b)) return true; return false; };
for (const b of B) { // level ground below each building, at the height of the street in front of it
  const g = inFrame([b.x, b.y], b.a, b.f.F + 0.5, b.f.door[1]), z = ['town_hall', 'coffee', 'store_a', 'store_b'].includes(b.asset) ? T.height(...g) : T.height(...g) + 0.02; b.z = z;
  const rect = (x, y) => { const dx = x - b.x, dy = y - b.y, u = dx * Math.cos(b.a) + dy * Math.sin(b.a), l = -dx * Math.sin(b.a) + dy * Math.cos(b.a); return Math.hypot(Math.max(b.f.B - 0.4 - u, 0, u - b.f.F - 0.3), Math.max(b.f.l0 - 0.3 - l, 0, l - b.f.l1 - 0.3)); }; b.rect = rect; flat(rect, () => z, 3, nearStreet);
}
T.ground.fill(0); for (let j = 0; j < T.ny; j++) for (let i = 0; i < T.nx; i++) { const x = T.x(i), y = T.y(j), k = j * T.nx + i, v = Math.sin(x * 0.13 + 2 * Math.sin(y * 0.07)) * Math.sin(y * 0.11 + 1.7); if (T.slope(i, j) > 1.5) T.ground[k] = groundIndex('earth'); else if (v > 0.62) T.ground[k] = groundIndex('dry_grass'); }
export { O, B, T, F, S, R, r3, rnd, pickOne, add, marker, street, inFrame, lines, id, net0, hall, coffee, lav, storeB, padma, bakery, mayor, contractor, h1, h2, h3, h4, mc, pr, s1, s2 };
