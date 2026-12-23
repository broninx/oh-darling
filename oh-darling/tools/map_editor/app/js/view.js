// The 3D view: camera, light, ground mesh, selection outline, pictures of assets.
// The world uses Blender axes: X right, Y forward, Z up.
import * as THREE from 'three';
import { GROUND, ORIGINAL } from '../shared/terrain.js';

const DEG = Math.PI / 180;
export const canvas = document.getElementById('canvas');
export const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap; renderer.shadowMap.autoUpdate = false;
export const scene = new THREE.Scene(); scene.background = new THREE.Color('#3b3b3b');
export const mapRoot = new THREE.Group(), assetRoot = new THREE.Group(), overlay = new THREE.Group();
assetRoot.visible = false; scene.add(mapRoot, assetRoot, overlay);

scene.add(new THREE.HemisphereLight('#dfe9f2', '#8b8268', 1.7));
const sun = new THREE.DirectionalLight('#fff1d8', 2.4); sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.05;
scene.add(sun, sun.target);
export function fitSun(size) { size = Math.max(size, 16); const s = size * 0.75; sun.position.set(-size * 0.5, -size * 0.62, size * 0.9); Object.assign(sun.shadow.camera, { left: -s, right: s, top: s, bottom: -s, near: 1, far: size * 3 }); sun.shadow.camera.updateProjectionMatrix(); shadows(); }
export function shadows() { renderer.shadowMap.needsUpdate = true; invalidate(); }

// ---------------------------------------------------------------- camera (the same model as Blender)

export const nav = { target: new THREE.Vector3(), yaw: 45, tilt: 55, dist: 60, fov: 39.6, ortho: false, auto: false, game: null };
const persp = new THREE.PerspectiveCamera(39.6, 1, 0.1, 4000), flat = new THREE.OrthographicCamera(-1, 1, 1, -1, -4000, 4000);
export const camera = () => (nav.ortho ? flat : persp);
const Zq = new THREE.Quaternion(), Xq = new THREE.Quaternion(), ZA = new THREE.Vector3(0, 0, 1), XA = new THREE.Vector3(1, 0, 0);
export const size = { w: 1, h: 1 };
export function updateCamera() {
  const c = camera(), q = Zq.setFromAxisAngle(ZA, nav.yaw * DEG).multiply(Xq.setFromAxisAngle(XA, nav.tilt * DEG));
  c.quaternion.copy(q); c.position.set(0, 0, nav.dist).applyQuaternion(q).add(nav.target);
  if (nav.ortho) { const h = nav.dist * Math.tan((nav.fov * DEG) / 2), a = size.w / size.h; Object.assign(flat, { left: -h * a, right: h * a, top: h, bottom: -h }); }
  else { persp.fov = nav.fov; persp.aspect = size.w / size.h; persp.near = Math.max(0.05, nav.dist * 0.01); persp.far = nav.dist + 3000; }
  c.updateProjectionMatrix(); c.updateMatrixWorld(); invalidate();
}
const leaveGame = () => { if (nav.game) { nav.fov = 39.6; nav.game = null; } };
export function orbit(dx, dy) { if (nav.auto) { nav.ortho = false; nav.auto = false; } leaveGame(); nav.yaw -= dx * 0.4; nav.tilt -= dy * 0.4; updateCamera(); }
export function pan(dx, dy) { const s = (2 * nav.dist * Math.tan((nav.fov * DEG) / 2)) / size.h; nav.target.add(new THREE.Vector3(-dx * s, dy * s, 0).applyQuaternion(camera().quaternion)); updateCamera(); }
export function zoom(f) { nav.dist = Math.min(1500, Math.max(0.2, nav.dist * f)); updateCamera(); }
const AXIS = { front: [0, 90], back: [180, 90], right: [90, 90], left: [-90, 90], top: [0, 0], bottom: [0, 180] };
export function viewAxis(name) { leaveGame(); [nav.yaw, nav.tilt] = AXIS[name]; if (!nav.ortho) { nav.ortho = true; nav.auto = true; } updateCamera(); }
export function toggleOrtho() { leaveGame(); nav.ortho = !nav.ortho; nav.auto = false; updateCamera(); }
/** The camera of the Godot player: FOV 20.9, 40 degrees down, 45 degrees around. */
export function gameView() {
  if (nav.game) { Object.assign(nav, nav.game, { game: null }); return updateCamera(); }
  const { yaw, tilt, dist, fov, ortho } = nav; Object.assign(nav, { game: { yaw, tilt, dist, fov, ortho }, yaw: 45, tilt: 50, dist: 36.9, fov: 20.9, ortho: true, auto: false }); updateCamera();
}
export function frame(box) { if (box.isEmpty()) return; const s = box.getBoundingSphere(new THREE.Sphere()); nav.target.copy(s.center); nav.dist = Math.max(1, (s.radius * 1.12) / Math.sin((nav.fov * DEG) / 2)); updateCamera(); }
export function viewName() {
  if (nav.game) return 'Game camera';
  const hit = Object.entries(AXIS).find(([, [y, t]]) => Math.abs((((nav.yaw - y) % 360) + 540) % 360 - 180) < 0.01 && Math.abs(nav.tilt - t) < 0.01);
  return `${hit ? hit[0][0].toUpperCase() + hit[0].slice(1) : 'User'} ${nav.ortho ? 'orthographic' : 'perspective'}`;
}

const caster = new THREE.Raycaster(), ndc = new THREE.Vector2();
export function rayAt(x, y) { ndc.set((x / size.w) * 2 - 1, 1 - (y / size.h) * 2); caster.setFromCamera(ndc, camera()); return caster.ray; }
const solid = (h) => h.object.isMesh && h.object.visible && !h.object.userData.noPick;
export function pick(x, y, roots, accept = () => true) { rayAt(x, y); caster.far = Infinity; return caster.intersectObjects(roots, true).find((h) => solid(h) && accept(h.object)) || null; }
/** All objects under the mouse, the nearest first. */
export function pickAll(x, y, roots, accept) { rayAt(x, y); caster.far = Infinity; return caster.intersectObjects(roots, true).filter((h) => solid(h) && accept(h.object)); }
const normalOf = (h) => { const n = h.face.normal.clone().transformDirection(h.object.matrixWorld); return n.dot(caster.ray.direction) > 0 ? n.negate() : n; };
/** The surface under the mouse: { point, normal }, or null. */
export function surfaceAt(x, y, roots, accept) { const h = pick(x, y, roots, accept); return h && { point: h.point.clone(), normal: normalOf(h) }; }
/** Height of the first level surface below a point, or null. */
export function supportAt(p, roots, accept) { caster.camera = camera(); caster.far = Infinity; caster.set(p, new THREE.Vector3(0, 0, -1)); const h = caster.intersectObjects(roots, true).find((q) => solid(q) && accept(q.object) && normalOf(q).z > 0.6); return h ? h.point.z : null; }
/** An interior has a dark work plate in place of the ground. It is a little lower, so that the floor of the room shows. */
export function plate(on) { groundUniforms.uPlate.value = on ? 1 : 0; ground.position.z = on ? -0.02 : 0; ground.castShadow = !on; invalidate(); }
export function toScreen(v) { const p = v.clone().project(camera()); return { x: ((p.x + 1) / 2) * size.w, y: ((1 - p.y) / 2) * size.h, front: p.z < 1 && p.z > -1 }; }

// ---------------------------------------------------------------- ground

export const groundUniforms = { uBrush: { value: new THREE.Vector4(0, 0, 0, 0) }, uGrid: { value: 0 }, uPlate: { value: 0 }, uLines: { value: 0 }, uPaint: { value: 0 }, uBase: { value: new THREE.Texture() }, uBaseSize: { value: new THREE.Vector2(1, 1) } };
const groundMaterial = new THREE.MeshLambertMaterial({ vertexColors: true });
groundMaterial.onBeforeCompile = (s) => {
  Object.assign(s.uniforms, groundUniforms);
  s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vW; attribute float aBase; varying float vBase;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvW = position; vBase = aBase;');
  s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
    varying vec3 vW; varying float vBase; uniform sampler2D uBase; uniform vec2 uBaseSize; uniform vec4 uBrush; uniform float uPlate, uGrid, uLines, uPaint;
    float line(float v, float w) { float d = fwidth(v); return (1.0 - smoothstep(0.0, d * w, abs(fract(v - 0.5) - 0.5))) * (1.0 - smoothstep(0.25, 0.6, d)); }
    float axis(float v) { return 1.0 - smoothstep(0.0, fwidth(v) * 1.6, abs(v)); }`)
    .replace('#include <color_fragment>', `#include <color_fragment>
    if (vBase > 0.001) { vec2 u = vW.xy / uBaseSize + 0.5; if (u.x > 0.0 && u.y > 0.0 && u.x < 1.0 && u.y < 1.0) diffuseColor.rgb = mix(diffuseColor.rgb, texture2D(uBase, u).rgb, vBase); }
    if (uPlate > 0.5) diffuseColor.rgb = vec3(0.075);`)
    .replace('#include <opaque_fragment>', `#include <opaque_fragment>
    if (uGrid > 0.5) {
      float g = max(line(vW.x, 1.2), line(vW.y, 1.2)) * 0.10 + max(line(vW.x / 10.0, 1.3), line(vW.y / 10.0, 1.3)) * 0.20;
      gl_FragColor.rgb = mix(gl_FragColor.rgb, vec3(uPlate > 0.5 ? 0.6 : 0.02), g);
      gl_FragColor.rgb = mix(gl_FragColor.rgb, vec3(0.75, 0.10, 0.09), axis(vW.y) * 0.75);
      gl_FragColor.rgb = mix(gl_FragColor.rgb, vec3(0.25, 0.52, 0.06), axis(vW.x) * 0.75);
    }
    if (uLines > 0.5) { // no lines on level ground, where they would only flicker
      float steep = smoothstep(0.02, 0.07, fwidth(vW.z) / (fwidth(vW.x) + fwidth(vW.y) + 1e-6));
      gl_FragColor.rgb = mix(gl_FragColor.rgb, vec3(1.0, 0.95, 0.8), (line(vW.z, 1.3) * 0.35 + line(vW.z / 5.0, 1.6) * 0.45) * steep);
    }
    if (uBrush.w > 0.0) {
      float d = distance(vW.xy, uBrush.xy), e = fwidth(d);
      float ring = 1.0 - smoothstep(e, e * 2.2, abs(d - uBrush.z));
      gl_FragColor.rgb = mix(gl_FragColor.rgb, mix(vec3(1.0, 0.93, 0.8), vec3(0.35, 0.65, 1.0), uPaint), max(ring, (1.0 - smoothstep(0.0, uBrush.z, d)) * 0.16 * uBrush.w));
    }`);
};
export const ground = new THREE.Mesh(new THREE.BufferGeometry(), groundMaterial); ground.receiveShadow = true; ground.castShadow = true; ground.userData.noPick = true; ground.frustumCulled = false;
export const water = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshStandardMaterial({ color: '#5d8796', transparent: true, opacity: 0.72, roughness: 0.25 })); water.userData.noPick = true;
scene.add(ground, water);
const colors = GROUND.map((g) => new THREE.Color(g.color));
let baseNow = null; function setBase(b) { // the picture of the original ground
  if (b === baseNow) return; baseNow = b; if (!b) return; const im = new Image(); im.onload = () => { const x = new THREE.Texture(im); x.colorSpace = THREE.SRGBColorSpace; x.anisotropy = 8; x.needsUpdate = true; groundUniforms.uBase.value.dispose(); groundUniforms.uBase.value = x; groundUniforms.uBaseSize.value.set(b.width, b.depth); invalidate(); };
  im.src = `data:image/${b.image_base64.startsWith('UklG') ? 'webp' : 'png'};base64,${b.image_base64}`;
}
export function buildGround(t) {
  const n = t.nx, m = t.ny, g = new THREE.BufferGeometry(), index = new Uint32Array((n - 1) * (m - 1) * 6);
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(n * m * 3), 3)); g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(n * m * 3), 3)); g.setAttribute('color', new THREE.BufferAttribute(new Float32Array(n * m * 3), 3));
  g.setAttribute('aBase', new THREE.BufferAttribute(new Float32Array(n * m), 1)); setBase(t.base);
  let q = 0; for (let j = 0; j < m - 1; j++) for (let i = 0; i < n - 1; i++) { const a = j * n + i; index.set([a, a + 1, a + n + 1, a, a + n + 1, a + n], q); q += 6; }
  g.setIndex(new THREE.BufferAttribute(index, 1)); ground.geometry.dispose(); ground.geometry = g; updateGround(t); fitSun(Math.max(t.width, t.depth));
}
export function updateGround(t, box = [0, 0, t.nx - 1, t.ny - 1]) {
  const { position: P, normal: N, color: C, aBase: B } = ground.geometry.attributes, n = t.nx, h = t.heights, c = t.cell;
  const [i0, j0, i1, j1] = [Math.max(0, box[0] - 1), Math.max(0, box[1] - 1), Math.min(n - 1, box[2] + 1), Math.min(t.ny - 1, box[3] + 1)];
  for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
    const k = j * n + i, l = h[i ? k - 1 : k], r = h[i < n - 1 ? k + 1 : k], d = h[j ? k - n : k], u = h[j < t.ny - 1 ? k + n : k];
    P.setXYZ(k, t.x(i), t.y(j), h[k]);
    const nx = (l - r) / (2 * c), ny = (d - u) / (2 * c), len = 1 / Math.hypot(nx, ny, 1); N.setXYZ(k, nx * len, ny * len, len);
    const q = colors[t.ground[k]] || colors[0], v = 0.96 + ((k * 7919) % 97) / 97 * 0.08; C.setXYZ(k, q.r * v, q.g * v, q.b * v); B.setX(k, t.ground[k] === ORIGINAL ? 1 : 0);
  }
  for (const a of [P, N, C, B]) { a.clearUpdateRanges(); a.addUpdateRange(j0 * n * a.itemSize, (j1 - j0 + 1) * n * a.itemSize); a.needsUpdate = true; }
  invalidate();
}
export function updateWater(t, w) { water.visible = w.enabled; water.scale.set(t.width, t.depth, 1); water.position.z = w.level; invalidate(); }
/** Where the mouse ray meets the ground, or null. */
export function groundAt(t, x, y) {
  const { origin: o, direction: d } = rayAt(x, y), at = (s) => ({ x: o.x + d.x * s, y: o.y + d.y * s, z: o.z + d.z * s });
  const [lo, hi] = groundRange(t); let s0 = 0, s1 = 6000;
  for (const [p, v, a, b] of [[o.x, d.x, -t.width / 2, t.width / 2], [o.y, d.y, -t.depth / 2, t.depth / 2], [o.z, d.z, lo - 0.5, hi + 0.5]]) {
    if (Math.abs(v) < 1e-9) { if (p < a || p > b) return null; continue; }
    const A = (a - p) / v, B = (b - p) / v; s0 = Math.max(s0, Math.min(A, B)); s1 = Math.min(s1, Math.max(A, B));
  }
  if (s0 > s1) return null;
  const step = t.cell * 0.5; let last = s0;
  for (let s = s0; s <= s1 + step; s += step) {
    const p = at(s);
    if (p.z <= t.height(p.x, p.y)) { let a = last, b = s; for (let k = 0; k < 14; k++) { const m = (a + b) / 2, q = at(m); if (q.z <= t.height(q.x, q.y)) b = m; else a = m; } const q = at(b); return new THREE.Vector3(q.x, q.y, t.height(q.x, q.y)); }
    last = s;
  }
  return null;
}
let rangeCache = null; export const forgetRange = () => { rangeCache = null; };
const groundRange = (t) => (rangeCache ||= t.range());

// ---------------------------------------------------------------- outline of the selection (orange, as in Blender)

export const outline = { selected: [], active: null };
const mask = new THREE.WebGLRenderTarget(1, 1), maskScene = new THREE.Scene(); maskScene.matrixWorldAutoUpdate = false;
const flatRed = new THREE.MeshBasicMaterial({ color: '#ff0000', side: THREE.DoubleSide, depthTest: false }), flatYellow = new THREE.MeshBasicMaterial({ color: '#ffff00', side: THREE.DoubleSide, depthTest: false });
const edge = new THREE.ShaderMaterial({ transparent: true, depthTest: false, depthWrite: false, uniforms: { t: { value: mask.texture }, p: { value: new THREE.Vector2() } },
  vertexShader: 'varying vec2 v; void main(){ v = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }',
  fragmentShader: `varying vec2 v; uniform sampler2D t; uniform vec2 p; void main(){ vec4 c = texture2D(t, v); vec2 m = vec2(0.0); for (int i = 0; i < 12; i++) { float a = float(i) * 0.5236; m = max(m, texture2D(t, v + vec2(cos(a), sin(a)) * p).rg); }
    if (c.g > 0.5 || (c.r > 0.5 && m.g < 0.5) || m.r < 0.5) discard; gl_FragColor = vec4(m.g > 0.5 ? vec3(1.0, 0.68, 0.28) : vec3(0.96, 0.40, 0.05), 1.0); }` });
const quadScene = new THREE.Scene(), quadCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1); quadScene.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), edge));
function drawOutline() {
  if (!outline.selected.length) return;
  renderer.setRenderTarget(mask); renderer.setClearColor(0x000000, 0); renderer.clear(); renderer.autoClear = false;
  const shadow = renderer.shadowMap.enabled; renderer.shadowMap.enabled = false;
  maskScene.children = outline.selected; maskScene.overrideMaterial = flatRed; renderer.render(maskScene, camera());
  if (outline.active) { maskScene.children = [outline.active]; maskScene.overrideMaterial = flatYellow; renderer.render(maskScene, camera()); }
  maskScene.children = []; renderer.shadowMap.enabled = shadow; renderer.setRenderTarget(null); renderer.render(quadScene, quadCam); renderer.autoClear = true;
}

// ---------------------------------------------------------------- drawing

let dirty = true; const after = [];
export function invalidate() { dirty = true; }
export const onDraw = (f) => after.push(f);
export function resize() {
  const r = canvas.parentElement.getBoundingClientRect(); size.w = Math.max(1, r.width); size.h = Math.max(1, r.height);
  renderer.setSize(size.w, size.h, false); const p = renderer.getPixelRatio(); mask.setSize(size.w * p, size.h * p); edge.uniforms.p.value.set((1.6 * p) / (size.w * p), (1.6 * p) / (size.h * p)); updateCamera();
}
export function draw() { dirty = false; renderer.render(scene, camera()); drawOutline(); after.forEach((f) => f()); }
export function loop() { if (dirty) draw(); requestAnimationFrame(loop); }
export function picture(max = 1100) { draw(); const k = Math.min(1, max / canvas.width), c = document.createElement('canvas'); c.width = canvas.width * k; c.height = canvas.height * k; c.getContext('2d').drawImage(canvas, 0, 0, c.width, c.height); return c.toDataURL('image/jpeg', 0.8); }

const thumb = new THREE.WebGLRenderTarget(144, 108, { samples: 4 }), thumbScene = new THREE.Scene(), thumbCam = new THREE.PerspectiveCamera(20.9, 4 / 3, 0.01, 2000);
{ const l = new THREE.DirectionalLight('#fff1d8', 2.6); l.position.set(-2, -5, 5); thumbScene.add(l, new THREE.HemisphereLight('#e8eff5', '#8b8268', 2)); }
/** Draws a small picture of an object into a 2D canvas. */
export function drawThumb(object, target) {
  const parent = object.parent; thumbScene.add(object); object.updateMatrixWorld(true);
  const s = boxOf(object).getBoundingSphere(new THREE.Sphere()), d = (Math.max(0.05, s.radius) * 1.02) / Math.sin(10.45 * DEG);
  thumbCam.quaternion.setFromAxisAngle(ZA, 45 * DEG).multiply(new THREE.Quaternion().setFromAxisAngle(XA, 62 * DEG)); thumbCam.position.set(0, 0, d).applyQuaternion(thumbCam.quaternion).add(s.center);
  renderer.setRenderTarget(thumb); renderer.setClearColor(0, 0); renderer.clear(); renderer.render(thumbScene, thumbCam);
  const { width: w, height: h } = thumb, px = new Uint8Array(w * h * 4); renderer.readRenderTargetPixels(thumb, 0, 0, w, h, px); renderer.setRenderTarget(null);
  target.width = w; target.height = h; const g = target.getContext('2d'), im = g.createImageData(w, h), curve = (v) => 255 * (v <= 0.0031308 ? v * 12.92 : 1.055 * v ** (1 / 2.4) - 0.055);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const a = ((h - 1 - y) * w + x) * 4, b = (y * w + x) * 4; for (let c = 0; c < 3; c++) im.data[b + c] = curve(px[a + c] / 255); im.data[b + 3] = px[a + 3]; }
  g.putImageData(im, 0, 0); thumbScene.remove(object); if (parent) parent.add(object); invalidate();
}
/** Bounding box of the visible meshes. */
export function boxOf(root) { const b = new THREE.Box3(), t = new THREE.Box3(); root.updateWorldMatrix(true, true); root.traverse((o) => { if (o.isMesh && o.visible && !o.userData.noBox) { if (!o.geometry.boundingBox) o.geometry.computeBoundingBox(); b.union(t.copy(o.geometry.boundingBox).applyMatrix4(o.matrixWorld)); } }); return b; }
