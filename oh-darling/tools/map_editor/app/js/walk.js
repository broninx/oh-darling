// Walk mode: the player and the camera of the game, in the map that is open.
// The numbers come from the game project: scenes/characters/player/player.gd, scenes/camera/player_camera.gd, data/camera/*.tres,
// scenes/components/character_model/ and level_transition. If the game changes them, change them here too.
import * as THREE from 'three';
import * as V from './view.js';
import * as D from './doc.js';
import { file } from './net.js';
import { isCollision } from '../shared/glb.js';

const WALK = 1.35, JOG = 4, RADIUS = 0.35, HEIGHT = 1.75, STEP = 0.35, REST = 0.3; // metres, metres per second
const VIEW = 13.6, FOV = 20.9, DIST = VIEW / 2 / Math.tan((FOV * Math.PI) / 360), CENTRE = [0.3, -0.41];
const OUTSIDE = { zoom: 1, wheelIn: 0.15, wheelOut: 0.15, look: 3.5 }, LARGE = { zoom: 0.85, wheelIn: 0.15, wheelOut: 0.1, look: 2.5 }, MEDIUM = { zoom: 0.7, wheelIn: 0.15, wheelOut: 0.1, look: 2 }, SMALL = { zoom: 0.55, wheelIn: 0.1, wheelOut: 0.1, look: 1 };
const preset = () => { const f = D.state.map.floor; if (!f || !D.inside()) return OUTSIDE; return f.width <= 10 && f.depth <= 10 ? SMALL : /hall/.test(D.state.mapId) || f.depth > 24 ? LARGE : MEDIUM; };
const CLIPS = [['Man_Idle', 0, 4.167], ['Man_Walk', WALK, 1.25], ['Man_Jog', JOG, 1.35]]; // name, speed, length of one cycle
const $ = (s) => document.querySelector(s), view = $('#viewport'), { state } = D, smooth = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt)), clamp = (v, a, b) => Math.min(b, Math.max(a, v));

// ---------------------------------------------------------------- collision: the same "-colonly" meshes that Godot uses

const CELL = 2; let tris = [], grid = new Map(), stamp = 0;
const key = (i, j) => (i + 4096) * 8192 + j + 4096;
function addTriangle(a, b, c) {
  const n = new THREE.Vector3().subVectors(b, a).cross(new THREE.Vector3().subVectors(c, a)), l = n.length(); if (l < 1e-9) return; n.divideScalar(l);
  const t = { p: [[a.x, a.y, a.z], [b.x, b.y, b.z], [c.x, c.y, c.z]], n: [n.x, n.y, n.z], lo: Math.min(a.z, b.z, c.z), hi: Math.max(a.z, b.z, c.z), seen: 0 }, lim = (k, f) => Math.floor(f(a[k], b[k], c[k]) / CELL);
  for (let i = lim('x', Math.min); i <= lim('x', Math.max); i++) for (let j = lim('y', Math.min); j <= lim('y', Math.max); j++) { const k = key(i, j), g = grid.get(k); if (g) g.push(t); else grid.set(k, [t]); } tris.push(t);
}
function addMesh(m) { const P = m.geometry.attributes.position, I = m.geometry.index, n = I ? I.count : P.count, v = (i) => new THREE.Vector3().fromBufferAttribute(P, I ? I.getX(i) : i).applyMatrix4(m.matrixWorld); for (let i = 0; i + 2 < n; i += 3) addTriangle(v(i), v(i + 1), v(i + 2)); }
function readMap() {
  tris = []; grid = new Map(); V.mapRoot.updateMatrixWorld(true);
  for (const o of state.map.objects) {
    if (o.hidden || o.kind === 'marker' || o.asset === 'mc') continue; const node = D.mapCtx.node(o.id); if (!node) continue;
    if (o.kind === 'block') { node.traverse((m) => m.isMesh && addMesh(m)); continue; }
    let found = false; node.traverse((q) => { if (isCollision(q.name) || isCollision(q.userData.name)) q.traverse((m) => { if (m.isMesh) { addMesh(m); found = true; } }); });
    if (!found && /character/i.test(D.assets.get(o.asset)?.category || '')) { const m = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 1.7, 8).rotateX(Math.PI / 2).translate(0, 0, 0.85)); m.position.set(...o.position); m.updateMatrixWorld(); addMesh(m); }
  }
}
function near(x, y, r) { const out = [], s = ++stamp; for (let i = Math.floor((x - r) / CELL); i <= Math.floor((x + r) / CELL); i++) for (let j = Math.floor((y - r) / CELL); j <= Math.floor((y + r) / CELL); j++) for (const t of grid.get(key(i, j)) || []) if (t.seen !== s) { t.seen = s; out.push(t); } return out; }
const side = (a, b, x, y) => (b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0]);
/** Height of the highest surface to stand on, not higher than `top`. */
function floorAt(x, y, top) {
  let z = D.groundZ(x, y); if (z > top) z = -Infinity;
  for (const t of near(x, y, 0)) { if (Math.abs(t.n[2]) < 0.7) continue; const [a, b, c] = t.p, s = [side(a, b, x, y), side(b, c, x, y), side(c, a, x, y)]; if (Math.min(...s) < -1e-6 && Math.max(...s) > 1e-6) continue; const h = a[2] - (t.n[0] * (x - a[0]) + t.n[1] * (y - a[1])) / t.n[2]; if (h <= top && h > z) z = h; }
  return z;
}
const slab = (p, z, up) => { const out = []; for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length], A = up ? a[2] >= z : a[2] <= z, B = up ? b[2] >= z : b[2] <= z; if (A) out.push(a); if (A !== B) { const f = (z - a[2]) / (b[2] - a[2]); out.push([a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, z]); } } return out; };
/** How a circle at (x, y) must move so that it does not touch this triangle, between two heights. Null: it does not touch. */
function push(t, x, y, lo, hi, r) {
  if (t.hi <= lo || t.lo >= hi) return null; let p = t.p; if (t.lo < lo) p = slab(p, lo, true); if (t.hi > hi) p = slab(p, hi, false); if (p.length < 2) return null;
  let best = Infinity, bx = 0, by = 0, pos = 0, neg = 0;
  for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length], dx = b[0] - a[0], dy = b[1] - a[1], q = dx * dx + dy * dy, f = q ? clamp(((x - a[0]) * dx + (y - a[1]) * dy) / q, 0, 1) : 0, cx = a[0] + dx * f - x, cy = a[1] + dy * f - y, d = Math.hypot(cx, cy); if (d < best) { best = d; bx = cx; by = cy; } const s = side(a, b, x, y); if (s > 1e-6) pos++; if (s < -1e-6) neg++; }
  const within = Math.abs(t.n[2]) > 0.05 && !(pos && neg) && pos + neg > 0; if (!within && best >= r) return null;
  if (best < 1e-6) return [t.n[0] * r, t.n[1] * r]; const k = within ? (best + r) / best : -(r - best) / best; return [bx * k, by * k];
}
const clear = (x, y, z, r = RADIUS - 0.03) => !near(x, y, r).some((t) => push(t, x, y, z + STEP + 0.05, z + HEIGHT, r));
const steep = (x0, y0, x, y) => !D.inside() && state.terrain.height(x, y) - state.terrain.height(x0, y0) > Math.hypot(x - x0, y - y0);
const inMap = (x, y) => Math.abs(x) < state.terrain.width / 2 - 0.5 && Math.abs(y) < state.terrain.depth / 2 - 0.5;
/** Moves the body, and slides along walls. */
function slide(b, dx, dy) {
  const n = Math.max(1, Math.ceil(Math.hypot(dx, dy) / 0.08));
  for (let i = 0; i < n; i++) {
    let x = b.x + dx / n, y = b.y + dy / n; const list = near(x, y, RADIUS + 0.2), lo = b.z + STEP + 0.05, hi = b.z + HEIGHT;
    for (let k = 0; k < 6; k++) { let hit = false; for (const t of list) { const p = push(t, x, y, lo, hi, RADIUS); if (p && Math.hypot(...p) > 1e-4) { x += p[0]; y += p[1]; hit = true; } } if (!hit) break; }
    if (Math.hypot(x - b.x, y - b.y) > 0.4 || !inMap(x, y) || steep(b.x, b.y, x, y) || list.some((t) => push(t, x, y, lo, hi, RADIUS - 0.03))) return;
    const z = floorAt(x, y, b.z + STEP); if (z === -Infinity || z < b.z - 1.2) return; b.x = x; b.y = y; if (z >= b.z || b.z - z < 0.12) { b.z = z; b.fall = 0; }
  }
}

// ---------------------------------------------------------------- the path of a click walk

const G = 0.25;
function findPath(b, to) {
  const start = [Math.round(b.x / G), Math.round(b.y / G)], end = [Math.round(to.x / G), Math.round(to.y / G)], far = (i, j) => { const dx = Math.abs(i - end[0]), dy = Math.abs(j - end[1]); return Math.max(dx, dy) + 0.414 * Math.min(dx, dy); };
  const nodes = new Map(), first = { i: start[0], j: start[1], z: b.z, g: 0, from: null }, heap = []; first.f = far(...start); nodes.set(key(...start), first);
  const add = (n) => { let k = heap.push(n) - 1; while (k) { const u = (k - 1) >> 1; if (heap[u].f <= n.f) break; heap[k] = heap[u]; k = u; } heap[k] = n; };
  const take = () => { const top = heap[0], n = heap.pop(); if (heap.length) { let k = 0; for (;;) { let c = 2 * k + 1; if (c >= heap.length) break; if (c + 1 < heap.length && heap[c + 1].f < heap[c].f) c++; if (heap[c].f >= n.f) break; heap[k] = heap[c]; k = c; } heap[k] = n; } return top; };
  add(first); let best = first, count = 0;
  while (heap.length && count++ < 24000) {
    const n = take(); if (n.done) continue; n.done = true; if (far(n.i, n.j) < far(best.i, best.j)) best = n; if (n.i === end[0] && n.j === end[1]) break;
    for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]) {
      const i = n.i + di, j = n.j + dj, k = key(i, j), old = nodes.get(k); if (old === null || old?.done) continue; const g = n.g + (di && dj ? 1.414 : 1); if (old && old.g <= g) continue;
      let z = old?.z; if (z === undefined) { const x = i * G, y = j * G; z = inMap(x, y) ? floorAt(x, y, n.z + STEP) : -Infinity; if (z < n.z - 1) continue; if (steep(n.i * G, n.j * G, x, y)) continue; if (!clear(x, y, z)) { nodes.set(k, null); continue; } }
      const m = { i, j, z, g, f: g + far(i, j), from: n }; if (old) old.done = true; nodes.set(k, m); add(m);
    }
  }
  const raw = []; for (let n = best; n; n = n.from) raw.unshift(n.from ? { x: n.i * G, y: n.j * G, z: n.z } : { x: b.x, y: b.y, z: b.z });
  const reached = far(best.i, best.j) < 2; if (reached && clear(to.x, to.y, best.z)) raw.push({ x: to.x, y: to.y, z: best.z });
  const free = (a, c) => { const d = Math.hypot(c.x - a.x, c.y - a.y), n = Math.ceil(d / 0.15); let z = a.z, px = a.x, py = a.y; for (let i = 1; i <= n; i++) { const x = a.x + ((c.x - a.x) * i) / n, y = a.y + ((c.y - a.y) * i) / n, h = floorAt(x, y, z + STEP); if (h < z - 0.5 || steep(px, py, x, y) || !clear(x, y, h, RADIUS)) return false; z = h; px = x; py = y; } return Math.abs(z - c.z) < 0.5; };
  const path = []; for (let i = 0; i < raw.length - 1;) { let k = Math.min(raw.length - 1, i + 60); while (k > i + 1 && !free(raw[i], raw[k])) k = k - i > 8 ? k - 4 : k - 1; path.push(raw[k]); i = k; }
  return { path, reached };
}

// ---------------------------------------------------------------- player model, marker, sound

let hero = null, on = false, body, keys = new Set(), path = [], target = null, jogClick = false, stuck = 0, mouse = null, wheel = 0, cam, before = null, busy = false, last = 0, stepTime = 0, sound = null, doors = [], nearDoor = null;
const markG = new THREE.Group(); markG.visible = false; V.scene.add(markG);
{ const m = new THREE.MeshBasicMaterial({ color: '#e8b23c', transparent: true, depthWrite: false }); markG.add(new THREE.Mesh(new THREE.CircleGeometry(0.09, 9), m)); for (let i = 0; i < 7; i++) { const a = i * 0.8976, s = new THREE.Mesh(new THREE.PlaneGeometry(0.12, 0.035), m); s.userData.a = a; s.rotation.z = a; markG.add(s); } }
async function load() {
  if (hero) return; const gltf = await D.parseGlb(await file('player.glb')), root = D.wrap(gltf), turn = new THREE.Group(); turn.add(root); root.position.z = 0.027;
  root.traverse((m) => { if (m.isMesh) { m.frustumCulled = false; m.castShadow = false; m.receiveShadow = false; m.userData.noPick = true; } });
  const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'), f = g.createRadialGradient(32, 32, 4, 32, 32, 31); f.addColorStop(0, '#000a'); f.addColorStop(0.5, '#0007'); f.addColorStop(1, '#0000'); g.fillStyle = f; g.fillRect(0, 0, 64, 64);
  const shade = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(c), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 })); shade.position.z = 0.03;
  const group = new THREE.Group(); group.add(turn, shade); group.visible = false; V.scene.add(group); const mixer = new THREE.AnimationMixer(gltf.scene);
  const clips = CLIPS.map(([name, speed, length]) => { const clip = gltf.animations.find((a) => a.name === name), a = mixer.clipAction(clip); a.timeScale = clip.duration / length; a.play(); a.setEffectiveWeight(speed ? 0 : 1); return { a, speed }; });
  hero = { group, turn, mixer, clips, shown: 0 };
  try { const x = new AudioContext(), buffer = await x.decodeAudioData(await file('footstep.wav')); sound = () => { const s = x.createBufferSource(), v = x.createGain(); s.buffer = buffer; s.playbackRate.value = 1 + (Math.random() - 0.5) * 0.2; v.gain.value = 0.25; s.connect(v).connect(x.destination); s.start(); }; } catch { /* no sound */ }
}
function animate(speed, dt) {
  hero.shown = smooth(hero.shown, speed, 10, dt); const s = hero.shown, [i, w, j] = hero.clips; const k = s <= WALK ? s / WALK : 1 - Math.min(1, (s - WALK) / (JOG - WALK));
  i.a.setEffectiveWeight(s <= WALK ? 1 - k : 0); w.a.setEffectiveWeight(k); j.a.setEffectiveWeight(s <= WALK ? 0 : 1 - k); hero.mixer.update(dt);
}

// ---------------------------------------------------------------- places and doors

const label = (id) => D.placeInfo(id)?.label || id, wait = (ms) => new Promise((r) => { setTimeout(r, ms); });
const doorName = (d) => (d.to === state.mapId ? d.name : d.to === 'town' ? 'Outside' : label(d.to));
function put(o, facing) {
  const [x, y, z] = o.position; body = { x, y, z: Math.max(floorAt(x, y, z + 1), -50), vx: 0, vy: 0, fall: 0, yaw: facing }; if (!clear(x, y, body.z)) { search: for (let r = 0.2; r < 3; r += 0.2) for (let a = 0; a < 6.28; a += 0.39) { const u = x + r * Math.cos(a), v = y + r * Math.sin(a), h = floorAt(u, v, body.z + STEP); if (h > body.z - 0.5 && clear(u, v, h)) { Object.assign(body, { x: u, y: v, z: h }); break search; } } }
  body.show = body.z; stop();
}
const turnOf = (o) => (o.rotation[2] * Math.PI) / 180;
function enter(from, at) {
  readMap(); doors = state.map.objects.filter((o) => o.marker === 'door' && o.to && !o.hidden); const d = at ? doors.find((o) => o.name === at) : from && doors.find((o) => o.to === from), start = state.map.objects.find((o) => o.marker === 'player_start');
  const o = d || start || doors[0] || { position: [0, 0, 0], rotation: [0, 0, 0] }; put(o, o.marker === 'door' && D.inside() ? turnOf(o) + Math.PI : turnOf(o));
  const p = preset(); cam = { preset: p.zoom, wheel: clamp(wheel, -p.wheelIn, p.wheelOut), open: 0, look: [0, 0] }; wheel = cam.wheel; hero.group.visible = true; frame(0);
}
async function useDoor(d) {
  if (busy) return; busy = true; stop(); body.vx = body.vy = 0; const f = $('#walk-fade'); f.style.transition = 'opacity .35s ease-in-out'; f.style.opacity = 1; await wait(370);
  try { const from = state.mapId; if (d.to !== from) await D.openMap(d.to); if (on) { V.overlay.visible = false; enter(from, d.to === from ? d.at : null); } } catch (e) { D.toast(e.message, true); }
  await wait(50); f.style.transition = 'opacity .5s ease-in-out'; f.style.opacity = 0; busy = false;
}

// ---------------------------------------------------------------- each picture

function stop() { path = []; target = null; jogClick = false; stuck = 0; markG.visible = false; }
const RIGHT = [Math.SQRT1_2, Math.SQRT1_2], UP = [-Math.SQRT1_2, Math.SQRT1_2]; // screen directions on the ground
function frame(dt) {
  const b = body, held = (a) => (keys.has(a) ? 1 : 0), ix = held('KeyD') - held('KeyA'), iy = held('KeyW') - held('KeyS'), jog = keys.has('ShiftLeft') || keys.has('ShiftRight'); let vx = 0, vy = 0;
  if (!busy) {
    if (ix || iy) { stop(); const l = Math.hypot(ix, iy), s = (jog ? JOG : WALK) / l; vx = (RIGHT[0] * ix + UP[0] * iy) * s; vy = (RIGHT[1] * ix + UP[1] * iy) * s; }
    else if (path.length) {
      while (path.length && Math.hypot(path[0].x - b.x, path[0].y - b.y) < (path.length > 1 ? 0.15 : 0.1)) path.shift();
      if (path.length && dt) { const dx = path[0].x - b.x, dy = path[0].y - b.y, l = Math.hypot(dx, dy), s = Math.min(jog || jogClick ? JOG : WALK, l / dt); vx = (dx / l) * s; vy = (dy / l) * s; }
    }
    if (!path.length && target) { const d = target; stop(); if (Math.hypot(d.position[0] - b.x, d.position[1] - b.y) < 1.6) useDoor(d); } else if (!path.length) stop();
  }
  const x0 = b.x, y0 = b.y; if (dt) { slide(b, vx * dt, vy * dt); b.vx = (b.x - x0) / dt; b.vy = (b.y - y0) / dt; const z = floorAt(b.x, b.y, b.z + STEP); if (z < b.z - 0.001) { b.fall += 9.8 * dt; b.z = Math.max(z, b.z - b.fall * dt); } else b.fall = 0; }
  const speed = Math.hypot(b.vx, b.vy); if (path.length && dt) { stuck = speed < 0.2 ? stuck + dt : 0; if (stuck > 0.5) stop(); }
  if (speed > 0.1) { const to = Math.atan2(b.vx, -b.vy); b.yaw += (((to - b.yaw + Math.PI) % (2 * Math.PI) + 2 * Math.PI) % (2 * Math.PI) - Math.PI) * (1 - Math.exp(-14 * dt)); }
  if (speed < REST) stepTime = 0.15; else if ((stepTime -= dt) <= 0) { sound?.(); stepTime += (speed > (WALK + JOG) / 2 ? 1.35 : 1.25) / 2; }
  b.show = Math.abs(b.show - b.z) > 1 ? b.z : smooth(b.show, b.z, 18, dt); hero.group.position.set(b.x, b.y, b.show); hero.turn.rotation.z = b.yaw; animate(speed, dt);
  // camera layers: zoom of the place, wheel, movement, look toward the mouse
  const p = preset(); cam.preset = smooth(cam.preset, p.zoom, 2, dt); cam.wheel = smooth(cam.wheel, wheel, 8, dt); const open = speed <= REST ? 0 : speed <= WALK ? (0.03 * (speed - REST)) / (WALK - REST) : Math.min(0.08, 0.03 + (0.05 * (speed - WALK)) / (JOG - WALK)); cam.open = smooth(cam.open, open, 1.5, dt);
  const zoom = cam.preset * (1 + cam.wheel) * (1 + cam.open); let look = [0, 0];
  if (mouse) { const mx = clamp((mouse.x / V.size.w) * 2 - 1, -1, 1), my = clamp((mouse.y / V.size.h) * 2 - 1, -1, 1), l = Math.hypot(mx, my), a = clamp((l - 0.2) / 0.8, 0, 1); if (a > 0) { const s = ((a / l) * p.look * zoom) / cam.preset; look = [0, 1].map((k) => (RIGHT[k] * mx - UP[k] * my) * s); } }
  cam.look = cam.look.map((v, k) => smooth(v, look[k], 3, dt));
  V.nav.target.set(b.x + CENTRE[0] + cam.look[0], b.y + CENTRE[1] + cam.look[1], b.show); Object.assign(V.nav, { yaw: 45, tilt: 50, fov: FOV, ortho: true, auto: false, game: null, dist: DIST * zoom }); V.updateCamera();
  if (markG.visible) { const t = (performance.now() % 920) / 920, q = t < 0.24 ? t / 0.24 : 1, away = t > 0.67 ? (t - 0.67) / 0.33 : 0; markG.children.forEach((m, i) => { if (!i) return; const d = 0.14 + 0.08 * q + 0.1 * away; m.position.set(Math.cos(m.userData.a) * d, Math.sin(m.userData.a) * d, 0); m.scale.set(q * (1 - away) + 0.01, 1, 1); }); }
  let best = null, far = 1.5; for (const d of doors) { const l = Math.hypot(d.position[0] - b.x, d.position[1] - b.y); if (l < far && Math.abs(d.position[2] - b.z) < 1.2) { far = l; best = d; } } if (busy) best = null;
  if (best !== nearDoor) { nearDoor = best; const e = $('#walk-door'); e.hidden = !best; if (best) e.querySelector('span').textContent = doorName(best); }
}
function tick(now) { if (!on) return; const dt = Math.min(0.05, (now - last) / 1000 || 0); last = now; if (body && !busy) frame(dt); else if (body) { animate(0, dt); V.invalidate(); } requestAnimationFrame(tick); }

// ---------------------------------------------------------------- mouse and keyboard

/** The door under the mouse: the marker is in front of the door, on the ground. */
function doorAt(x, y) { const px = V.size.h / (VIEW * cam.preset); let best = null, far = Infinity; for (const d of doors) { const s = V.toScreen(new THREE.Vector3(d.position[0], d.position[1], d.position[2] + 1.1)), dx = Math.abs(s.x - x), dy = Math.abs(s.y - y); if (dx < 0.8 * px && dy < 1.05 * px && dx + dy < far) { far = dx + dy; best = d; } } return best; }
function click(x, y) {
  const d = doorAt(x, y); if (d) { const r = findPath(body, { x: d.position[0], y: d.position[1] }); stop(); target = d; path = r.path; return; }
  const list = V.pickAll(x, y, [V.mapRoot], D.others(new Set())).map((h) => ({ p: h.point, up: h.face.normal.clone().transformDirection(h.object.matrixWorld).z, d: h.distance })).filter((h) => h.up > 0.7), g = V.groundAt(state.terrain, x, y); if (g) list.push({ p: g, d: g.distanceTo(V.camera().position) }); list.sort((a, b) => a.d - b.d);
  let first = null, tries = 0; for (const { p } of list) { if (p.z - D.groundZ(p.x, p.y) > 1.8 || !inMap(p.x, p.y)) continue; const z = floorAt(p.x, p.y, p.z + 0.2); if (Math.abs(z - p.z) > 0.4) continue; if (!clear(p.x, p.y, z, 0.05) && p !== g) continue; const r = findPath(body, p); first ||= { r, p }; if (r.reached) { first = { r, p }; break; } if (++tries > 2) break; }
  if (!first) return; stop(); path = first.r.path; const e = path.at(-1); if (e) { markG.position.set(e.x, e.y, e.z + 0.04); markG.visible = true; }
}
const eat = (e) => { e.preventDefault(); e.stopImmediatePropagation(); }, at = (e) => { const r = view.getBoundingClientRect(); return { x: e.clientX - r.left, y: e.clientY - r.top }; }; let downAt = 0;
const listeners = {
  keydown(e) { if (e.ctrlKey || e.metaKey) { if (e.code === 'KeyS') eat(e); return; } eat(e); if (e.code === 'Escape') return leave(); if (e.code === 'KeyE' && nearDoor && !e.repeat) return void useDoor(nearDoor); keys.add(e.code); },
  keyup(e) { keys.delete(e.code); if (!e.metaKey) e.stopImmediatePropagation(); if (e.key === 'Meta') keys.clear(); },
  pointerdown(e) { if (e.target.closest('#walk')) return; eat(e); if (e.button || busy) return; const m = at(e); mouse = m; if (e.timeStamp - downAt < 400 && path.length) { jogClick = true; downAt = 0; return; } downAt = e.timeStamp; click(m.x, m.y); },
  pointermove(e) { mouse = e.pointerType === 'touch' ? null : at(e); if (body && !busy) view.style.cursor = mouse && doorAt(mouse.x, mouse.y) ? 'pointer' : 'default'; e.stopImmediatePropagation(); },
  pointerup(e) { if (!e.target.closest('#walk')) eat(e); }, contextmenu: eat, dblclick: eat,
  wheel(e) { eat(e); const p = preset(); wheel = clamp(wheel + clamp(e.deltaY / 100, -1, 1) * 0.05, -p.wheelIn, p.wheelOut); },
  blur() { keys.clear(); mouse = null; },
};
export async function start() {
  if (on || busy) return; busy = true; try { D.toast('The player loads…'); await load(); await D.loadUsed(); } catch (e) { busy = false; return D.toast(e.message, true); } $('#toast').hidden = true;
  on = true; busy = false; state.walking = true; before = { map: state.mapId, nav: { ...V.nav, target: V.nav.target.clone() }, grid: V.groundUniforms.uGrid.value, lines: V.groundUniforms.uLines.value, exterior: state.exterior }; D.mapCtx.sel.clear(); D.mapCtx.active = null; V.groundUniforms.uGrid.value = V.groundUniforms.uLines.value = 0; state.exterior = false; V.overlay.visible = false;
  document.body.classList.add('walking'); $('#walk').hidden = false; $('#walk-keys').classList.remove('off'); setTimeout(() => $('#walk-keys').classList.add('off'), 9000); document.activeElement?.blur(); for (const [k, f] of Object.entries(listeners)) window.addEventListener(k, f, { capture: true, passive: false });
  D.syncAll(); V.resize(); enter(); D.refresh(); last = performance.now(); requestAnimationFrame(tick);
}
export function leave() {
  if (!on || busy) return; on = false; state.walking = false; stop(); keys.clear(); for (const [k, f] of Object.entries(listeners)) window.removeEventListener(k, f, { capture: true }); hero.group.visible = false; V.overlay.visible = true; $('#walk').hidden = true; $('#walk-door').hidden = true; nearDoor = null; document.body.classList.remove('walking'); view.style.cursor = '';
  V.groundUniforms.uGrid.value = before.grid; V.groundUniforms.uLines.value = before.lines; state.exterior = before.exterior; D.syncAll(); V.resize(); if (state.mapId === before.map) Object.assign(V.nav, before.nav); else D.showMap(); V.updateCamera(); D.refresh();
}
$('#walk-leave').onclick = leave; $('#walk-door').onclick = () => nearDoor && useDoor(nearDoor);
export const test = { get body() { return body; }, get on() { return on; }, get busy() { return busy; }, get doors() { return doors; }, get path() { return path; }, get zoom() { return cam; }, findPath, clear, floorAt, click, useDoor, tris: () => tris.length };
