// Reads and writes the JSON part of a .glb file. Used by the browser and by cli.mjs.

export function readGlb(buffer) {
  const view = new DataView(buffer);
  if (buffer.byteLength < 20 || view.getUint32(0, true) !== 0x46546c67) throw new Error('This is not a .glb file.');
  let at = 12, json = null, bin = null;
  while (at + 8 <= view.getUint32(8, true)) {
    const length = view.getUint32(at, true), type = view.getUint32(at + 4, true), data = new Uint8Array(buffer, at + 8, length);
    if (type === 0x4e4f534a) json = JSON.parse(new TextDecoder().decode(data));
    else if (type === 0x004e4942) bin = data.slice();
    at += 8 + length;
  }
  if (!json) throw new Error('The .glb file has no JSON part.');
  return { json, bin };
}

export function writeGlb({ json, bin }) {
  let text = new TextEncoder().encode(JSON.stringify(json));
  const jl = Math.ceil(text.length / 4) * 4, bl = bin ? Math.ceil(bin.length / 4) * 4 : 0;
  const total = 12 + 8 + jl + (bin ? 8 + bl : 0), out = new Uint8Array(total), v = new DataView(out.buffer);
  v.setUint32(0, 0x46546c67, true); v.setUint32(4, 2, true); v.setUint32(8, total, true);
  v.setUint32(12, jl, true); v.setUint32(16, 0x4e4f534a, true); out.fill(0x20, 20, 20 + jl); out.set(text, 20);
  if (bin) { v.setUint32(20 + jl, bl, true); v.setUint32(24 + jl, 0x004e4942, true); out.set(bin, 28 + jl); }
  return out.buffer;
}

export const isCollision = (name = '') => /-(colonly|convcolonly|navmesh|noimp)/i.test(name);

/** Removes nodes that no scene uses, and gives new numbers to the others. */
export function removeUnusedNodes(json) {
  const keep = new Set(), visit = (i) => { if (keep.has(i)) return; keep.add(i); (json.nodes[i].children || []).forEach(visit); };
  json.scenes.forEach((s) => (s.nodes || []).forEach(visit));
  (json.skins || []).forEach((s) => s.joints.forEach(visit));
  const map = new Map([...keep].sort((a, b) => a - b).map((old, i) => [old, i]));
  json.nodes = json.nodes.filter((_, i) => keep.has(i));
  json.nodes.forEach((n) => { if (n.children) { n.children = n.children.map((c) => map.get(c)); if (!n.children.length) delete n.children; } });
  json.scenes.forEach((s) => { s.nodes = (s.nodes || []).map((c) => map.get(c)); });
  (json.skins || []).forEach((s) => { s.joints = s.joints.map((c) => map.get(c)); if (s.skeleton !== undefined) { if (map.has(s.skeleton)) s.skeleton = map.get(s.skeleton); else delete s.skeleton; } });
  (json.animations || []).forEach((a) => { a.channels = a.channels.filter((c) => map.has(c.target.node)); a.channels.forEach((c) => { c.target.node = map.get(c.target.node); }); });
  if (json.animations) json.animations = json.animations.filter((a) => a.channels.length);
  if (json.animations && !json.animations.length) delete json.animations;
  return json;
}

/** Triangles, size, materials and collision of a model. The size is in Blender axes (Z up). */
export function describeGlb({ json }) {
  const mul = (a, b) => { const o = new Array(16).fill(0); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };
  const local = (n) => {
    if (n.matrix) return n.matrix;
    const [x, y, z, w] = n.rotation || [0, 0, 0, 1], [sx, sy, sz] = n.scale || [1, 1, 1], [tx, ty, tz] = n.translation || [0, 0, 0];
    return [(1 - 2 * (y * y + z * z)) * sx, 2 * (x * y + z * w) * sx, 2 * (x * z - y * w) * sx, 0, 2 * (x * y - z * w) * sy, (1 - 2 * (x * x + z * z)) * sy, 2 * (y * z + x * w) * sy, 0, 2 * (x * z + y * w) * sz, 2 * (y * z - x * w) * sz, (1 - 2 * (x * x + y * y)) * sz, 0, tx, ty, tz, 1];
  };
  const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity], parts = [], collisions = [];
  let triangles = 0;
  const visit = (i, parent) => {
    const n = json.nodes[i], m = mul(parent, local(n));
    if (n.mesh !== undefined && n.name !== SPARE) {
      if (isCollision(n.name)) collisions.push(n.name);
      else {
        let count = 0;
        for (const p of json.meshes[n.mesh].primitives) {
          const pos = json.accessors[p.attributes.POSITION];
          count += (p.indices !== undefined ? json.accessors[p.indices].count : pos.count) / 3;
          for (let c = 0; c < 8; c++) {
            const q = [c & 1 ? pos.max[0] : pos.min[0], c & 2 ? pos.max[1] : pos.min[1], c & 4 ? pos.max[2] : pos.min[2]];
            const w = [0, 1, 2].map((r) => m[r] * q[0] + m[4 + r] * q[1] + m[8 + r] * q[2] + m[12 + r]), b = [w[0], -w[2], w[1]];
            for (let a = 0; a < 3; a++) { lo[a] = Math.min(lo[a], b[a]); hi[a] = Math.max(hi[a], b[a]); }
          }
        }
        triangles += count; parts.push({ name: n.name || `part_${i}`, triangles: Math.round(count) });
      }
    }
    (n.children || []).forEach((c) => visit(c, m));
  };
  const I = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
  (json.scenes?.[json.scene || 0]?.nodes || []).forEach((i) => visit(i, I));
  const round = (v) => v.map((q) => (Number.isFinite(q) ? Math.round(q * 1000) / 1000 : 0));
  return { triangles: Math.round(triangles), min: round(lo), max: round(hi), size: round(hi.map((v, a) => v - lo[a])), parts, collisions, materials: (json.materials || []).map((m, i) => m.name || `material_${i}`) };
}

/**
 * Godot 4.7 can lose the vertex colours of a model: a material that is only on the first surface of a mesh becomes white.
 * This adds one invisible helper mesh that uses each such material on a later surface. The suffix "-noimp" tells Godot
 * to remove the helper from the scene. Returns true if the file changed.
 */
export const SPARE = '_unused-noimp';
export function fixForGodot(glb) {
  const { json } = glb; if (!json.nodes || json.nodes.some((n) => n.name === SPARE)) return false;
  const first = new Map(), later = new Set();
  for (const m of json.meshes || []) m.primitives.forEach((p, i) => { if (p.material === undefined || p.attributes.COLOR_0 === undefined) return; if (i) later.add(p.material); else if (!first.has(p.material)) first.set(p.material, p); });
  const need = [...first].filter(([m]) => !later.has(m)); if (!need.length) return false;
  const old = glb.bin, at = Math.ceil(old.length / 4) * 4; glb.bin = new Uint8Array(at + 12); glb.bin.set(old); // three times index 0: a triangle with no area
  json.buffers[0].byteLength = glb.bin.length; json.bufferViews.push({ buffer: 0, byteOffset: at, byteLength: 12, target: 34963 }); json.accessors.push({ bufferView: json.bufferViews.length - 1, componentType: 5125, count: 3, type: 'SCALAR' });
  const indices = json.accessors.length - 1, prim = ([material, p]) => ({ attributes: { POSITION: p.attributes.POSITION, NORMAL: p.attributes.NORMAL, COLOR_0: p.attributes.COLOR_0 }, indices, material });
  json.meshes.push({ name: SPARE, primitives: [prim(need[0]), ...need.map(prim)] }); json.nodes.push({ name: SPARE, mesh: json.meshes.length - 1 }); json.scenes[json.scene || 0].nodes.push(json.nodes.length - 1); return true;
}
