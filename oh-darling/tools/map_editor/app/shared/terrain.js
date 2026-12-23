// Terrain data, random generator and brushes.
// Used by the browser editor and by cli.mjs. No dependencies.
// Coordinates are the same as in Blender: X right, Y forward, Z up, metres. (0,0) is the centre.

export const GROUND = [
  { id: 'grass', label: 'Grass', color: '#7f8f4e' },
  { id: 'dry_grass', label: 'Dry grass', color: '#97924f' },
  { id: 'earth', label: 'Earth', color: '#8a6b4a' },
  { id: 'gravel', label: 'Gravel path', color: '#b9ab91' },
  { id: 'cobble', label: 'Cobblestone', color: '#8b8a88' },
  { id: 'asphalt', label: 'Asphalt', color: '#565b61' },
  { id: 'rock', label: 'Rock', color: '#75726c' },
  { id: 'sand', label: 'Sand', color: '#cdbb8c' },
];
/** Ground index 255: the picture of the original ground (`base`) shows here. */
export const ORIGINAL = 255;
export const groundIndex = (id) => Math.max(0, GROUND.findIndex((g) => g.id === id));

const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const smooth = (t) => { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); };
const lerp = (a, b, t) => a + (b - a) * t;

export class Terrain {
  constructor(width = 120, depth = 120, cell = 1) {
    this.cell = cell;
    this.nx = Math.round(width / cell) + 1;
    this.ny = Math.round(depth / cell) + 1;
    this.heights = new Float32Array(this.nx * this.ny);
    this.ground = new Uint8Array(this.nx * this.ny);
    this.base = null; // optional: { image_base64 (webp or png, north is up), width, depth } in metres
  }
  get width() { return (this.nx - 1) * this.cell; }
  get depth() { return (this.ny - 1) * this.cell; }
  x(i) { return i * this.cell - this.width / 2; }
  y(j) { return j * this.cell - this.depth / 2; }
  inside(x, y) { return Math.abs(x) <= this.width / 2 && Math.abs(y) <= this.depth / 2; }

  /** Height at (x, y). It uses the same triangles as the mesh, so objects touch the surface. */
  height(x, y) {
    const fx = clamp((x + this.width / 2) / this.cell, 0, this.nx - 1.000001);
    const fy = clamp((y + this.depth / 2) / this.cell, 0, this.ny - 1.000001);
    const i = Math.floor(fx), j = Math.floor(fy), u = fx - i, v = fy - j;
    const h = this.heights, n = this.nx, a = j * n + i;
    const h00 = h[a], h10 = h[a + 1], h01 = h[a + n], h11 = h[a + n + 1];
    return u >= v ? h00 + (h10 - h00) * u + (h11 - h10) * v : h00 + (h11 - h01) * u + (h01 - h00) * v;
  }
  slope(i, j) { // rise per metre
    const h = this.heights, n = this.nx;
    const l = h[j * n + Math.max(0, i - 1)], r = h[j * n + Math.min(n - 1, i + 1)];
    const d = h[Math.max(0, j - 1) * n + i], u = h[Math.min(this.ny - 1, j + 1) * n + i];
    return Math.hypot(r - l, u - d) / (2 * this.cell);
  }
  range() {
    let lo = Infinity, hi = -Infinity;
    for (const v of this.heights) { if (v < lo) lo = v; if (v > hi) hi = v; }
    return [lo, hi];
  }
  clone() { const t = new Terrain(this.width, this.depth, this.cell); t.heights.set(this.heights); t.ground.set(this.ground); t.base = this.base; return t; }

  /** New size or resolution. The old ground stays at the centre. */
  resized(width, depth, cell) {
    const t = new Terrain(width, depth, cell); t.base = this.base;
    for (let j = 0; j < t.ny; j++) for (let i = 0; i < t.nx; i++) {
      const x = t.x(i), y = t.y(j), k = j * t.nx + i;
      t.heights[k] = this.height(x, y);
      const oi = clamp(Math.round((x + this.width / 2) / this.cell), 0, this.nx - 1);
      const oj = clamp(Math.round((y + this.depth / 2) / this.cell), 0, this.ny - 1);
      t.ground[k] = this.ground[oj * this.nx + oi];
    }
    return t;
  }

  toJSON() {
    return {
      format: 'oh_darling_terrain', version: 1,
      points: [this.nx, this.ny], cell: this.cell,
      ground_types: GROUND.map(({ id, color }) => ({ id, color })),
      heights_f32_base64: toBase64(new Uint8Array(this.heights.buffer)),
      ground_u8_base64: toBase64(this.ground), ...(this.base ? { base: this.base } : {}),
    };
  }
  static fromJSON(o) {
    const [nx, ny] = o.points;
    const t = new Terrain((nx - 1) * o.cell, (ny - 1) * o.cell, o.cell);
    const bytes = fromBase64(o.heights_f32_base64);
    if (bytes.length !== nx * ny * 4) throw new Error('The terrain file is damaged: the number of heights is wrong.');
    t.heights.set(new Float32Array(bytes.buffer, bytes.byteOffset, nx * ny));
    const g = fromBase64(o.ground_u8_base64);
    const ids = (o.ground_types || GROUND).map((x) => groundIndex(x.id));
    for (let k = 0; k < g.length; k++) t.ground[k] = g[k] === ORIGINAL ? ORIGINAL : ids[g[k]] ?? 0;
    t.base = o.base || null;
    return t;
  }
}

function toBase64(bytes) {
  let s = '';
  for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
  return btoa(s);
}
function fromBase64(text) {
  const s = atob(text), out = new Uint8Array(s.length);
  for (let i = 0; i < s.length; i++) out[i] = s.charCodeAt(i);
  return out;
}

// ---------------------------------------------------------------- noise

function random(seed) {
  let a = (seed * 2654435761) >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function makeNoise(seed) {
  const r = random(seed + 1), p = new Uint8Array(512), gx = new Float32Array(256), gy = new Float32Array(256);
  const q = [...Array(256).keys()];
  for (let i = 255; i > 0; i--) { const j = Math.floor(r() * (i + 1)); [q[i], q[j]] = [q[j], q[i]]; }
  for (let i = 0; i < 512; i++) p[i] = q[i & 255];
  for (let i = 0; i < 256; i++) { const a = r() * Math.PI * 2; gx[i] = Math.cos(a); gy[i] = Math.sin(a); }
  const fade = (t) => t * t * t * (t * (t * 6 - 15) + 10);
  const noise = (x, y) => { // gradient noise, about -1..1
    const xi = Math.floor(x), yi = Math.floor(y), u = x - xi, v = y - yi, X = xi & 255, Y = yi & 255;
    const g = (ix, iy, dx, dy) => { const k = p[p[(X + ix) & 255] + ((Y + iy) & 255)]; return gx[k] * dx + gy[k] * dy; };
    const a = lerp(g(0, 0, u, v), g(1, 0, u - 1, v), fade(u));
    const b = lerp(g(0, 1, u, v - 1), g(1, 1, u - 1, v - 1), fade(u));
    return lerp(a, b, fade(v)) * 1.5;
  };
  const fbm = (x, y, octaves, gain) => {
    let sum = 0, amp = 1, total = 0;
    for (let o = 0; o < octaves; o++) { sum += noise(x + o * 17.3, y - o * 9.7) * amp; total += amp; amp *= gain; x *= 2; y *= 2; }
    return sum / total;
  };
  return { noise, fbm };
}

// ---------------------------------------------------------------- random generator

export const GENERATOR_DEFAULTS = {
  shape: 'hills', seed: 1, height: 8, size: 45, detail: 0.4, curves: 0.4,
  flat_centre: 25, edge: 0, river: 0, terraces: 0, erosion: 0.2, paint: true,
};
export const SHAPES = {
  plain: { label: 'Plain', height: 1.5, size: 60, detail: 0.3, curves: 0.3, flat_centre: 0, edge: 0, river: 0, terraces: 0, erosion: 0 },
  hills: { label: 'Hills', height: 8, size: 45, detail: 0.4, curves: 0.4, flat_centre: 25, edge: 0, river: 0, terraces: 0, erosion: 0.2 },
  basin: { label: 'Basin', height: 4, size: 40, detail: 0.4, curves: 0.4, flat_centre: 30, edge: 14, river: 0, terraces: 0, erosion: 0.2 },
  river: { label: 'River valley', height: 6, size: 45, detail: 0.35, curves: 0.5, flat_centre: 0, edge: 4, river: 10, terraces: 0, erosion: 0.2 },
  island: { label: 'Island', height: 6, size: 40, detail: 0.45, curves: 0.5, flat_centre: 20, edge: -10, river: 0, terraces: 0, erosion: 0.2 },
  terraces: { label: 'Terraces', height: 10, size: 55, detail: 0.2, curves: 0.7, flat_centre: 15, edge: 6, river: 0, terraces: 2.5, erosion: 0 },
  mountains: { label: 'Mountains', height: 26, size: 60, detail: 0.6, curves: 0.5, flat_centre: 20, edge: 6, river: 0, terraces: 0, erosion: 0.6 },
};

/** Writes a new random ground into `t`. The same options always give the same ground. */
export function generate(t, options = {}, waterLevel = null) {
  const o = { ...GENERATOR_DEFAULTS, ...options };
  const { noise, fbm } = makeNoise(o.seed | 0);
  const octaves = 1 + Math.round(o.detail * 5), gain = 0.3 + o.detail * 0.25;
  const size = Math.max(5, o.size), half = Math.min(t.width, t.depth) / 2;
  const riverAt = (x, y) => { // distance to a winding line that crosses the map along X
    const mid = noise(x / (size * 1.4), 7.7) * size * 0.8 * (0.3 + o.curves) + noise(x / (size * 0.5), 3.1) * size * 0.2 * o.curves;
    return Math.abs(y - mid);
  };
  const field = new Float32Array(t.nx * t.ny); let low = Infinity, high = -Infinity;
  for (let j = 0; j < t.ny; j++) for (let i = 0; i < t.nx; i++) {
    const x = t.x(i), y = t.y(j), w = o.curves * size * 0.6;
    const wx = x + noise(x / size + 5.2, y / size + 1.3) * w, wy = y + noise(x / size - 8.1, y / size + 4.4) * w;
    let h = (fbm(wx / size, wy / size, octaves, gain) * 0.5 + 0.5);
    if (o.shape === 'mountains') { const ridge = 1 - Math.abs(fbm(wx / size + 40, wy / size, octaves, gain)) * 2; h = lerp(h, ridge * ridge, 0.6); }
    field[j * t.nx + i] = h; if (h < low) low = h; if (h > high) high = h;
  }
  for (let j = 0; j < t.ny; j++) for (let i = 0; i < t.nx; i++) { // `height` is the true difference between low and high
    const x = t.x(i), y = t.y(j); let h = ((field[j * t.nx + i] - low) / (high - low || 1)) * o.height;
    const d = Math.max(Math.abs(x) / (t.width / 2), Math.abs(y) / (t.depth / 2)) * half * 0.5 + Math.hypot(x, y) * 0.5;
    if (o.edge) h += o.edge * smooth((d + noise(x / size, y / size + 20) * half * 0.15 - half * 0.45) / (half * 0.55)) * (o.edge > 0 ? 1 : 1.2);
    if (o.flat_centre > 0) {
      const f = smooth((Math.hypot(x, y) + noise(x / 30, y / 30) * o.flat_centre * 0.25 - o.flat_centre) / (o.flat_centre * 0.8 + 6));
      h = lerp(o.height * 0.35, h, f);
    }
    if (o.terraces > 0) { const s = h / o.terraces, b = Math.floor(s); h = (b + smooth((s - b - 0.55) / 0.45)) * o.terraces; }
    if (o.river > 0) { const r = riverAt(x, y); h = lerp(-2.5, h, smooth((r - o.river * 0.35) / (o.river * 0.9 + size * 0.25))); }
    t.heights[j * t.nx + i] = h;
  }
  if (o.erosion > 0) erode(t, Math.round(o.erosion * t.nx * t.ny * 0.6), o.seed | 0);
  if (o.paint) autoPaint(t, waterLevel, o.seed | 0);
  return t;
}

function erode(t, drops, seed) { // rain drops take ground from slopes and leave it in low places
  const r = random(seed + 99), n = t.nx, m = t.ny, h = t.heights;
  for (let d = 0; d < drops; d++) {
    let x = r() * (n - 2), y = r() * (m - 2), dx = 0, dy = 0, sediment = 0, speed = 1, water = 1;
    for (let s = 0; s < 28; s++) {
      const i = Math.floor(x), j = Math.floor(y), u = x - i, v = y - j, k = j * n + i;
      const a = h[k], b = h[k + 1], c = h[k + n], e = h[k + n + 1];
      const gx = (b - a) * (1 - v) + (e - c) * v, gy = (c - a) * (1 - u) + (e - b) * u;
      dx = dx * 0.3 - gx * 0.7; dy = dy * 0.3 - gy * 0.7;
      const l = Math.hypot(dx, dy); if (l < 1e-6) break;
      dx /= l; dy /= l;
      const old = a * (1 - u) * (1 - v) + b * u * (1 - v) + c * (1 - u) * v + e * u * v;
      const X = x + dx, Y = y + dy; if (X < 0 || Y < 0 || X >= n - 1.01 || Y >= m - 1.01) break;
      const I = Math.floor(X), J = Math.floor(Y), U = X - I, V = Y - J, K = J * n + I;
      const now = h[K] * (1 - U) * (1 - V) + h[K + 1] * U * (1 - V) + h[K + n] * (1 - U) * V + h[K + n + 1] * U * V;
      const drop = now - old, capacity = Math.max(-drop, 0.01) * speed * water * 3;
      const put = (amount) => { h[k] += amount * (1 - u) * (1 - v); h[k + 1] += amount * u * (1 - v); h[k + n] += amount * (1 - u) * v; h[k + n + 1] += amount * u * v; };
      if (drop > 0 || sediment > capacity) { const q = drop > 0 ? Math.min(drop, sediment) : (sediment - capacity) * 0.3; sediment -= q; put(q); }
      else { const q = Math.min((capacity - sediment) * 0.25, -drop) * 0.6; sediment += q; put(-q); }
      speed = Math.sqrt(Math.max(0.01, speed * speed - drop)); water *= 0.97; x = X; y = Y;
    }
  }
  const copy = h.slice(); // a light smooth removes single-point holes
  for (let j = 1; j < m - 1; j++) for (let i = 1; i < n - 1; i++) { const k = j * n + i; h[k] = copy[k] * 0.5 + (copy[k - 1] + copy[k + 1] + copy[k - n] + copy[k + n]) * 0.125; }
}

/** Grass on flat ground, rock on steep ground, sand near the water. */
export function autoPaint(t, waterLevel = null, seed = 0) {
  const { fbm } = makeNoise(seed + 7), G = groundIndex;
  for (let j = 0; j < t.ny; j++) for (let i = 0; i < t.nx; i++) {
    const k = j * t.nx + i, s = t.slope(i, j), v = fbm(t.x(i) / 14, t.y(j) / 14, 3, 0.5);
    let g = v > 0.3 ? G('dry_grass') : G('grass');
    if (s > 0.62 + v * 0.2) g = G('earth');
    if (s > 0.9 + v * 0.2) g = G('rock');
    if (waterLevel !== null && t.heights[k] < waterLevel + 0.45 + v * 0.3) g = G('sand');
    t.ground[k] = g;
  }
}

// ---------------------------------------------------------------- brushes

/**
 * One brush step. Returns the changed index box [i0, j0, i1, j1], or null.
 * kind: draw | smooth | flatten | noise | paint | grab
 */
export function brush(t, kind, x, y, radius, amount, o = {}) {
  const c = t.cell, n = t.nx, h = t.heights;
  const i0 = Math.max(0, Math.ceil((x - radius + t.width / 2) / c)), i1 = Math.min(n - 1, Math.floor((x + radius + t.width / 2) / c));
  const j0 = Math.max(0, Math.ceil((y - radius + t.depth / 2) / c)), j1 = Math.min(t.ny - 1, Math.floor((y + radius + t.depth / 2) / c));
  if (i1 < i0 || j1 < j0) return null;
  const src = kind === 'smooth' ? h.slice() : h;
  const nz = kind === 'noise' ? (o.noise ||= makeNoise(o.seed || 3)) : null;
  for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
    const px = t.x(i), py = t.y(j), d = Math.hypot(px - x, py - y) / radius;
    if (d > 1) continue;
    const k = j * n + i, f = smooth(1 - d);
    if (kind === 'draw') h[k] += amount * f;
    else if (kind === 'noise') h[k] += amount * f * nz.fbm(px / 5, py / 5, 3, 0.5) * 2;
    else if (kind === 'flatten') h[k] += (o.level - h[k]) * clamp(Math.abs(amount) * smooth((1 - d) * 2.5), 0, 1);
    else if (kind === 'grab') h[k] = o.start[k] + amount * f;
    else if (kind === 'paint') { if (d < 0.92) t.ground[k] = o.ground; }
    else if (kind === 'smooth') {
      let s = 0, w = 0;
      for (let b = -1; b <= 1; b++) for (let a = -1; a <= 1; a++) { const ii = i + a, jj = j + b; if (ii < 0 || jj < 0 || ii >= n || jj >= t.ny) continue; s += src[jj * n + ii]; w++; }
      h[k] += (s / w - h[k]) * clamp(Math.abs(amount) * f * 1.5, 0, 1);
    }
  }
  return [i0, j0, i1, j1];
}

/** A smooth curve through the points. Each point is [x, y]. Returns points at `step` metres. */
export function curvePoints(points, step = 0.5) {
  if (points.length < 2) return points.slice();
  const out = [], P = (i) => points[clamp(i, 0, points.length - 1)];
  for (let s = 0; s < points.length - 1; s++) {
    const [a, b, c, d] = [P(s - 1), P(s), P(s + 1), P(s + 2)];
    const count = Math.max(2, Math.ceil(Math.hypot(c[0] - b[0], c[1] - b[1]) / step));
    for (let k = 0; k < count; k++) {
      const u = k / count, q = (m) => 0.5 * (2 * b[m] + (c[m] - a[m]) * u + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * u * u + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * u * u * u);
      out.push([q(0), q(1)]);
    }
  }
  out.push(points[points.length - 1].slice());
  return out;
}

/** Makes a path along a curve: the ground becomes level across the path and gets a ground type. */
export function carvePath(t, points, { width = 4, soft = 3, ground = null, level = true } = {}) {
  const line = curvePoints(points, t.cell * 0.5);
  if (line.length < 2) return;
  const raw = line.map(([x, y]) => t.height(x, y)), window = Math.max(2, Math.round((width * 1.5) / (t.cell * 0.5)));
  const z = raw.map((_, i) => { let s = 0, w = 0; for (let k = -window; k <= window; k++) { const v = raw[clamp(i + k, 0, raw.length - 1)], q = window + 1 - Math.abs(k); s += v * q; w += q; } return s / w; });
  const reach = width / 2 + soft, best = new Float32Array(t.nx * t.ny).fill(Infinity), target = new Float32Array(t.nx * t.ny);
  line.forEach(([x, y], q) => {
    const i0 = Math.max(0, Math.ceil((x - reach + t.width / 2) / t.cell)), i1 = Math.min(t.nx - 1, Math.floor((x + reach + t.width / 2) / t.cell));
    const j0 = Math.max(0, Math.ceil((y - reach + t.depth / 2) / t.cell)), j1 = Math.min(t.ny - 1, Math.floor((y + reach + t.depth / 2) / t.cell));
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
      const d = Math.hypot(t.x(i) - x, t.y(j) - y), k = j * t.nx + i;
      if (d < best[k]) { best[k] = d; target[k] = z[q]; }
    }
  });
  for (let k = 0; k < best.length; k++) {
    if (best[k] > reach) continue;
    if (level) t.heights[k] = lerp(target[k], t.heights[k], smooth((best[k] - width / 2) / Math.max(0.01, soft)));
    if (ground !== null && best[k] <= width / 2 + t.cell * 0.25) t.ground[k] = ground;
  }
}
