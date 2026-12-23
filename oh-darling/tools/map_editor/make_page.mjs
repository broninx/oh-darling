#!/usr/bin/env node
// Makes a folder with the editor as a web page (for a published artifact). Use: node make_page.mjs OUT_FOLDER [THUMBNAIL.jpg]
import fs from 'node:fs'; import path from 'node:path'; import { gzipSync } from 'node:zlib';
import { TOOL } from './lib/project.mjs'; import * as S from './lib/store.mjs';
const out = path.resolve(process.argv[2] || 'map_editor_page'); fs.mkdirSync(path.join(out, 'data'), { recursive: true });
fs.cpSync(path.join(TOOL, 'app'), out, { recursive: true }); fs.copyFileSync(path.join(TOOL, 'demo/net.js'), path.join(out, 'js/net.js')); if (process.argv[3]) fs.copyFileSync(process.argv[3], path.join(out, 'thumb.jpg'));
fs.rmSync(path.join(out, '.gdignore'), { force: true }); const maps = {}; for (const m of S.listMaps()) maps[m.id] = { map: S.loadMap(m.id), ...(m.id === S.TOWN ? { terrain: S.loadTerrain().toJSON() } : {}) };
const assets = S.listAssets().map((a) => ({ ...a, size: S.describeAsset(a.id).size })), pack = {}, groups = {};
for (const a of assets) { const c = `models_${String(a.category).toLowerCase().replace(/[^a-z0-9]+/g, '_')}`; pack[a.id] = c; (groups[c] ||= {})[a.id] = gzipSync(fs.readFileSync(S.assetFile(a.id)), { level: 9 }).toString('base64'); }
const write = (f, v) => fs.writeFileSync(path.join(out, 'data', f), JSON.stringify(v)); write('start.json', { maps, assets, pack }); for (const [c, g] of Object.entries(groups)) write(`${c}.json`, g);
let html = fs.readFileSync(path.join(out, 'index.html'), 'utf8').replace(/<meta name="editor-token"[^>]*>\n/, '').replace('title="Build in Godot"', 'title="Download the maps"').replace('<title>Map editor</title>', `<title>Map editor</title>\n<meta name="claude:search" content="A 3D map editor for a small-town adventure game. Move, turn and scale buildings, props and furniture with the same keys as Blender, change the ground and the streets, open a tab for each interior, and walk in the map with the game camera. Also called level editor, town builder or world editor.">${process.argv[3] ? '\n<link rel="artifact-thumbnail" href="thumb.jpg">' : ''}`);
fs.writeFileSync(path.join(out, 'index.html'), html); console.log(out, fs.readdirSync(path.join(out, 'data')).length, 'data files');
