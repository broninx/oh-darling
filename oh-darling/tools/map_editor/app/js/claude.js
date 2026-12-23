// The conversation with Claude Code.
import { call } from './net.js';
import * as V from './view.js';
import * as D from './doc.js';
import * as A from './asset.js';
import { h } from './ui.js';
const $ = (s) => document.querySelector(s), { state, mapCtx } = D; let images = [];

const rich = (t) => t.split(/(\*\*[^*\n]+\*\*|`[^`\n]+`)/).map((p) => (p.startsWith('**') ? h('strong', {}, p.slice(2, -2)) : p.startsWith('`') && p.length > 2 ? h('code', {}, p.slice(1, -1)) : p.replace(/^#+ /gm, '')));
export function add(m) { const log = $('#talk-log'); if (m.role === 'end') return; const low = log.scrollHeight - log.scrollTop - log.clientHeight < 60; log.append(h('div', { class: m.role }, ...rich(m.text + (m.queued ? '\n(waits for the current work)' : '')))); if (low) log.scrollTop = log.scrollHeight; }
export function showTalk(on) { $('#talk').hidden = !on; if (on) $('#talk-log').scrollTop = 1e9; }
export function setBusy(b) { $('#ask').classList.toggle('busy', b); $('#ask-stop').hidden = !b; }
function context() {
  const pick = (o) => { const n = mapCtx.node(o.id); return { ...o, dimensions_m: n ? V.boxOf(n).getSize(n.position.clone()).toArray().map((v) => +v.toFixed(2)) : undefined }; }, sel = state.map.objects.filter((o) => mapCtx.sel.has(o.id));
  return { place: { id: state.mapId, label: D.placeInfo(state.mapId)?.label, file: state.mapId === 'town' ? 'data/maps/town_map.json' : `data/maps/interiors/${state.mapId}.json` }, mode: { object: 'map', terrain: 'terrain', asset: 'asset' }[state.mode], open_asset: state.mode === 'asset' ? A.edit.id : undefined, selected_parts: state.mode === 'asset' ? [...A.assetCtx.sel].map(A.assetCtx.name) : undefined, selected_objects: state.mode === 'object' ? sel.slice(0, 30).map(pick) : undefined, selected_count: state.mode === 'object' ? sel.length : undefined, cursor_3d: state.cursor.toArray().map(D.r3), ground: { width: state.terrain.width, depth: state.terrain.depth } };
}
async function submit(e) {
  e?.preventDefault(); const f = $('#ask-text'), text = f.value.trim(); if (!text) return;
  try { if (state.mode === 'asset') await A.saveAsset(); await D.save(); const view = V.picture(); await call('POST', 'claude', { text, context: context(), view, images }); f.value = ''; images = []; drawImages(); grow(); showTalk(true); } catch (err) { D.toast(err.message, true); }
}
const grow = () => { const f = $('#ask-text'); f.style.height = '28px'; f.style.height = `${Math.min(130, f.scrollHeight)}px`; $('#ask').classList.toggle('full', !!f.value || images.length > 0); };
const drawImages = () => $('#ask-images').replaceChildren(...images.map((u, i) => h('img', { src: u, alt: 'Reference picture', title: 'Click to remove', onclick: () => { images.splice(i, 1); drawImages(); } })));
function addFiles(files) { for (const f of files) if (/^image\/(png|jpeg|webp)$/.test(f.type)) { const r = new FileReader(); r.onload = () => { images.push(r.result); drawImages(); grow(); }; r.readAsDataURL(f); } }
export function focusAsk() { $('#ask-text').focus(); }
export function init(data) {
  data.log.forEach(add); setBusy(data.busy); if (data.busy) showTalk(true);
  $('#ask').onsubmit = submit; const f = $('#ask-text'); f.oninput = grow; f.onfocus = f.onblur = () => D.refresh(); f.onkeydown = (e) => { e.stopPropagation(); if (e.key === 'Enter' && !e.shiftKey && !e.isComposing) submit(e); if (e.key === 'Escape') { f.blur(); showTalk(false); } }; f.onpaste = (e) => { if (e.clipboardData.files.length) { e.preventDefault(); addFiles(e.clipboardData.files); } };
  $('#ask-toggle').onclick = () => showTalk($('#talk').hidden); $('#talk-close').onclick = () => showTalk(false); $('#ask-stop').onclick = () => call('POST', 'claude/stop').catch((e) => D.toast(e.message, true)); $('#talk-new').onclick = async () => { await call('POST', 'claude/new'); $('#talk-log').replaceChildren(); showTalk(false); };
  $('#ask-image').onclick = () => $('#ask-file').click(); $('#ask-file').onchange = (e) => { addFiles(e.target.files); e.target.value = ''; }; if (!data.programs.claude) $('#ask-text').title = 'Claude Code was not found on this computer.';
}
