#!/usr/bin/env node
// Makes one .html file with the editor, all maps and all assets inside. Use: node make_demo.mjs OUT.html   (npx gets esbuild one time)
import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import { gzipSync } from 'node:zlib'; import { execFileSync } from 'node:child_process';
import { TOOL } from './lib/project.mjs'; import * as S from './lib/store.mjs';
const out = path.resolve(process.argv[2] || 'map_editor_demo.html'), work = fs.mkdtempSync(path.join(os.tmpdir(), 'map_demo_')), app = path.join(work, 'app');
fs.cpSync(path.join(TOOL, 'app'), app, { recursive: true }); fs.copyFileSync(path.join(TOOL, 'demo/net.js'), path.join(app, 'js/net.js'));
execFileSync('npx', ['-y', 'esbuild@0.25.0', path.join(app, 'js/main.js'), '--bundle', '--format=esm', '--minify', `--alias:three=${path.join(app, 'vendor/three.module.js')}`, `--outfile=${path.join(work, 'main.js')}`, '--log-level=warning'], { stdio: 'inherit', cwd: work, shell: process.platform === 'win32' });
const maps = {}; for (const m of S.listMaps()) maps[m.id] = { map: S.loadMap(m.id), ...(m.id === S.TOWN ? { terrain: S.loadTerrain().toJSON() } : {}) };
const assets = S.listAssets().map((a) => ({ ...a, size: S.describeAsset(a.id).size })), models = Object.fromEntries(assets.map((a) => [a.id, gzipSync(fs.readFileSync(S.assetFile(a.id)), { level: 9 }).toString('base64')]));
const files = Object.fromEntries(['player.glb', 'footstep.wav'].map((f) => [f, gzipSync(fs.readFileSync(path.join(app, 'walk', f)), { level: 9 }).toString('base64')]));
const safe = (t) => t.replace(/<\/script/gi, '<\\/script').replace(/<!--/g, '<\\!--'), read = (f) => fs.readFileSync(path.join(app, f), 'utf8');
const css = read('style.css').replace(/url\((fonts\/[^)]+)\)/, (_, f) => `url(data:font/woff2;base64,${fs.readFileSync(path.join(app, f)).toString('base64')})`);
const html = read('index.html').replace('<link rel="stylesheet" href="style.css">', () => `<style>${css}</style>`).replace(/<script type="importmap">.*?<\/script>\n/, '').replace('title="Build in Godot"', 'title="Download the maps"').replace(/<script type="module" src="js\/main.js"><\/script>/, () => `<script>globalThis.DEMO=${safe(JSON.stringify({ maps, assets, models, files }))}</script>\n<script type="module">${safe(fs.readFileSync(path.join(work, 'main.js'), 'utf8'))}</script>`);
fs.mkdirSync(path.dirname(out), { recursive: true }); fs.writeFileSync(out, html); console.log(`${out}: ${(html.length / 1e6).toFixed(1)} MB, ${assets.length} assets, ${Object.keys(maps).length} maps`);
