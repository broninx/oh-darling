// Makes one model of the full town (streets, ground, buildings) for the model review page, with the street code of the map editor.
// Axes and zero point are the same as in the map, so the position of a mark is a map position.
// Run: node town.mjs MAP_EDITOR_PROJECT_FOLDER BUILDINGS_GLB_FOLDER OUT_FILE
import fs from 'fs'; import path from 'path'; import os from 'os'; import { pathToFileURL } from 'url';
const [proj, houses, out] = process.argv.slice(2), tool = path.join(proj, 'tools/map_editor'), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'streets-')); fs.mkdirSync(path.join(tmp, 'app'));
for (const d of ['shared', 'vendor']) fs.cpSync(path.join(tool, 'app', d), path.join(tmp, 'app', d), { recursive: true });
fs.writeFileSync(path.join(tmp, 'package.json'), '{"type":"module"}');
// The copy also keeps the name of the surface of each triangle, so that each surface is one material on the page.
const f = path.join(tmp, 'app/shared/streets.js'); let s = fs.readFileSync(f, 'utf8'); const rep = (a, b) => { if (!s.includes(a)) throw new Error('The street code changed, not found: ' + a); s = s.replace(a, b); };
rep('class Mesh {', 'for (const k in COLOR) COLOR[k].mat = k; export { COLOR };\nclass Mesh { mats = [];'); rep('tri(a, b, c, color, normal) {', 'tri(a, b, c, color, normal) { this.mats.push(color.mat);'); rep('shade = (c, v) => c.map((q) => q * v)', 'shade = (c, v) => Object.assign(c.map((q) => q * v), { mat: c.mat })');
fs.writeFileSync(f, s); const { buildStreets, COLOR } = await import(pathToFileURL(f));
const T = await import(pathToFileURL(path.join(tmp, 'app/vendor/three.module.js'))), { Terrain, GROUND } = await import(pathToFileURL(path.join(tmp, 'app/shared/terrain.js')));
const json = (f) => JSON.parse(fs.readFileSync(path.join(proj, 'data/maps', f), 'utf8')), map = json('town_map.json'), ter = Terrain.fromJSON(json('town_terrain.json'));
const NAME = { road: 'Tarmac', lane: 'Lane setts', pavement: 'Pavement', square: 'Square stone', band: 'Square bands', path: 'Gravel', walk: 'Flagstone', trail: 'Earth', kerb: 'Kerb', edging: 'Edging', paint: 'Road lines', skirt: 'Side' };
const parts = new Map(), tri = (part, color, P, N, C) => { if (!parts.has(part)) parts.set(part, { color, p: [], n: [], c: [], seen: new Map(), index: [] }); const m = parts.get(part); for (let v = 0; v < 3; v++) { const a = [...P[v]].map((x) => Math.round(x * 2000) / 2000), n = [...N[v]].map((x) => Math.round(x * 50) / 50), c = [...C[v]].map((x) => Math.round(x * 50) / 50), k = `${a}|${n}|${c}`; let i = m.seen.get(k); if (i === undefined) { i = m.seen.size; m.seen.set(k, i); m.p.push(a[0], a[2], -a[1]); m.n.push(n[0], n[2], -n[1]); m.c.push(...c); } m.index.push(i); } };
// Streets
const s0 = buildStreets(map, ter).surface; let lo = [1e9, 1e9], hi = [-1e9, -1e9];
s0.mats.forEach((k, i) => { const g = (a, d) => [0, 1, 2].map((v) => [0, 1, 2].map((q) => a[i * 9 + v * 3 + q] / (d ? d[q] : 1))), P = g(s0.p); for (const p of P) for (const q of [0, 1]) { lo[q] = Math.min(lo[q], p[q]); hi[q] = Math.max(hi[q], p[q]); } tri(NAME[k] || k, COLOR[k], P, g(s0.n), g(s0.c, COLOR[k])); });
// Ground, only near the streets
const hex = (h) => new T.Color(h).toArray(), W = [1, 1, 1], X = (i) => ter.x(i), Y = (j) => ter.y(j), H = (i, j) => ter.heights[j * ter.nx + i], nor = (i, j) => { const h = (a, b) => H(Math.max(0, Math.min(ter.nx - 1, a)), Math.max(0, Math.min(ter.ny - 1, b))), v = [(h(i - 1, j) - h(i + 1, j)) / 2, (h(i, j - 1) - h(i, j + 1)) / 2, 1], l = Math.hypot(...v); return v.map((q) => q / l); };
for (let j = 0; j < ter.ny - 1; j++) for (let i = 0; i < ter.nx - 1; i++) { if (X(i) < lo[0] - 10 || X(i) > hi[0] + 10 || Y(j) < lo[1] - 10 || Y(j) > hi[1] + 10) continue; const g = GROUND[ter.ground[j * ter.nx + i]] || GROUND[0]; for (const t of [[[i, j], [i + 1, j], [i + 1, j + 1]], [[i, j], [i + 1, j + 1], [i, j + 1]]]) tri('Ground ' + g.label.toLowerCase(), hex(g.color), t.map(([a, b]) => [X(a), Y(b), H(a, b)]), t.map((q) => nor(...q)), [W, W, W]); }
// Buildings: their own colours, one part
let n = 0; for (const o of map.objects) {
  const f = path.join(houses, `${o.asset}.glb`); if (o.kind !== 'asset' || !fs.existsSync(f)) continue; n++;
  const b = fs.readFileSync(f), l = b.readUInt32LE(12), g = JSON.parse(b.subarray(20, 20 + l)), bin = b.subarray(28 + l), read = (i) => { const a = g.accessors[i], v = g.bufferViews[a.bufferView], K = { 5126: [4, 'readFloatLE'], 5123: [2, 'readUInt16LE'], 5125: [4, 'readUInt32LE'], 5121: [1, 'readUInt8'] }[a.componentType], c = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4 }[a.type], st = v.byteStride || K[0] * c, at = (v.byteOffset || 0) + (a.byteOffset || 0); return Array.from({ length: a.count }, (_, q) => Array.from({ length: c }, (_, w) => bin[K[1]](at + q * st + w * K[0]))); };
  const r = (o.rotation || [0, 0, 0]).map((d) => d * Math.PI / 180), base = new T.Matrix4().compose(new T.Vector3(...o.position), new T.Quaternion().setFromEuler(new T.Euler(...r, 'ZYX')), new T.Vector3(...(o.scale || W))).multiply(new T.Matrix4().makeRotationX(Math.PI / 2));
  const walk = (i, up) => { const q = g.nodes[i], m = up.clone().multiply(q.matrix ? new T.Matrix4().fromArray(q.matrix) : new T.Matrix4().compose(new T.Vector3(...(q.translation || [0, 0, 0])), new T.Quaternion(...(q.rotation || [0, 0, 0, 1])), new T.Vector3(...(q.scale || W)))); if (/-(colonly|convcolonly|navmesh|noimp)/i.test(q.name)) return;
    if (q.mesh !== undefined) for (const p of g.meshes[q.mesh].primitives) { const P = read(p.attributes.POSITION).map((v) => new T.Vector3(...v).applyMatrix4(m).toArray()), nm = new T.Matrix3().getNormalMatrix(m), N = read(p.attributes.NORMAL).map((v) => new T.Vector3(...v).applyMatrix3(nm).normalize().toArray()), I = p.indices === undefined ? P.map((_, k) => k) : read(p.indices).map((v) => v[0]), c = g.materials?.[p.material]?.pbrMetallicRoughness?.baseColorFactor?.slice(0, 3) || W; for (let t = 0; t < I.length; t += 3) { const k = [I[t], I[t + 1], I[t + 2]]; tri('Buildings_exterior', W, k.map((v) => P[v]), k.map((v) => N[v]), [c, c, c]); } }
    for (const c of q.children || []) walk(c, m); };
  for (const i of g.scenes[g.scene || 0].nodes) walk(i, base);
}
const bufs = [], bufferViews = [], accessors = [], materials = [], nodes = [], meshes = []; let size = 0;
const add = (d, type, ct, extra = {}) => { const b = Buffer.from(d.buffer); bufferViews.push({ buffer: 0, byteOffset: size, byteLength: b.length }); bufs.push(b); size += b.length; accessors.push({ bufferView: bufferViews.length - 1, componentType: ct, count: type === 'VEC3' ? d.length / 3 : d.length, type, ...extra }); return accessors.length - 1; };
for (const [name, m] of parts) {
  const P = new Float32Array(m.p), a = [Infinity, Infinity, Infinity], z = a.map((v) => -v); P.forEach((v, i) => { a[i % 3] = Math.min(a[i % 3], v); z[i % 3] = Math.max(z[i % 3], v); });
  materials.push({ name, pbrMetallicRoughness: { baseColorFactor: [...m.color, 1], metallicFactor: 0, roughnessFactor: 1 } }); meshes.push({ primitives: [{ attributes: { POSITION: add(P, 'VEC3', 5126, { min: a, max: z }), NORMAL: add(new Float32Array(m.n), 'VEC3', 5126), COLOR_0: add(new Float32Array(m.c), 'VEC3', 5126) }, indices: add(new Uint32Array(m.index), 'SCALAR', 5125), material: materials.length - 1 }] }); nodes.push({ name, mesh: meshes.length - 1 });
}
let j = Buffer.from(JSON.stringify({ asset: { version: '2.0', generator: 'town for review' }, scene: 0, scenes: [{ nodes: nodes.map((_, i) => i) }], nodes, meshes, materials, accessors, bufferViews, buffers: [{ byteLength: size }] })); j = Buffer.concat([j, Buffer.alloc((4 - j.length % 4) % 4, 32)]);
const u = (...v) => { const b = Buffer.alloc(v.length * 4); v.forEach((x, i) => b.writeUInt32LE(x, i * 4)); return b; };
fs.writeFileSync(out, Buffer.concat([u(0x46546c67, 2, 28 + j.length + size, j.length, 0x4e4f534a), j, u(size, 0x4e4942), ...bufs])); console.log(n, 'buildings', [...parts].map(([k, m]) => `${k} ${m.index.length / 3}`).join(', '), (size / 1e6).toFixed(1), 'MB', lo, hi, 'ground', ter.range());
fs.rmSync(tmp, { recursive: true });
