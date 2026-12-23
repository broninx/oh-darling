// Finds the game project, the settings and the programs (Claude Code, Blender, Godot).
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath } from 'node:url';

export const TOOL = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const WIN = process.platform === 'win32', MAC = process.platform === 'darwin';

function findRoot() {
  if (process.env.MAP_EDITOR_PROJECT) return path.resolve(process.env.MAP_EDITOR_PROJECT);
  for (let d = path.dirname(TOOL); ; d = path.dirname(d)) {
    if (fs.existsSync(path.join(d, 'project.godot'))) return d;
    if (path.dirname(d) === d) break;
  }
  const pack = path.resolve(TOOL, '../..'); // the package alone, before you copy it into the game project
  if (fs.existsSync(path.join(pack, 'data/maps')) && fs.existsSync(path.join(pack, 'art/models/map_assets'))) return pack;
  const alone = path.join(TOOL, 'workspace'); // no game project: the editor keeps its files here
  fs.mkdirSync(alone, { recursive: true });
  return alone;
}

export const ROOT = findRoot();
export const HAS_GODOT_PROJECT = fs.existsSync(path.join(ROOT, 'project.godot'));
export const config = {
  port: 5178, map: 'data/maps/town', interiors: 'data/maps/interiors', assets: 'art/models/map_assets', godot_output: 'scenes/world/town_map', godot_interiors: 'scenes/world/interiors',
  claude_command: '', claude_model: '', blender_path: '', godot_path: '',
  ...readJson(path.join(TOOL, 'config.json'), {}),
  ...readJson(path.join(TOOL, 'config.local.json'), {}), // for one computer only, not for Git
};
export const MAP_FILE = path.join(ROOT, config.map + '_map.json');
export const TERRAIN_FILE = path.join(ROOT, config.map + '_terrain.json');
export const STREETS_FILE = path.join(ROOT, path.dirname(config.assets), 'map_generated', 'town_streets.glb'); // made from the street points of the town map
export const INTERIORS = path.join(ROOT, config.interiors); // one file for each interior: ID.json
export const ASSETS = path.join(ROOT, config.assets);
export const SOURCES = path.join(TOOL, 'blender_src');
export const SKILLS = path.join(TOOL, '.skills');
export const rel = (p, from = ROOT) => (path.relative(from, p) || '.').split(path.sep).join('/');

export function readJson(file, fallback) {
  let text;
  try { text = fs.readFileSync(file, 'utf8'); } catch { return fallback; }
  try { return JSON.parse(text); } catch (e) { throw new Error(`${file} is not correct JSON: ${e.message}`); }
}
/** Writes to a temporary file first, so a crash cannot leave half a file. */
export function writeFile(file, data) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const temp = `${file}.${process.pid}.tmp`;
  fs.writeFileSync(temp, data);
  fs.renameSync(temp, file);
}

const home = os.homedir();
const exists = (p) => { try { return fs.statSync(p).isFile() && p; } catch { return null; } };
function inPath(names) {
  const dirs = (process.env.PATH || '').split(path.delimiter).concat(path.dirname(process.execPath), path.join(home, '.local/bin'), '/opt/homebrew/bin', '/usr/local/bin');
  for (const d of dirs) for (const n of names) { const p = d && exists(path.join(d, n)); if (p) return p; }
  return null;
}
function newestIn(folder, pattern, inner) {
  let list = [];
  try { list = fs.readdirSync(folder).filter((n) => pattern.test(n)); } catch { return null; }
  list.sort((a, b) => b.localeCompare(a, undefined, { numeric: true }));
  for (const n of list) { const p = exists(path.join(folder, n, inner)); if (p) return p; }
  return null;
}
export function findClaude() {
  return config.claude_command || inPath(WIN ? ['claude.exe', 'claude.cmd'] : ['claude']) || exists(path.join(home, '.claude/local/claude'))
    || (WIN && process.env.APPDATA && exists(path.join(process.env.APPDATA, 'npm/claude.cmd'))) || null;
}
export function findBlender() {
  return config.blender_path || process.env.BLENDER_EXE || inPath(WIN ? ['blender.exe'] : ['blender'])
    || (MAC && (newestIn('/Applications', /^Blender.*\.app$/, 'Contents/MacOS/Blender') || newestIn(path.join(home, 'Applications'), /^Blender.*\.app$/, 'Contents/MacOS/Blender')))
    || (WIN && newestIn(path.join(process.env.ProgramFiles || 'C:/Program Files', 'Blender Foundation'), /^Blender/, 'blender.exe')) || null;
}
export function findGodot() {
  return config.godot_path || process.env.GODOT || inPath(WIN ? ['godot.exe', 'godot4.exe'] : ['godot', 'godot4'])
    || (MAC && (newestIn('/Applications', /^Godot.*\.app$/i, 'Contents/MacOS/Godot') || newestIn(path.join(home, 'Applications'), /^Godot.*\.app$/i, 'Contents/MacOS/Godot'))) || null;
}
export const findPython = () => inPath(WIN ? ['python.exe', 'py.exe'] : ['python3', 'python']);

export function readClaudeSettings() { // the paths in the rules follow the real place of this folder
  return fs.readFileSync(path.join(TOOL, 'claude_settings.json'), 'utf8').replaceAll('tools/map_editor', rel(TOOL));
}
