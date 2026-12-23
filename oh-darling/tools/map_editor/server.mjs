#!/usr/bin/env node
// The local server of the map editor. It works only on this computer (127.0.0.1). No packages are necessary.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { spawn } from 'node:child_process';
import * as P from './lib/project.mjs';
import * as S from './lib/store.mjs';
import { Terrain } from './app/shared/terrain.js';

const TOKEN = crypto.randomBytes(18).toString('hex'); // only our own page can use the API
const APP = path.join(P.TOOL, 'app');
const TYPES = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.woff2': 'font/woff2', '.svg': 'image/svg+xml' };
const listeners = new Set();
const send = (event, data = {}) => { const text = `event: ${event}\ndata: ${JSON.stringify(data)}\n\n`; for (const r of listeners) r.write(text); };

// ------------------------------------------------------------ files

fs.mkdirSync(path.dirname(P.MAP_FILE), { recursive: true });
fs.mkdirSync(P.ASSETS, { recursive: true }); fs.mkdirSync(P.INTERIORS, { recursive: true });
if (!fs.existsSync(P.MAP_FILE)) S.saveMap(S.emptyMap());
if (!fs.existsSync(P.TERRAIN_FILE)) S.saveTerrain(new Terrain());
const allRevisions = () => Object.fromEntries(S.listMaps().map((m) => [m.id, S.mapRevisions(m.id)]));
const mapNews = () => send('map', { revisions: allRevisions(), maps: S.listMaps() });
let timers = {};
const later = (key, run) => { clearTimeout(timers[key]); timers[key] = setTimeout(run, 250); };
fs.watch(path.dirname(P.MAP_FILE), () => later('map', mapNews));
fs.watch(P.INTERIORS, () => later('map', mapNews));
fs.watch(P.ASSETS, { recursive: true }, (_, name) => { if (!name || /\.(glb|json)$/.test(name)) later('assets', () => send('assets')); });

function putMap(body) {
  const id = body.id || S.TOWN, now = S.mapRevisions(id);
  if (body.map && body.base.map !== now.map) return [409, { error: 'changed', revisions: now }];
  if (body.terrain && body.base.terrain !== now.terrain) return [409, { error: 'changed', revisions: now }];
  if (body.terrain && id === S.TOWN) { Terrain.fromJSON(body.terrain); S.saveTerrain(body.terrain); }
  if (body.map) S.saveMap(body.map, id); else if (body.terrain && id === S.TOWN) S.saveStreets();
  return [200, { revisions: S.mapRevisions(id) }];
}
function getMap(id) {
  const map = S.loadMap(id), terrain = (id === S.TOWN && P.readJson(P.TERRAIN_FILE, null)) || S.loadTerrain(id).toJSON();
  const { problems, changed } = S.checkMap(map, Terrain.fromJSON(terrain));
  if (changed) S.saveMap(map, id);
  return { id, map, terrain, problems, revisions: S.mapRevisions(id) };
}
function putAsset(id, data) {
  const file = S.assetFile(id, true);
  if (data.readUInt32LE(0) !== 0x46546c67) throw new Error('This is not a .glb file.');
  S.backup(file, id); P.writeFile(file, data);
}

// ------------------------------------------------------------ Claude Code

const claude = { child: null, session: null, queue: [], log: [] };
const say = (entry) => { claude.log.push(entry); if (claude.log.length > 400) claude.log.shift(); send('claude', entry); };
const status = () => send('claude_status', { busy: !!claude.child, queue: claude.queue.length });

function saveImage(url, name) {
  const m = /^data:image\/(png|jpeg|webp);base64,(.+)$/s.exec(url || ''); if (!m) return null;
  const dir = path.join(P.TOOL, '.refs'); fs.mkdirSync(dir, { recursive: true }); fs.writeFileSync(path.join(dir, '.gdignore'), '');
  const file = path.join(dir, `${name}.${m[1] === 'jpeg' ? 'jpg' : m[1]}`); fs.writeFileSync(file, Buffer.from(m[2], 'base64')); return P.rel(file);
}
function makePrompt({ text, context = {}, view, images = [] }) {
  const lines = [text.trim(), '', '---', `This request comes from the map editor. The editor is open and shows your changes at once.`, `Before you work, read ${P.rel(P.TOOL)}/CLAUDE.md and obey it.`, `What the user sees now (JSON): ${JSON.stringify(context)}`];
  const picture = saveImage(view, 'view'); if (picture) lines.push(`Picture of the editor view: ${picture}`);
  const refs = images.map((u, i) => saveImage(u, `ref_${Date.now()}_${i}`)).filter(Boolean);
  if (refs.length) lines.push(`Reference pictures from the user (look at them first): ${refs.join(', ')}`);
  return lines.join('\n');
}
function toolLabel(name, input = {}) {
  const file = input.file_path ? path.basename(input.file_path) : '';
  if (name === 'Bash') { const c = String(input.command || ''), t = /--tool[ =](\w+)/.exec(c); return input.description || (t ? `Blender: ${t[1]}` : c.slice(0, 90)); }
  return ({ Read: `Reads ${file}`, Write: `Writes ${file}`, Edit: `Changes ${file}`, Glob: 'Looks for files', Grep: 'Searches in files', Skill: `Uses the skill ${input.skill || ''}` })[name] || name;
}
function ask(body) {
  if (claude.child) { claude.queue.push(body); say({ role: 'user', text: body.text, queued: true }); return status(); }
  if (!body.said) say({ role: 'user', text: body.text });
  const exe = P.findClaude();
  if (!exe) return say({ role: 'error', text: 'Claude Code was not found on this computer. Install it, or write its path in config.local.json: {"claude_command": "..."}' });
  const settings = path.join(P.TOOL, '.claude_settings.run.json'); fs.writeFileSync(settings, P.readClaudeSettings());
  const list = ['-p', '--output-format', 'stream-json', '--verbose', '--permission-mode', 'acceptEdits', '--settings', settings];
  if (P.config.claude_model) list.push('--model', P.config.claude_model);
  if (claude.session) list.push('--resume', claude.session);
  const env = { ...process.env }; delete env.CLAUDECODE; delete env.CLAUDE_CODE_ENTRYPOINT; delete env.CLAUDE_CODE_SSE_PORT;
  const cmd = /\.(cmd|bat)$/i.test(exe), q = (s) => `"${s}"`; // Windows starts a .cmd file only through the shell
  const child = spawn(cmd ? q(exe) : exe, cmd ? list.map(q) : list, { cwd: P.ROOT, env, shell: cmd, windowsHide: true, detached: process.platform !== 'win32' });
  claude.child = child; status();
  let rest = '', errors = '', finished = false;
  child.stdin.on('error', () => {}); child.stdin.end(makePrompt(body));
  child.stderr.on('data', (d) => { errors = (errors + d).slice(-2000); });
  child.stdout.setEncoding('utf8');
  child.stdout.on('data', (d) => { rest += d; const parts = rest.split('\n'); rest = parts.pop(); parts.forEach(line); });
  function line(text) {
    let m; try { m = JSON.parse(text); } catch { return; }
    if (m.session_id) claude.session = m.session_id;
    if (m.type === 'assistant' && !m.parent_tool_use_id) for (const c of m.message?.content || []) {
      if (c.type === 'text' && c.text.trim()) say({ role: 'claude', text: c.text.trim() });
      if (c.type === 'tool_use') say({ role: 'tool', text: toolLabel(c.name, c.input) });
    }
    if (m.type === 'result') {
      finished = true;
      const denied = [...new Set((m.permission_denials || []).map((x) => toolLabel(x.tool_name, x.tool_input)))];
      if (denied.length) say({ role: 'error', text: `Claude was not permitted to do this: ${denied.join('; ')}. You can add a rule in claude_settings.json.` });
      if (m.is_error && m.result !== claude.log.at(-1)?.text) say({ role: 'error', text: String(m.result || m.subtype || 'Claude stopped with an error.') });
    }
  }
  child.on('error', (e) => { errors += e.message; end(1); });
  child.on('close', end);
  let ended = false;
  function end(code) {
    if (ended) return; ended = true; if (rest) line(rest);
    if (child.stopped) say({ role: 'error', text: 'Stopped.' });
    else if (!finished) { if (claude.session && /No conversation found/i.test(errors)) claude.session = null; say({ role: 'error', text: `Claude Code stopped (code ${code}). ${errors.trim()}` }); }
    claude.child = null; mapNews(); send('assets'); say({ role: 'end' });
    const next = claude.queue.shift(); if (next) ask({ ...next, said: true }); else status();
  }
}
function stopClaude() {
  claude.queue = []; const c = claude.child; if (!c) return status();
  c.stopped = true;
  if (process.platform === 'win32') spawn('taskkill', ['/pid', String(c.pid), '/T', '/F']); else { try { process.kill(-c.pid, 'SIGTERM'); } catch { c.kill(); } }
}

// ------------------------------------------------------------ Blender and Godot

function openInBlender(id) {
  const exe = P.findBlender(); if (!exe) throw new Error('Blender was not found. Write its path in config.local.json: {"blender_path": "..."}');
  const glb = S.assetFile(id), source = path.join(P.SOURCES, `${id}.blend`), at = (f) => { try { return fs.statSync(f).mtimeMs; } catch { return 0; } };
  const fresh = at(source) && at(source) >= at(glb) - 120000; // the .blend is the source only if the .glb was not changed later
  const list = fresh ? [source] : ['--python-expr', `import bpy; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; bpy.ops.import_scene.gltf(filepath=${JSON.stringify(glb)})`];
  spawn(exe, list, { detached: true, stdio: 'ignore' }).unref();
  return { source: fresh ? 'blend' : 'glb' };
}
let building = false;
function buildGodot(res) {
  if (building) return reply(res, 409, { error: 'The Godot build is already in progress.' });
  building = true; let out = '';
  const c = spawn(process.execPath, [path.join(P.TOOL, 'cli.mjs'), 'godot'], { cwd: P.ROOT });
  c.stdout.on('data', (d) => { out += d; }); c.stderr.on('data', (d) => { out += d; });
  c.on('close', (code) => { building = false; const lines = out.split('\n').filter((l) => /^MAP:/.test(l)).map((l) => l.slice(4).trim()); reply(res, 200, { ok: code === 0, lines: lines.length ? lines : out.trim().split('\n').slice(-6) }); });
}

// ------------------------------------------------------------ web server

const reply = (res, code, data) => { res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' }); res.end(JSON.stringify(data)); };
const read = (req) => new Promise((ok, bad) => { const parts = []; let n = 0; req.on('data', (d) => { n += d.length; if (n > 200e6) { bad(new Error('The file is too large.')); req.destroy(); } else parts.push(d); }); req.on('end', () => ok(Buffer.concat(parts))); req.on('error', bad); });
const json = async (req) => JSON.parse((await read(req)).toString('utf8') || '{}');

async function api(req, res, url) {
  const key = `${req.method} ${url.pathname}`;
  if (key === 'GET /api/events') { res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store', Connection: 'keep-alive' }); res.write(': ok\n\n'); listeners.add(res); req.on('close', () => listeners.delete(res)); return; }
  if (key === 'GET /api/start') return reply(res, 200, { ...getMap(S.TOWN), maps: S.listMaps(), assets: S.listAssets(), log: claude.log, busy: !!claude.child, project: path.basename(P.ROOT), godot_project: P.HAS_GODOT_PROJECT, programs: { claude: !!P.findClaude(), blender: !!P.findBlender(), godot: !!P.findGodot() } });
  if (key === 'GET /api/map') return reply(res, 200, getMap(url.searchParams.get('id') || S.TOWN));
  if (key === 'PUT /api/map') return reply(res, ...putMap(await json(req)));
  if (key === 'POST /api/interiors') { const id = S.addInterior(await json(req)); mapNews(); return reply(res, 200, { id, maps: S.listMaps() }); }
  const place = /^\/api\/interiors\/([a-z0-9_]+)$/.exec(url.pathname);
  if (place && req.method === 'PUT') { S.changeInterior(place[1], await json(req)); mapNews(); return reply(res, 200, { maps: S.listMaps() }); }
  if (place && req.method === 'DELETE') { S.removeInterior(place[1]); mapNews(); return reply(res, 200, { maps: S.listMaps() }); }
  if (key === 'GET /api/assets') return reply(res, 200, S.listAssets());
  if (key === 'POST /api/claude') { ask(await json(req)); return reply(res, 200, {}); }
  if (key === 'POST /api/claude/stop') { stopClaude(); return reply(res, 200, {}); }
  if (key === 'POST /api/claude/new') { claude.session = null; claude.log = []; return reply(res, 200, {}); }
  if (key === 'POST /api/godot') return buildGodot(res);
  const m = /^\/api\/assets\/([a-z0-9_]+)(\/blender)?$/.exec(url.pathname);
  if (m && req.method === 'GET') { res.writeHead(200, { 'Content-Type': 'model/gltf-binary', 'Cache-Control': 'no-store' }); return fs.createReadStream(S.assetFile(m[1])).on('error', () => res.destroy()).pipe(res); }
  if (m && !m[2] && req.method === 'PUT') { putAsset(m[1], await read(req)); return reply(res, 200, { rev: S.revision(S.assetFile(m[1])) }); }
  if (m && m[2] && req.method === 'POST') return reply(res, 200, openInBlender(m[1]));
  reply(res, 404, { error: 'This address does not exist.' });
}

const server = http.createServer(async (req, res) => {
  try {
    const port = server.address().port, hosts = [`127.0.0.1:${port}`, `localhost:${port}`];
    if (!hosts.includes(req.headers.host)) { res.writeHead(403); return res.end(); }
    const url = new URL(req.url, `http://${req.headers.host}`);
    if (url.pathname.startsWith('/api/')) {
      const origin = req.headers.origin;
      if ((req.headers['x-editor-token'] || url.searchParams.get('token')) !== TOKEN || (origin && !hosts.some((h) => origin === `http://${h}`))) return reply(res, 403, { error: 'Reload the page. The server started again.' });
      return await api(req, res, url);
    }
    const file = path.normalize(path.join(APP, url.pathname === '/' ? 'index.html' : decodeURIComponent(url.pathname)));
    if (!file.startsWith(APP + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) { res.writeHead(404); return res.end('Not found'); }
    let data = fs.readFileSync(file); if (file.endsWith('index.html')) data = data.toString().replace('__TOKEN__', TOKEN);
    res.writeHead(200, { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream', 'Cache-Control': 'no-cache', 'X-Frame-Options': 'DENY' }); res.end(data);
  } catch (e) { if (!res.headersSent) reply(res, 500, { error: e.message }); else res.destroy(); }
});
let port = Number(process.env.MAP_EDITOR_PORT || P.config.port), tries = 0;
server.on('error', (e) => { if (e.code === 'EADDRINUSE' && tries++ < 10) server.listen(++port, '127.0.0.1'); else { console.error(e.message); process.exit(1); } });
server.on('listening', () => {
  const address = `http://localhost:${port}`;
  console.log(`\n  Map editor: ${address}\n  Project:    ${P.ROOT}\n\n  Keep this window open. To stop the editor, press Ctrl+C.\n`);
  if (!process.argv.includes('--no-open')) { const [c, a] = process.platform === 'darwin' ? ['open', [address]] : process.platform === 'win32' ? ['cmd', ['/c', 'start', '', address]] : ['xdg-open', [address]]; spawn(c, a, { stdio: 'ignore', detached: true }).on('error', () => {}).unref(); }
});
server.listen(port, '127.0.0.1');
const quit = () => { stopClaude(); process.exit(0); }; process.on('SIGINT', quit); process.on('SIGTERM', quit);
