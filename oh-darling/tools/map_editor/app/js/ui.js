// Panels, menus and small controls.
import * as THREE from 'three';
import * as V from './view.js';
import * as D from './doc.js';
import { STREET_TYPES } from '../shared/streets.js';
import * as A from './asset.js';
import * as T from './sculpt.js';
import { op } from './transform.js';
import { GROUND, SHAPES } from '../shared/terrain.js';
const { state, mapCtx, assets, r3 } = D, $ = (s) => document.querySelector(s);

export function h(tag, props = {}, ...kids) {
  const e = document.createElement(tag); for (const [k, v] of Object.entries(props)) { if (k === 'class') e.className = v; else if (k === 'style') e.style.cssText = v; else if (k.startsWith('on')) e[k] = v; else if (k in e && k !== 'list') e[k] = v; else if (v !== false && v != null) e.setAttribute(k, v); }
  e.append(...kids.flat().filter((k) => k != null && k !== false)); return e;
}

// ---------------------------------------------------------------- toast and menus

let toastTimer; export function toast(text, bad = false) { const t = $('#toast'); t.textContent = text; t.className = bad ? 'bad' : ''; t.hidden = false; clearTimeout(toastTimer); toastTimer = setTimeout(() => { t.hidden = true; }, bad ? 9000 : 5000); } D.setToast(toast);
$('#toast').onclick = () => { $('#toast').hidden = true; };
let menuKeys = null;
export const menuOpen = () => !$('#popup').hidden;
export function closeMenu() { $('#popup').hidden = true; menuKeys = null; }
/** items: { label, key, run } | '-' | { title } */
export function menu(items, x, y, { search = false } = {}) {
  const p = $('#popup'); let at = 0, shown = [];
  const list = h('div'), field = search ? h('input', { placeholder: 'Type to search', oninput: () => fill() }) : null;
  const go = (i) => { closeMenu(); i.run(); }, mark = () => shown.forEach((b, i) => { b.classList.toggle('on', i === at); if (i === at) b.scrollIntoView({ block: 'nearest' }); });
  function fill() { const q = field?.value.trim().toLowerCase() || ''; list.replaceChildren(); shown = []; at = 0; for (const i of items) { if (i === '-') { if (!q) list.append(h('hr')); continue; } if (i.title) { if (!q) list.append(h('div', { class: 'title' }, i.title)); continue; } if (q && !i.label.toLowerCase().includes(q)) continue; const b = h('button', { onclick: () => go(i), onmousemove: () => { at = shown.indexOf(b); mark(); } }, h('span', {}, i.label), i.key ? h('kbd', {}, i.key) : null); b.item = i; shown.push(b); list.append(b); } mark(); }
  p.replaceChildren(...(field ? [field] : []), list); fill(); p.hidden = false; const r = p.getBoundingClientRect(); p.style.left = `${Math.max(4, Math.min(x, innerWidth - r.width - 4))}px`; p.style.top = `${Math.max(4, Math.min(y, innerHeight - r.height - 4))}px`; field?.focus();
  menuKeys = (e) => { if (e.key === 'Escape') closeMenu(); else if (e.key === 'ArrowDown') at = Math.min(shown.length - 1, at + 1); else if (e.key === 'ArrowUp') at = Math.max(0, at - 1); else if (e.key === 'Enter') { if (shown[at]) return go(shown[at].item); closeMenu(); } else return false; mark(); return true; };
}
export function menuKey(e) { if (menuKeys && menuKeys(e) !== false) e.preventDefault(); }
addEventListener('pointerdown', (e) => { if (menuOpen() && !$('#popup').contains(e.target)) { closeMenu(); } }, true);

// ---------------------------------------------------------------- fields

/** A number field: drag to change, click to type (simple arithmetic is permitted), as in Blender. */
export function num(value, set, { step = 0.1, digits = 3, live } = {}) {
  const show = (v) => String(+(+v).toFixed(digits)), f = h('input', { class: 'num', value: show(value), inputMode: 'decimal' }); let drag = null;
  f.onpointerdown = (e) => { if (document.activeElement === f || e.button) return; e.preventDefault(); drag = { x: e.clientX, v: +value, moved: false }; f.setPointerCapture(e.pointerId); };
  f.onpointermove = (e) => { if (!drag) return; const d = e.clientX - drag.x; if (Math.abs(d) > 3) drag.moved = true; if (drag.moved) { drag.now = drag.v + Math.round(d / 2) * step * (e.shiftKey ? 0.1 : 1); f.value = show(drag.now); live?.(drag.now); } };
  f.onpointerup = () => { const g = drag; drag = null; if (!g) return; if (g.moved) set(+show(g.now)); else { f.focus(); f.select(); } };
  f.onchange = () => { const t = f.value.replace(',', '.'); let v = NaN; if (/^[\d\s.+\-*/()]+$/.test(t)) try { v = Function(`return (${t})`)(); } catch { /* not a number */ } if (Number.isFinite(v)) set(v); else f.value = show(value); };
  f.onkeydown = (e) => { e.stopPropagation(); if (e.key === 'Enter') f.blur(); if (e.key === 'Escape') { f.value = show(value); f.blur(); } }; return f;
}
const P = { walk: 'M8 4.200a1.300 1.300 0 1 0 0-2.600 1.300 1.300 0 0 0 0 2.600M8 6v4M8 10l-2.200 4M8 10l2.200 4M4.800 9 8 6.200 11.200 9', street: 'M5.500 2 2.500 14M10.500 2l3 12M8 2.500v2M8 7v2M8 11.500v2', magnet: 'M4 2v6a4 4 0 0 0 8 0V2M4 5h2.6M9.4 5H12M6.6 2v6a1.4 1.4 0 0 0 2.8 0V2M4 2h2.6M9.4 2H12', grid: 'M2.5 2.5h11v11h-11zM2.5 6.2h11M2.5 9.8h11M6.2 2.5v11M9.8 2.5v11', lines: 'M1.5 12.5c2-6 4-9 6.5-9s4.500 3 6.500 9M4.500 12.500c1.200-3.500 2.200-5.500 3.500-5.500s2.300 2 3.500 5.500', list: 'M5.500 4h8M5.500 8h8M5.500 12h8M2.500 4h.01M2.500 8h.01M2.500 12h.01', view: 'M1.500 8s2.500-4.500 6.500-4.500 6.500 4.500 6.500 4.500-2.500 4.500-6.500 4.500S1.500 8 1.500 8zM8 9.800a1.800 1.800 0 1 0 0-3.600 1.800 1.800 0 0 0 0 3.600z', out: 'M8 2v7.500M5 6.800 8 9.800l3-3M2.500 11v2.500h11V11', plus: 'M8 2.500v11M2.500 8h11', back: 'M10 3 5 8l5 5', eye: 'M1.500 8s2.500-4.500 6.500-4.500 6.500 4.500 6.500 4.500-2.500 4.500-6.500 4.500S1.500 8 1.500 8zM8 9.600a1.600 1.600 0 1 0 0-3.200 1.600 1.600 0 0 0 0 3.200z', off: 'M2 2l12 12M6 3.800A7 7 0 0 1 8 3.500c4 0 6.500 4.500 6.500 4.500a11 11 0 0 1-2 2.500M4 5a11 11 0 0 0-2.500 3S4 12.500 8 12.500a7 7 0 0 0 3-.7', edit: 'M3 13l.6-2.800L10.800 3l2.200 2.200-7.200 7.200zM9.300 4.500l2.200 2.200', drop: 'M8 2v7M5 6.500 8 9.500l3-3M2.500 13h11', copy: 'M5.500 5.500h8v8h-8zM10.500 5.500v-3h-8v8h3', bin: 'M3 4.500h10M6 4.500v-2h4v2M4.200 4.500l.6 9h6.400l.6-9M6.800 7v4M9.200 7v4', lock: 'M4 7.500h8v6H4zM5.500 7.500V5a2.500 2.500 0 0 1 5 0v2.500', open: 'M4 7.500h8v6H4zM5.500 7.500V5a2.500 2.500 0 0 1 4.800-1', door: 'M4 13.500v-11h8v11M2 13.500h12M9.800 8h.01', roof: 'M1.500 7.500 8 2.500l6.500 5M3.500 6.500v7h9v-7', blender: 'M2 9.500 8.500 4H5M8.500 4 13 8a3.500 3.500 0 1 1-6.500 2.500M10 9.500h.01', chat: 'M2.500 3h11v8H7l-3 2.500V11H2.500z', image: 'M2.500 3h11v10h-11zM2.500 11l3.500-3.500 3 3 2-2 2.500 2.500M10.300 5.900h.01', send: 'M8 13V3.500M4 7.200 8 3.200l4 4', stop: 'M4.500 4.500h7v7h-7z', dice: 'M3 3h10v10H3zM5.700 5.700h.01M10.300 10.300h.01M8 8h.01M10.300 5.700h.01M5.700 10.300h.01',
  draw: 'M1.500 12.500c3 0 3.500-7 6.500-7s3.500 7 6.500 7M8 1.500v2', smooth: 'M1.500 9.500c2-3 4.300-3 6.500 0s4.500 3 6.500 0M1.500 5.500c2-1.500 4.300-1.500 6.500 0s4.500 1.500 6.500 0', flatten: 'M1.500 11.500h13M4 8.500V4.500M12 8.500V4.500M2.500 7 4 8.500 5.500 7M10.500 7 12 8.500 13.500 7', grab: 'M8 2.500v11M5.500 5 8 2.500 10.500 5M5.500 11 8 13.500l2.500-2.500', noise: 'M1.500 9l2-3 2 5 2-7 2 8 2-5 1.500 3 1.500-2', path: 'M3 13.500C3 8 13 9 13 2.500M6.500 13.500C6.500 10 9 9.500 11 8', paint: 'M9.500 9.500 13.500 3 7.500 7.500M7.500 7.500c-3 0-2 3.500-5 4.500 3 1.500 7 .5 7-2.500z' };
export const icon = (n) => { const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); s.setAttribute('viewBox', '0 0 16 16'); s.setAttribute('class', 'i'); s.innerHTML = `<path d="${P[n]}"/>`; return s; };
for (const [id, n] of Object.entries({ 't-walk': 'walk', 't-snap': 'magnet', 't-grid': 'grid', 't-lines': 'lines', 't-out': 'roof', 't-streets': 'street', 't-list': 'list', 'menu-view': 'view', godot: 'out', 'ask-toggle': 'chat', 'ask-image': 'image', 'ask-send': 'send', 'ask-stop': 'stop' })) $(`#${id}`).append(icon(n));
const act = (n, title, run) => h('button', { class: 'icon', title, onclick: run }, icon(n));
const row = (name, el) => h('div', { class: 'f' }, h('span', { title: name }, name), el);
const vec3 = (name, v, set, o) => [h('span', {}, name), ...[0, 1, 2].map((i) => num(v[i], (n) => set(i, n), { ...o, live: o.live && ((n) => o.live(i, n)) }))];
const table = (...rows) => h('div', { class: 'xyz' }, h('span'), h('b', { class: 'x' }, 'X'), h('b', { class: 'y' }, 'Y'), h('b', { class: 'z' }, 'Z'), ...rows.flat());
function range(name, value, min, max, step, set, live) { const n = num(value, (v) => set(Math.min(max, Math.max(min, v))), { step }), fill = () => r.style.setProperty('--p', `${((r.value - min) / (max - min)) * 100}%`), r = h('input', { type: 'range', min, max, step, value, ariaLabel: name, oninput: () => { n.value = String(+(+r.value).toFixed(3)); fill(); live?.(+r.value); }, onchange: () => set(+r.value) }); r.value = value; fill(); return row(name, h('div', { class: 'range' }, r, n)); }
const text = (value, set, o = {}) => h('input', { value, ...o, onkeydown: (e) => { e.stopPropagation(); if (e.key === 'Enter') e.target.blur(); }, onchange: (e) => set(e.target.value.trim()) });
const check = (name, on, set) => row(name, h('input', { type: 'checkbox', checked: on, ariaLabel: name, onchange: (e) => set(e.target.checked) }));
const select = (value, list, set) => h('select', { onchange: (e) => set(e.target.value) }, ...list.map(([v, l]) => h('option', { value: v, selected: v === value }, l)));
const color = (value, on) => h('input', { type: 'color', value, ...on });
const opened = { random: true }; const fold = (key, title, ...kids) => h('details', { open: !!opened[key], ontoggle: (e) => { opened[key] = e.currentTarget.open; } }, h('summary', {}, title), ...kids);

// ---------------------------------------------------------------- tabs: the town and the interiors

/** A small form. fields: [name, label, value, 'text' | 'number'] */
export function form(title, fields, button, run) {
  const p = $('#popup'), at = {}, send = () => { const v = Object.fromEntries(fields.map(([k, , , t]) => [k, t === 'number' ? +at[k].value.replace(',', '.') : at[k].value.trim()])); closeMenu(); run(v); };
  menuKeys = (e) => { if (e.key === 'Escape') { closeMenu(); return true; } if (e.key === 'Enter') { send(); return true; } return false; };
  p.replaceChildren(h('div', { class: 'form' }, h('div', { class: 'title' }, title), ...fields.map(([k, l, v, t]) => { at[k] = t === 'asset' ? select(v, [['', 'Empty'], ...[...assets.values()].filter((a) => /^(rooms?|interiors?)$/i.test(a.category)).map((a) => [a.id, a.label])], () => {}) : h('input', { value: v, ariaLabel: l }); return row(l, at[k]); }), h('button', { class: 'btn main', onclick: send }, button)));
  p.hidden = false; const b = $('#places').getBoundingClientRect(); p.style.left = `${b.left}px`; p.style.top = `${b.bottom + 8}px`; const f = at[fields[0][0]]; f.focus(); f.select?.();
}
let shownPlaces = '';
function drawPlaces(asset) {
  const box = $('#places'); box.hidden = asset; const key = JSON.stringify([state.mapId, state.maps]); if (key === shownPlaces) return; shownPlaces = key;
  box.replaceChildren(...state.maps.map((m) => h('button', { role: 'tab', class: m.id === state.mapId ? 'on' : '', ariaSelected: String(m.id === state.mapId), title: m.kind === 'town' ? m.label : `${m.label} (right click: name, size, delete)`, onclick: () => actions.openPlace(m.id), oncontextmenu: (e) => { e.preventDefault(); if (m.kind !== 'town') actions.placeMenu(m, e); } }, m.label)), h('button', { class: 'icon', title: 'New interior', ariaLabel: 'New interior', onclick: () => actions.newPlace() }, icon('plus')));
  box.querySelector('.on')?.scrollIntoView({ block: 'nearest', inline: 'nearest' });
}

// ---------------------------------------------------------------- list of objects

let filter = '', listOpen = false; const busyTyping = () => $('#side').contains(document.activeElement) && document.activeElement.matches('input:not([type=range]):not([type=checkbox]):not([type=color]),select');
export const toggleList = () => { listOpen = !listOpen; D.refresh(); };
function outliner(ctx) {
  const box = $('#list'); box.hidden = !listOpen || state.mode === 'terrain'; $('#t-list').classList.toggle('on', listOpen); if (box.hidden) return;
  if (!box.firstChild) box.append(h('input', { placeholder: 'Find', oninput: (e) => { filter = e.target.value.toLowerCase(); D.refresh(); }, onkeydown: (e) => { e.stopPropagation(); if (e.key === 'Escape') e.target.blur(); } }), h('div', { class: 'rows' }));
  const ids = ctx.ids(), rows = box.lastChild, y = rows.scrollTop;
  rows.replaceChildren(...ids.filter((id) => !filter || ctx.name(id).toLowerCase().includes(filter)).map((id) => { const name = ctx.name(id), off = ctx.isHidden(id); return h('div', { class: `row${ctx.sel.has(id) ? ' sel' : ''}${ctx.active === id && ctx.sel.has(id) ? ' active' : ''}${off ? ' off' : ''}`, onclick: (e) => { if (e.shiftKey && ctx.active != null) { const a = ids.indexOf(ctx.active), b = ids.indexOf(id); ids.slice(Math.min(a, b), Math.max(a, b) + 1).forEach((i) => ctx.sel.add(i)); } else if (e.ctrlKey || e.metaKey) ctx.sel.has(id) ? ctx.sel.delete(id) : ctx.sel.add(id); else { ctx.sel.clear(); ctx.sel.add(id); } ctx.active = id; D.refresh(); }, ondblclick: () => actions.frame() }, h('span', { title: name }, name), ctx === mapCtx && h('button', { class: D.byId(id)?.locked ? 'keep' : '', title: D.byId(id)?.locked ? 'Unlock' : 'Lock: a click does not select it', onclick: (e) => { e.stopPropagation(); mapCtx.lock([id], !D.byId(id).locked); } }, icon(D.byId(id)?.locked ? 'lock' : 'open')), h('button', { onclick: (e) => { e.stopPropagation(); ctx.hide([id], !off); }, title: off ? 'Show' : 'Hide' }, icon(off ? 'off' : 'eye'))); })); rows.scrollTop = y;
}
export function renameDialog(id) { const ctx = state.ctx, f = h('input', { value: ctx.name(id) }), p = $('#popup'); menuKeys = null; p.replaceChildren(f); p.hidden = false; p.style.left = `${innerWidth / 2 - 100}px`; p.style.top = '30vh'; f.focus(); f.select(); f.onkeydown = (e) => { e.stopPropagation(); if (e.key === 'Enter' && f.value.trim()) { closeMenu(); ctx.rename(id, f.value.trim()); } if (e.key === 'Escape') closeMenu(); }; }

// ---------------------------------------------------------------- properties: only what the selection needs

const liveSet = (key) => (i, v) => { const o = D.byId(mapCtx.active), n = mapCtx.node(o.id), c = structuredClone(o); c[key][i] = v; D.place(n, c); V.shadows(); };
const dims = (box) => (box.isEmpty() ? '' : `${box.getSize(new THREE.Vector3()).toArray().map((v) => v.toFixed(2)).join(' × ')} m`);
function objectPanel() {
  const o = D.byId(mapCtx.active); if (!o || !mapCtx.sel.has(o.id)) return [];
  const set = (name, run) => D.change(name, () => run(o)), at = (key) => (i, v) => set('Change value', () => { o[key][i] = r3(v); }), more = mapCtx.sel.size - 1;
  const swap = [...assets.values()].sort((a, b) => a.label.localeCompare(b.label)).map((a) => [a.id, a.label]); if (o.kind === 'block') swap.unshift(['', 'Replace with an asset…']); else if (o.kind === 'asset' && !assets.has(o.asset)) swap.unshift([o.asset, `${o.asset} (missing)`]);
  return [text(o.name, (v) => v && mapCtx.rename(o.id, v), { class: 'title', ariaLabel: 'Name' }),
    table(vec3('Location', o.position, at('position'), { step: 0.1, digits: 2, live: liveSet('position') }), vec3('Rotation', o.rotation, at('rotation'), { step: 1, digits: 1, live: liveSet('rotation') }), vec3('Scale', o.scale, at('scale'), { step: 0.02, digits: 2, live: liveSet('scale') }), o.kind === 'block' ? vec3('Size', o.size, (i, v) => set('Size', () => { o.size[i] = Math.max(0.01, r3(v)); }), { step: 0.1, digits: 2 }) : []),
    o.kind === 'block' && h('div', { class: 'row2' }, select(o.shape || 'box', [['box', 'Box'], ['cylinder', 'Cylinder'], ['roof', 'Roof']], (v) => set('Shape', () => { o.shape = v; })), color(o.color, { title: 'Colour', onchange: (e) => set('Colour', () => { o.color = e.target.value; }) })),
    o.marker === 'street' && select(o.type, Object.entries(STREET_TYPES).map(([k, t]) => [k, t.label]), (v) => D.setStreet(o, 'type', v)), o.marker === 'street' && !STREET_TYPES[o.type]?.area && row('Width', num(o.width || STREET_TYPES[o.type].width, (v) => D.setStreet(o, 'width', Math.min(20, Math.max(0.4, r3(v)))), { step: 0.1 })), o.marker === 'street' && o.type === 'road' && row('Pavement', num(o.side ?? 1.6, (v) => D.setStreet(o, 'side', Math.min(8, Math.max(0, r3(v)))), { step: 0.1 })),
    o.kind === 'marker' && o.marker !== 'street' && select(o.marker, Object.entries(D.MARKERS).filter(([k]) => k !== 'street').map(([k, [l]]) => [k, l]), (v) => set('Marker', () => { o.marker = v; })),
    o.marker === 'door' && select(o.to || '', [['', 'Goes to…'], ...state.maps.filter((m) => m.id !== state.mapId || o.to === m.id || state.map.objects.some((q) => q.marker === 'door' && q !== o)).map((m) => [m.id, m.id === state.mapId ? 'Goes to: a door in this place' : `Goes to: ${m.label}`])], (v) => set('Door', () => { if (v) o.to = v; else delete o.to; delete o.at; })),
    o.marker === 'door' && o.to === state.mapId && select(o.at || '', [['', 'Which door…'], ...state.map.objects.filter((q) => q.marker === 'door' && q !== o).map((q) => [q.name, q.name])], (v) => set('Door', () => { if (v) o.at = v; else delete o.at; })),
    o.kind !== 'marker' && select(o.asset || '', swap, (v) => v && set('Replace asset', () => { if (o.kind === 'block') { o.kind = 'asset'; delete o.size; delete o.shape; delete o.color; o.scale = [1, 1, 1]; } o.asset = v; })),
    h('div', { class: 'note' }, more ? `and ${more} more` : dims(V.boxOf(mapCtx.node(o.id)))),
    h('div', { class: 'acts' }, o.to && o.to !== state.mapId && act('door', 'Open this place', () => actions.openPlace(o.to)), o.kind === 'asset' && assets.get(o.asset)?.proto && act('edit', 'Edit asset (Tab)', () => actions.editAsset(o.asset)), act('drop', 'Put on the ground', () => actions.drop()), act('copy', 'Duplicate (Shift+D)', () => actions.duplicate()), act('eye', 'Hide (H)', () => mapCtx.hide([...mapCtx.sel], true)), act(o.locked ? 'lock' : 'open', o.locked ? 'Unlock' : 'Lock: a click does not select it', () => mapCtx.lock([...mapCtx.sel], !o.locked)), act('bin', 'Delete (X)', () => actions.remove(true)))].filter(Boolean);
}
function assetPanel() {
  const c = A.assetCtx, i = c.active, sel = i !== null && c.sel.has(i), on = sel ? A.materialsOf(i) : new Set(), all = A.materialList(), list = on.size ? all.filter((m) => on.has(m.i)) : all, uses = state.map.objects.filter((o) => o.asset === A.edit.id).length;
  return [sel && text(c.name(i), (v) => v && c.rename(i, v), { class: 'title', ariaLabel: 'Part name' }),
    h('div', {}, ...list.map((m) => { const r = row(m.name.replace(/^MAT?_/i, '').replaceAll('_', ' '), color(m.color, { title: m.textured ? 'Multiplies the texture' : 'Colour', oninput: (e) => A.setMaterial(m.i, 'color', e.target.value), onchange: (e) => A.setMaterial(m.i, 'color', e.target.value, true) })); r.classList.add('mat'); return r; })),
    on.size === 1 && range('Roughness', list[0].roughness, 0, 1, 0.01, (v) => A.setMaterial(list[0].i, 'roughness', v, true), (v) => A.setMaterial(list[0].i, 'roughness', v)),
    check('Collision', A.edit.collision, (v) => A.showCollision(v)),
    h('div', { class: 'note' }, `${sel && c.node(i) ? dims(V.boxOf(c.node(i))) : dims(V.boxOf(V.assetRoot))}, ${uses} in this map`),
    h('div', { class: 'acts' }, act('blender', 'Open in Blender', () => actions.blender()), sel && act('copy', 'Duplicate part (Shift+D)', () => actions.duplicate()), sel && act('eye', 'Hide part (H)', () => c.hide([...c.sel], true)), sel && act('bin', 'Delete part (X)', () => actions.remove(true)))].filter(Boolean);
}
let sizeForm = null;
function terrainPanel() {
  const k = T.tool.kind, t = state.terrain, G = T.gen, again = () => D.refresh(), w = state.map.water;
  const p = (name, key, min, max, step) => range(name, G[key], min, max, step, (v) => { G[key] = v; T.canTune() ? T.makeGround() : D.refresh(); }, (v) => { G[key] = v; if (T.canTune()) preview(); });
  if (!sizeForm || sizeForm.of !== t) sizeForm = { w: t.width, d: t.depth, c: t.cell, of: t };
  const swatches = h('div', { class: 'dots' }, t.base && h('button', { class: `orig${T.tool.ground === 255 ? ' on' : ''}`, title: 'Original ground', onclick: () => { T.tool.ground = 255; again(); } }), ...GROUND.map((g, i) => h('button', { class: T.tool.ground === i ? 'on' : '', title: g.label, ariaLabel: g.label, style: `background:${g.color}`, onclick: () => { T.tool.ground = i; again(); } })));
  const [lo, hi] = t.range(), tri = Math.round(sizeForm.w / sizeForm.c) * Math.round(sizeForm.d / sizeForm.c) * 2, sized = sizeForm.w !== t.width || sizeForm.d !== t.depth || sizeForm.c !== t.cell;
  return [h('div', {}, k === 'path' ? range('Width', T.tool.width, 0.5, 20, 0.5, (v) => { T.tool.width = v; again(); }) : range('Size', T.tool.radius, 0.5, 50, 0.5, (v) => { T.tool.radius = v; again(); }),
      k === 'path' && range('Soft edge', T.tool.soft, 0, 15, 0.5, (v) => { T.tool.soft = v; again(); }), !['path', 'paint', 'grab'].includes(k) && range('Strength', T.tool.strength, 0.02, 1, 0.01, (v) => { T.tool.strength = v; again(); }),
      k === 'path' && check('Level', T.tool.level, (v) => { T.tool.level = v; }), k === 'path' && check('Paint', T.tool.paintPath, (v) => { T.tool.paintPath = v; again(); })),
    (k === 'paint' || (k === 'path' && T.tool.paintPath)) && swatches, k === 'path' && T.path.points.length > 1 && h('div', { class: 'row2' }, h('button', { class: 'btn main', onclick: T.finishPath }, 'Make path'), h('button', { class: 'btn', onclick: T.cancelPath }, 'Cancel')),
    fold('random', 'Random', h('div', { class: 'row2' }, select(G.shape, Object.entries(SHAPES).map(([id, s]) => [id, s.label]), (v) => { const { label, ...o } = SHAPES[v]; Object.assign(G, o, { shape: v }); T.canTune() ? T.makeGround() : again(); }), h('button', { class: 'btn main', style: 'flex:none', onclick: () => { if (T.canTune()) G.seed = 1 + Math.floor(Math.random() * 9999); T.makeGround(); } }, T.canTune() ? 'Next' : 'Make')),
      p('Height', 'height', 0, 60, 0.5), p('Hill size', 'size', 8, 150, 1), p('Flat centre', 'flat_centre', 0, 100, 1), p('Map edge', 'edge', -30, 60, 1), fold('more', 'More', p('Detail', 'detail', 0, 1, 0.05), p('Curves', 'curves', 0, 1, 0.05), p('River', 'river', 0, 40, 1), p('Steps', 'terraces', 0, 10, 0.5), p('Erosion', 'erosion', 0, 1, 0.05), row('Seed', num(G.seed, (v) => { G.seed = Math.max(0, Math.round(v)); T.canTune() ? T.makeGround() : again(); }, { step: 1, digits: 0 })))),
    fold('ground', 'Ground', check('Water', w.enabled, (v) => { D.change('Water', () => { w.enabled = v; }); V.updateWater(state.terrain, state.map.water); }), w.enabled && row('Level', num(w.level, (v) => { D.change('Water', () => { state.map.water.level = r3(v); }); V.updateWater(state.terrain, state.map.water); }, { step: 0.05, live: (v) => V.updateWater(state.terrain, { enabled: true, level: v }) })),
      row('Width', num(sizeForm.w, (v) => { sizeForm.w = Math.min(400, Math.max(10, v)); again(); }, { step: 1, digits: 0 })), row('Depth', num(sizeForm.d, (v) => { sizeForm.d = Math.min(400, Math.max(10, v)); again(); }, { step: 1, digits: 0 })), row('Point every', select(String(sizeForm.c), [['0.5', '0.5 m'], ['1', '1 m'], ['2', '2 m']], (v) => { sizeForm.c = +v; again(); })), row('Heights', h('span', { class: 'val' }, `${lo.toFixed(1)} to ${hi.toFixed(1)} m`)), row('Triangles', h('span', { class: 'val' }, tri.toLocaleString('en'))),
      sized && h('button', { class: 'btn main', disabled: tri > 640000, onclick: () => T.resizeGround(sizeForm.w, sizeForm.d, sizeForm.c) }, tri > 640000 ? 'Too many triangles' : 'Change size'), h('div', { class: 'row2' }, h('button', { class: 'btn', title: 'Grass on level ground, rock on steep ground', onclick: T.paintAll }, 'Paint by slope'), h('button', { class: 'btn', onclick: T.flatAll }, 'Make flat')))].filter(Boolean);
}
let previewBusy = false; const preview = () => { if (previewBusy) return; previewBusy = true; requestAnimationFrame(() => { previewBusy = false; T.makeGround(); }); };

// ---------------------------------------------------------------- asset library

const store = (k, v) => { try { if (v === undefined) return localStorage.getItem(k); localStorage.setItem(k, v); } catch { return null; } };
let shelfOpen = store('dock') !== '0', dockWidth = Math.min(520, Math.max(200, +store('dock_width') || 280)), find = ''; const openGroups = new Set((store('dock_groups') ?? 'Buildings').split('|').filter(Boolean)), cards = new Map();
const SHAPES3 = [['box', [4, 4, 3], 'Box'], ['cylinder', [2, 2, 3], 'Cylinder'], ['roof', [5, 5, 2], 'Roof']];
export const toggleShelf = (on = !shelfOpen) => { shelfOpen = on; store('dock', on ? '1' : '0'); dock(); if (on) drawShelf(); D.refresh(); };
/** The panel is part of the window: the 3D view becomes smaller, and nothing is behind the panel. */
function dock() { const on = shelfOpen && state.mode === 'object' && !$('#hud').hidden; $('#shelf').hidden = !on; $('#dock-show').hidden = on || state.mode !== 'object' || $('#hud').hidden; const w = on ? `${dockWidth}px` : '0px', root = document.documentElement.style; if (root.getPropertyValue('--dock') !== w) root.setProperty('--dock', w); }
const see = new IntersectionObserver((l) => l.forEach((e) => { if (e.isIntersecting) { see.unobserve(e.target); e.target.draw(); } }), { root: null, rootMargin: '150px' });
/** One asset in the panel. It keeps its picture until the file changes. */
function card(a) {
  const old = cards.get(a.key); if (old?.sign === a.sign) return old.el;
  const c = h('canvas', { width: 4, height: 3 }), b = h('button', { title: a.label }, c, h('span', {}, a.label)); c.draw = async () => { if (a.dot) { c.width = 144; c.height = 108; const g = c.getContext('2d'); g.fillStyle = a.dot; g.beginPath(); g.arc(72, 54, 15, 0, 7); g.fill(); } else { const p = await a.proto(); if (p) V.drawThumb(p, c); } }; see.observe(c);
  b.onpointerdown = (e) => { if (e.button) return; e.preventDefault(); document.activeElement?.blur?.(); actions.place(a.begin, e); }; b.oncontextmenu = (e) => { e.preventDefault(); const id = a.begin.asset; if (id) menu([{ label: 'Edit asset', run: () => actions.editAsset(id) }, { label: 'Open in Blender', run: () => actions.blender(id) }, { label: 'Select all in this map', run: () => { mapCtx.sel = new Set(state.map.objects.filter((o) => o.asset === id).map((o) => o.id)); mapCtx.active = [...mapCtx.sel][0] ?? null; D.refresh(); } }], e.clientX, e.clientY); };
  cards.set(a.key, { sign: a.sign, el: b }); return b;
}
export function drawShelf() {
  if (!shelfOpen) return; const s = $('#shelf'), list = [...assets.values()].filter((a) => !a.error).map((a) => ({ key: a.id, sign: `${a.rev}|${a.label}`, label: a.label, cat: a.category, places: ` ${a.tags || ''} `, words: `${a.label} ${a.id} ${a.category} ${a.tags || ''}`.toLowerCase(), begin: { kind: 'asset', asset: a.id }, proto: async () => (await D.need(a.id))?.proto }));
  for (const [shape, size, name] of SHAPES3) list.push({ key: `*${shape}`, sign: '', label: name, cat: 'Shapes', begin: { kind: 'block', shape, size, color: '#9aa7b0', name }, proto: () => { const m = new THREE.Mesh(D.SHAPE[shape], new THREE.MeshLambertMaterial({ color: '#9aa7b0' })); m.scale.set(...size); const g = new THREE.Group(); g.add(m); return g; } });
  for (const [k, [l]] of Object.entries(D.MARKERS)) if (k !== 'street') list.push({ key: `*${k}`, sign: '', label: l, cat: 'Markers', begin: { kind: 'marker', marker: k }, dot: D.MARKERS[k][1] });
  if (!s.firstChild) {
    const edge = h('div', { class: 'edge', title: 'Drag to change the width', onpointerdown: (e) => { edge.setPointerCapture(e.pointerId); edge.onpointermove = (m) => { dockWidth = Math.min(520, Math.max(200, m.clientX)); dock(); }; }, onpointerup: () => { edge.onpointermove = null; store('dock_width', dockWidth); } });
    s.append(h('div', { class: 'head' }, h('b', {}, 'Assets'), h('button', { id: 'dock-hide', class: 'icon', title: 'Hide (T)', ariaLabel: 'Hide the assets', onclick: () => toggleShelf(false) }, icon('back'))), h('input', { class: 'find', placeholder: 'Find an asset', ariaLabel: 'Find an asset', oninput: (e) => { find = e.target.value.trim().toLowerCase(); drawShelf(); }, onkeydown: (e) => { e.stopPropagation(); if (e.key === 'Escape') { e.target.value = find = ''; e.target.blur(); drawShelf(); } } }), h('div', { class: 'groups' }), edge);
  }
  const box = s.querySelector('.groups'), y = box.scrollTop, by = (a, b) => a.label.localeCompare(b.label, 'en', { numeric: true }), hit = list.filter((a) => find.split(/\s+/).every((w) => (a.words || a.label.toLowerCase()).includes(w))).sort(by), last = ['Shapes', 'Markers'], cats = [...new Set(hit.map((a) => a.cat))].sort((a, b) => last.indexOf(a) - last.indexOf(b) || a.localeCompare(b));
  box.replaceChildren(...cats.map((c) => { const mine = hit.filter((a) => a.cat === c), g = h('div', { class: 'grid' }), fill = () => { if (!g.firstChild) g.append(...mine.map(card)); }, on = !!find || openGroups.has(c); if (on) fill(); return h('details', { open: on, ontoggle: (e) => { if (e.currentTarget.open) fill(); if (find) return; e.currentTarget.open ? openGroups.add(c) : openGroups.delete(c); store('dock_groups', [...openGroups].join('|')); } }, h('summary', {}, c, h('i', {}, String(mine.length))), g); }), ...(hit.length ? [] : [h('div', { class: 'none' }, 'No asset has this name.')])); box.scrollTop = y;
}

// ---------------------------------------------------------------- everything on the screen follows the data

export const actions = {}; let planned = false, sideOff = false; export const toggleSide = () => { sideOff = !sideOff; D.refresh(); }; export const toggleHud = () => { $('#hud').hidden = !$('#hud').hidden; dock(); }; let tipText = ''; export const tip = (t) => { tipText = t; D.refresh(); };
const KEYS = { op: 'X Y Z axis   Shift+X Y Z plane   C free   Middle mouse picks the axis   Number, Tab next   Ctrl steps   Shift slow   Shift+Tab snap', path: 'Click to add points   Enter make   Esc cancel' };
function paint() {
  planned = false; const ctx = state.ctx, moving = !!op || !!T.stroke || !!T.adjust, n = ctx.sel.size, on = ctx.active !== null && ctx.sel.has(ctx.active), name = on ? ctx.name(ctx.active) : '', ob = state.mode === 'object' && on ? D.byId(ctx.active) : null;
  V.outline.selected = state.mode === 'terrain' ? [] : [...ctx.sel].filter((i) => i !== ctx.active).map((i) => ctx.node(i)).filter((o) => o?.visible); const act_ = state.mode !== 'terrain' && on ? ctx.node(ctx.active) : null; V.outline.active = act_?.visible ? act_ : null; if (V.outline.active) V.outline.selected.push(act_); V.invalidate();
  const adj = T.adjust && { radius: 'Size', width: 'Width', strength: 'Strength' }[T.adjust.what], head = op ? op.text : adj ? `${adj} ${T.tool[T.adjust.what].toFixed(2)}` : T.stroke?.text || '', sub = op ? KEYS.op : state.mode === 'terrain' && T.tool.kind === 'path' && !T.stroke ? KEYS.path : tipText;
  $('#hint-top').replaceChildren(head, sub ? h('small', {}, sub) : '');
  $('#save-state').textContent = state.saving || state.dirtyMap || state.dirtyGround || A.edit.dirty ? 'Unsaved' : '';
  if (moving) return;
  const asset = state.mode === 'asset'; document.querySelectorAll('.modes button').forEach((b) => { b.classList.toggle('on', b.dataset.mode === state.mode); b.setAttribute('aria-selected', b.dataset.mode === state.mode); }); $('.modes').hidden = asset; const back = $('#back'); back.hidden = !asset; back.replaceChildren(icon('back'), D.placeInfo(state.mapId)?.label || 'Map'); drawPlaces(asset); $('.modes').hidden = asset || D.inside(); $('#t-lines').hidden = D.inside(); $('#t-streets').hidden = D.inside() || state.mode !== 'object'; $('#t-streets').classList.toggle('on', state.streets); $('#t-out').hidden = !D.inside() || asset; $('#t-out').classList.toggle('on', state.exterior);
  $('#asset-name').textContent = asset ? assets.get(A.edit.id)?.label || '' : ''; $('#t-snap').classList.toggle('on', state.snap); $('#t-grid').classList.toggle('on', V.groundUniforms.uGrid.value > 0); $('#t-lines').classList.toggle('on', V.groundUniforms.uLines.value > 0);
  $('#ask-target').textContent = asset ? assets.get(A.edit.id)?.label || '' : state.mode === 'terrain' ? 'Ground' : n > 1 ? `${n} objects` : name; $('#ask-text').placeholder = document.activeElement !== $('#ask-text') ? 'Ask Claude' : asset || ob?.kind === 'asset' ? 'What to change in this asset' : state.mode === 'terrain' ? 'What to change in the ground' : ob?.kind === 'block' ? 'Which asset to make from this block' : 'Which asset to make, or what to change';
  $('#tools').replaceChildren(...(state.mode === 'terrain' ? T.BRUSHES.map((b) => h('button', { class: `icon${T.tool.kind === b.id ? ' on' : ''}`, title: `${b.label} (${b.key}). ${b.help}`, ariaLabel: b.label, onclick: () => actions.brush(b.id) }, icon(b.id))) : []));
  dock(); if (shelfOpen && !$('#shelf').firstChild && assets.size) drawShelf(); outliner(ctx);
  const s = $('#side'); if (sideOff) return s.replaceChildren(); if (busyTyping()) return; if (s.contains(document.activeElement) && dragging) return; const y = s.scrollTop; s.replaceChildren(...(state.mode === 'terrain' ? terrainPanel() : asset ? assetPanel() : objectPanel())); s.scrollTop = y;
}
let dragging = false; $('#side').addEventListener('pointerdown', () => { dragging = true; }); addEventListener('pointerup', () => { if (dragging) { dragging = false; setTimeout(D.refresh); } }); $('#side').addEventListener('focusout', () => setTimeout(D.refresh)); $('#side').addEventListener('change', (e) => { if (e.target.matches('select')) e.target.blur(); });
D.onRefresh(() => { if (!planned) { planned = true; requestAnimationFrame(paint); } });

// ---------------------------------------------------------------- axes in the corner (click = view)

const NS = 'http://www.w3.org/2000/svg';
V.onDraw(() => {
  const q = V.camera().quaternion.clone().invert(), list = [['X', '#e8655f', 1, 0, 0, 'right'], ['Y', '#92c94f', 0, 1, 0, 'back'], ['Z', '#6aa6f0', 0, 0, 1, 'top'], ['', '#e8655f', -1, 0, 0, 'left'], ['', '#92c94f', 0, -1, 0, 'front'], ['', '#6aa6f0', 0, 0, -1, 'bottom']].map(([t, c, x, y, z, v]) => ({ t, c, v, p: new THREE.Vector3(x, y, z).applyQuaternion(q) })).sort((a, b) => a.p.z - b.p.z);
  $('#axes').replaceChildren(...list.map(({ t, c, v, p }) => { const g = document.createElementNS(NS, 'g'), x = p.x * 32, y = -p.y * 32; g.innerHTML = `${t ? `<line x2="${x}" y2="${y}" stroke="${c}" stroke-width="2.5"/>` : ''}<circle cx="${x}" cy="${y}" r="${t ? 9.5 : 7}" fill="${t ? c : `${c}55`}" stroke="${c}" stroke-width="1.5"/><text x="${x}" y="${y}">${t}</text>`; g.onpointerdown = (e) => { e.stopPropagation(); V.viewAxis(v); D.refresh(); }; return g; }));
});
export function keyHelp() {
  const rows = [['View', ''], ['Middle mouse, or Alt + left mouse', 'Orbit'], ['Shift + middle mouse', 'Pan'], ['Wheel, or Ctrl + middle mouse', 'Zoom'], ['1 / 3 / 7 (Ctrl: opposite side)', 'Front / right / top'], ['5', 'Perspective or orthographic'], ['0', 'Game camera'], ['2 4 6 8', 'Orbit in steps'], ['. (numpad), Home', 'Frame selected, frame all'], ['/', 'Show only the selection'], ['N', 'Properties'], ['T', 'Assets'], ['Ctrl+Space', 'Hide all controls'], ['` (key above Tab)', 'View menu'], ['Shift + `', 'Walk in the map'], ['Map and Asset', ''], ['Click, Shift + click', 'Select, add. Click again: the object behind'], ['Drag, B, C', 'Box, box, circle'], ['Ctrl + right mouse drag', 'Lasso (Shift: deselect)'], ['Shift+L', 'Select similar'], ['A, Alt+A, Ctrl+I', 'All, none, invert'], ['G, R, S', 'Move, rotate, scale'], ['then X, Y, Z (press again: local)', 'Lock to an axis'], ['then Shift + X, Y, Z', 'Lock to a plane'], ['then middle mouse, C', 'Pick the axis with the mouse, no lock'], ['then a number, Tab, -, /', 'Exact value, next axis, minus, 1/x'], ['Ctrl, Shift, Ctrl + Shift', 'Steps, slow, small steps'], ['R R', 'Trackball'], ['Shift+R', 'Repeat the last transform'], ['Shift+S', 'Snap and cursor menu'], [', (comma)', 'Orientation: global, local, view'], ['Alt + G, R, S', 'Clear location, rotation, scale'], ['Shift+D, Ctrl+C, Ctrl+V', 'Duplicate, copy, paste'], ['X, Delete', 'Delete'], ['H, Alt+H, Shift+H', 'Hide, show all, hide others'], ['Shift+A', 'Add'], ['Shift + right mouse, Shift+C', 'Set the 3D cursor, reset it'], ['Shift+Tab', 'Snap to surfaces, on or off'], ['. (main keys)', 'Pivot point'], ['F2', 'Rename'], ['Tab, Ctrl+Tab', 'Edit asset or ground, change mode'], ['Page Up, Page Down', 'Previous or next place'], ['Ctrl+Z, Ctrl+Shift+Z, Ctrl+S', 'Undo, redo, save'], ['Terrain', ''], ['X or V, S, Shift+T, G, N, P, B', 'Raise, smooth, flatten, grab, rough, path, paint'], ['F, Shift+F', 'Brush size, strength'], ['Ctrl, Shift with the brush', 'Opposite, smooth'], ['Claude', ''], ['Space', 'Write to Claude']];
  const p = $('#popup'); menuKeys = (e) => { if (['Escape', 'Enter', '?'].includes(e.key)) { closeMenu(); return true; } return false; }; p.replaceChildren(h('div', { class: 'keys' }, ...rows.flatMap(([a, b]) => (b ? [h('b', {}, a), h('span', {}, b)] : [h('h3', {}, a)])))); p.hidden = false; const r = p.getBoundingClientRect(); p.style.left = `${(innerWidth - r.width) / 2}px`; p.style.top = `${Math.max(8, (innerHeight - r.height) / 2)}px`;
}
