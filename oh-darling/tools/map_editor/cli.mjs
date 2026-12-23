#!/usr/bin/env node
// Commands for Claude Code (and for you). Run `node cli.mjs help`.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import * as P from './lib/project.mjs';
import * as S from './lib/store.mjs';
import { generate, autoPaint, carvePath, groundIndex, SHAPES, GENERATOR_DEFAULTS, GROUND } from './app/shared/terrain.js';

const SKILLS_URL = 'https://github.com/EL4CTEO/blender-skills', SKILLS_COMMIT = '164b01d'; // reviewed on 2026-12-21
const [command, ...args] = process.argv.slice(2);
const print = (o) => console.log(typeof o === 'string' ? o : JSON.stringify(o, null, 1));
const stop = (text) => { console.error(text); process.exit(1); };
const options = (list) => { const o = { _: [] }; for (let i = 0; i < list.length; i++) { if (list[i].startsWith('--')) { const [k, v] = list[i].slice(2).split('='); o[k.replaceAll('-', '_')] = v ?? (list[i + 1] !== undefined && !list[i + 1].startsWith('--') ? list[++i] : 'true'); } else o._.push(list[i]); } return o; };
const run = (exe, list, extra = {}) => { const r = spawnSync(exe, list, { stdio: 'inherit', cwd: P.ROOT, ...extra }); if (r.error) stop(String(r.error.message)); return r.status ?? 1; };

const commands = {
  help() {
    print(`Commands:
  info                       Paths of the project, Blender, Godot and Claude Code
  skills                     Gets the Blender skills (EL4CTEO). Prints their folder
  blender ARGS...            Runs the skill runner, for example: blender --empty --tool qa_check -- --help
  blender SCRIPT.py -- ARGS  Runs your own script in Blender with no window
  assets                     Lists all assets, with size and triangles
  asset check ID             Checks one asset (or "all"): triangles, origin, size, collision
  asset replace OLD NEW      Uses the asset NEW in place of OLD, in the town and in all interiors
  import FOLDER              Copies all .glb files of a folder into the library. A subfolder is a category
  interior list              Lists the interiors
  interior add ID --label "Name" --room ASSET   Makes a new interior (a new tab in the editor)
  map check [PLACE]          Checks the town and all interiors. Puts objects with "drop": true on the ground
  map list [PLACE]           Lists the objects of one map. PLACE is "town" or the id of an interior
  unpack FILE                Uses the maps that you downloaded from the demo (keeps a copy of the old maps)
  height X Y [X Y ...]       Height of the ground at these points
  terrain info               Size, height range and ground types
  terrain generate --shape hills --seed 3 --height 8 ...   Makes a new random ground
  terrain path --points "x,y x,y x,y" --width 4 --ground gravel   Makes a level path along a curve
  streets                    Makes the street model for Godot again from the street points
  godot                      Makes the Godot scenes: the town and all interiors
Shapes: ${Object.keys(SHAPES).join(', ')}
Generator options: ${Object.keys(GENERATOR_DEFAULTS).join(', ')}
Ground types: ${GROUND.map((g) => g.id).join(', ')}`);
  },
  info() { print({ project: P.ROOT, godot_project: P.HAS_GODOT_PROJECT, map: P.rel(P.MAP_FILE), terrain: P.rel(P.TERRAIN_FILE), interiors: P.rel(P.INTERIORS), assets: P.rel(P.ASSETS), blender_sources: P.rel(P.SOURCES), blender: P.findBlender(), godot: P.findGodot(), claude: P.findClaude(), python: P.findPython() }); },
  skills() {
    if (!fs.existsSync(path.join(P.SKILLS, 'skills'))) {
      const git = (l, cwd) => { if (run('git', l, { cwd, stdio: ['ignore', 2, 2] })) stop('Git could not get the Blender skills.'); };
      git(['clone', '-q', SKILLS_URL, P.SKILLS], P.TOOL); git(['checkout', '-q', SKILLS_COMMIT], P.SKILLS);
      fs.writeFileSync(path.join(P.SKILLS, '.gdignore'), '');
    }
    print(`${P.rel(P.SKILLS)}/skills   (start with blender-core/SKILL.md)`);
  },
  blender() {
    const blender = P.findBlender(); if (!blender) stop('Blender was not found. Write its path in config.local.json: {"blender_path": "..."}');
    const runner = path.join(P.SKILLS, 'skills/blender-core/scripts/run_in_blender.py');
    if (!fs.existsSync(runner)) stop('First run: node cli.mjs skills');
    const python = P.findPython(), env = { ...process.env, BLENDER_EXE: blender };
    if (python) process.exit(run(python, [runner, ...args], { env }));
    // No Python on this computer: a plain script can still run directly in Blender.
    if (!args[0]?.endsWith('.py')) stop('The skill tools need Python 3.9 or newer on this computer.');
    process.exit(run(blender, ['--background', '--python-exit-code', '1', '--python', ...args], { env }));
  },
  assets() { const l = S.listAssets(); if (!l.length) return print('There are no assets.'); l.forEach((a) => { try { const d = S.describeAsset(a.id); print(`${a.id}  [${a.category}]  ${d.size.join(' x ')} m  ${d.triangles} triangles`); } catch (e) { print(`${a.id}  ERROR: ${e.message}`); } }); },
  asset() {
    const [what, id, now] = args;
    if (what === 'replace' && id && now) return print(S.replaceAsset(id, now));
    if (what !== 'check' || !id) stop('Use: asset check ID | asset check all | asset replace OLD NEW');
    if (id === 'all') { let bad = 0; for (const a of S.listAssets()) { let r; try { r = S.checkAsset(a.id); } catch (e) { r = { errors: [e.message], warnings: [] }; } if (r.errors.length) bad++; [...r.errors.map((t) => `ERROR: ${t}`), ...r.warnings].forEach((t) => print(`${a.id}: ${t}`)); } S.assetProblems().forEach(print); print(`${S.listAssets().length} assets, ${bad} with errors.`); if (bad) process.exit(1); return; }
    try { S.fixAsset(id); } catch (e) { stop(e.message); } const r = S.checkAsset(id); print(r); if (!r.pass) process.exit(1);
  },
  import() {
    const o = options(args), from = o._[0]; if (!from || !fs.existsSync(from) || !fs.statSync(from).isDirectory()) stop('Use: import FOLDER [--category NAME]');
    const done = S.importFolder(path.resolve(from), o.category), n = (s) => done.filter((d) => d.state === s).length;
    for (const d of done) { if (d.error) print(`${d.id}: ERROR: ${d.error}`); (d.warnings || []).forEach((w) => print(`${d.id}: ${w}`)); }
    S.fillRooms(done.filter((d) => !d.error).map((d) => d.id)).forEach(print);
    const list = ['interactables.json', '../interactables.json'].map((f) => path.join(path.resolve(from), f)).find((f) => fs.existsSync(f)), own = path.join(path.dirname(S.mapFile(S.TOWN)), 'interactables.json');
    if (list) { const text = fs.readFileSync(list, 'utf8'), n = Object.keys(JSON.parse(text).assets || {}).length; if (!fs.existsSync(own) || fs.readFileSync(own, 'utf8') !== text) { fs.writeFileSync(own, text); print(`Interactable models: ${n}. The Godot build uses this list.`); } }
    print(`${done.length} files: ${n('new')} new, ${n('replaced')} replaced, ${n('same')} not changed, ${n('error')} with errors.`); if (n('error')) process.exit(1);
  },
  interior() {
    const [what, id, ...rest] = args, o = options(rest);
    try {
      if (what === 'list') return S.listMaps().filter((m) => m.kind === 'interior').forEach((m) => print(`${m.id}  "${m.label}"  ${m.error || `${m.floor.width} x ${m.floor.depth} m, ${S.loadMap(m.id).objects.length} objects`}`));
      if (what === 'add' && id) { S.addInterior({ ...o, id }); return print(`Made ${P.rel(S.mapFile(id))}. The editor shows the new tab.`); }
      if (what === 'change' && id) { S.changeInterior(id, { ...o, order: o.order === undefined ? undefined : Number(o.order) }); return print('Saved.'); }
    } catch (e) { stop(e.message); }
    stop('Use: interior list | interior add ID --label "Name" --room ASSET [--width 12 --depth 10 --height 2.8] | interior change ID --label "Name" --width 12 --order 2');
  },
  map() {
    if (args[0] === 'list') return S.loadMap(args[1]).objects.forEach((o) => print(`${o.id}  ${o.kind}  ${o.asset || o.marker || ''}  "${o.name}"  at ${o.position.join(', ')}`));
    if (args[0] !== 'check') stop('Use: map check [PLACE] | map list [PLACE]   (PLACE is "town" or the id of an interior)');
    for (const m of S.listMaps().filter((q) => !args[1] || q.id === args[1])) {
      try { const map = S.loadMap(m.id), { problems, changed } = S.checkMap(map, S.loadTerrain(m.id)); if (changed) S.saveMap(map, m.id); print({ map: m.id, objects: map.objects.length, corrected: changed, problems }); } catch (e) { print({ map: m.id, problems: [e.message] }); }
    }
  },
  unpack() { // the maps from the button "Download the maps" of the demo
    const data = P.readJson(args[0] || '', null); if (data?.format !== 'oh_darling_maps') stop('Use: unpack oh_darling_maps.json');
    const allowed = new Map([['data/maps/town_map.json', P.MAP_FILE], ['data/maps/town_terrain.json', P.TERRAIN_FILE]]);
    for (const [name, content] of Object.entries(data.files)) { const m = /^data\/maps\/interiors\/([a-z0-9_]+)\.json$/.exec(name), file = allowed.get(name) || (m && S.mapFile(m[1])); if (!file) { print(`Not used: ${name}`); continue; } S.backup(file, `map_${path.basename(file, '.json')}`); P.writeFile(file, file === P.TERRAIN_FILE ? JSON.stringify(content, null, 1) + '\n' : S.mapText(content)); print(`Saved ${P.rel(file)}`); }
  },
  streets() { S.saveStreets(undefined, true); print(`Saved ${P.rel(P.STREETS_FILE)}`); },
  height() { const t = S.loadTerrain(), n = args.map(Number); if (!n.length || n.length % 2 || n.some(Number.isNaN)) stop('Use: height X Y [X Y ...]'); for (let i = 0; i < n.length; i += 2) print(`${n[i]}, ${n[i + 1]}: ${t.height(n[i], n[i + 1]).toFixed(3)}`); },
  terrain() {
    const [what, ...rest] = args, o = options(rest), t = S.loadTerrain(), map = S.loadMap(), water = map.water.enabled ? map.water.level : null;
    if (what === 'info') { const [lo, hi] = t.range(); return print({ width: t.width, depth: t.depth, cell: t.cell, lowest: +lo.toFixed(2), highest: +hi.toFixed(2), triangles: (t.nx - 1) * (t.ny - 1) * 2, water: map.water, ground_types: GROUND.map((g) => g.id) }); }
    const before = t.clone();
    if (what === 'generate') {
      if (o.shape && !SHAPES[o.shape]) stop(`The shape "${o.shape}" does not exist. Use: ${Object.keys(SHAPES).join(', ')}`);
      const base = { ...GENERATOR_DEFAULTS, ...(SHAPES[o.shape || 'hills']) };
      for (const k of Object.keys(GENERATOR_DEFAULTS)) if (o[k] !== undefined) base[k] = k === 'shape' ? o[k] : k === 'paint' ? o[k] !== 'false' : Number(o[k]);
      delete base.label; generate(t, base, water);
    } else if (what === 'path') {
      const points = (o.points || '').trim().split(/\s+/).map((p) => p.split(',').map(Number));
      if (points.length < 2 || points.some((p) => p.length !== 2 || p.some(Number.isNaN))) stop('Use: terrain path --points "0,0 10,5 20,0"');
      if (o.ground && !GROUND.some((g) => g.id === o.ground)) stop(`The ground type "${o.ground}" does not exist.`);
      carvePath(t, points, { width: Number(o.width || 4), soft: Number(o.soft || 3), ground: o.ground ? groundIndex(o.ground) : null });
    } else if (what === 'autopaint') autoPaint(t, water);
    else stop('Use: terrain info | generate | path | autopaint');
    S.saveTerrain(t);
    for (const p of map.objects) p.position[2] = +(p.position[2] + t.height(p.position[0], p.position[1]) - before.height(p.position[0], p.position[1])).toFixed(3);
    if (map.objects.length) S.saveMap(map);
    commands.terrain.done = true; const [lo, hi] = t.range(); print(`Saved. The ground goes from ${lo.toFixed(2)} m to ${hi.toFixed(2)} m. Objects moved with the ground.`);
  },
  godot() {
    S.saveStreets(undefined, true);
    if (!P.HAS_GODOT_PROJECT) stop('This folder is not in a Godot project.');
    const godot = P.findGodot(); if (!godot) stop('Godot was not found. Write its path in config.local.json: {"godot_path": "..."}\nOr open godot/build_map_in_editor.gd in Godot and choose File > Run.');
    S.listAssets().forEach((a) => { try { S.fixAsset(a.id); } catch (e) { print(`${a.id}: ${e.message}`); } });
    const settings = path.join(P.ROOT, 'project.godot'), before = fs.readFileSync(settings); // Godot can remove missing plugins from this file
    if (run(godot, ['--headless', '--path', P.ROOT, '--import'])) print('Godot reported a problem in the import. The build continues.');
    if (!before.equals(fs.readFileSync(settings))) fs.writeFileSync(settings, before);
    process.exit(run(godot, ['--headless', '--path', P.ROOT, '--script', `res://${P.rel(P.TOOL)}/godot/build_map.gd`]));
  },
};
(commands[command] || (command ? () => stop(`The command "${command}" does not exist. Run: node cli.mjs help`) : commands.help))();
