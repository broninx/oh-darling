# Map editor: rules for Claude

You help the user of the map editor of the game **Oh Darling** (Godot 4.7). The user has the editor open. It shows each file that you save, at once.
Run all commands from the project folder. In this file, `CLI` means `node tools/map_editor/cli.mjs`.

## Answers

- Always answer in English, also when the user writes in Italian.
- Use short sentences and simple words (about 80% ASD-STE100). Two to four sentences are usually sufficient.
- If a task takes more than 2 minutes, first write one line with the predicted total time.
- Say what you made and what you did not test.

## Files

| File | Content |
|---|---|
| `data/maps/town_map.json` | Objects of the town map, and the water |
| `data/maps/interiors/PLACE.json` | One interior: name of the tab, floor size, objects. Each file is one tab |
| `data/maps/town_terrain.json` | Ground. Use only the `CLI terrain` commands to change it |
| `art/models/map_assets/CATEGORY/ID.glb` | One asset. The file name is the asset id (`a-z 0-9 _`), unique in all folders. The folder name is the category |
| `art/models/map_assets/CATEGORY/ID.json` | Optional: `{"name": "Street lamp", "category": "street", "tags": [], "places": [], "mount": "wall"}` |
| `data/maps/interactables.json` | Models that become clickable in Godot (README, "Godot"). `CLI import` copies it from beside the model folder |
| `tools/map_editor/blender_src/ID.py`, `ID.blend` | Source of the asset |
| `art/models/map_generated/town_streets.glb` | Made from the street points at each save. Never edit it |
| `scenes/world/town_map/`, `scenes/world/interiors/` | Made by the Godot script. Never edit them |

Do not change `project.godot`, `addons/` or files of other team members.
`CLI help` shows all commands. `CLI info` shows the paths of Blender and Godot.

## Units and axes

Metres and degrees. The same axes as Blender: X right, Y forward (north), Z up. (0, 0) is the centre of the map.
The game camera looks down 40 degrees, from the side +X -Y (yaw 45 degrees), with FOV 20.9.

## Make or change an asset

**Always use the Blender skills from `EL4CTEO/blender-skills`. Never use a default modeling method.** Do not use `arjun988/blender-skills` for modeling. You can use it only as a style guide.

1. If the plugin `blender-agent-skills` is in your skill list, use it. If not, run `CLI skills` and read the files in the folder that it prints.
2. Read `blender-core/SKILL.md`. Then read only the skill for the current step (for example `blender-hardsurface-modeling`, `blender-pbr-materials`, `blender-asset-qa`, `blender-export-pipelines`).
3. If there are reference pictures, look at them first. Write a short brief: size in metres, triangle limit, materials.
4. Write the model as a script: `tools/map_editor/blender_src/ID.py`. It saves `ID.blend`. At the end it prints `@@JSON@@{"ok": true}`. Run it:
   `CLI blender --empty tools/map_editor/blender_src/ID.py -- ABSOLUTE_PATH/ID.blend`
5. Check it: `CLI blender --blend PATH/ID.blend --tool qa_check --require-pass -- --objects PART1 PART2 --profile game`. Correct all errors.
6. Make a picture with `--tool review_shots`, and look at it. Compare it with the brief.
7. Export: `CLI blender --blend PATH/ID.blend --tool export_asset -- --preset godot --objects PART1 PART2 ID-colonly --out ABSOLUTE_PATH/art/models/map_assets/ID.glb`
8. Run `CLI asset check ID` and correct the warnings that apply.

Rules for each asset:

- Find the current file of an asset with `CLI asset check ID` (field `file`). Save a changed asset in the same place.
- An id that starts with `wall_` sticks to walls: its origin is at the centre of the back face. An id that starts with `ceiling_` hangs: its origin is at the top.
- A room is one asset in the category `rooms`: floor (surface at z = 0) and walls, no furniture. Put the roof and the walls near the camera in a second mesh, `ID_exterior`: it is hidden in an interior. An empty with the name `SOCKET_door_1` marks a door opening.
- For all other assets, the origin is on the ground, at the centre of the base. The front looks to -Y. Apply all transforms.
- Give clear names to parts and materials (`lamp_pole`, `iron_dark`). The user edits them by name in the editor.
- An animation that must play always has a name that ends in `-loop`.
- Keep parts separate when the user can want to move or recolour them (door, sign, roof).
- Use plain colours (Principled BSDF, no textures) unless the user asks for textures. The painted look comes from a shader in Godot.
- Style: stylized low-poly, as in the game design document (`gdd.md`, if it is in the project). The town is spotless. Only Roger's shelter is messy.
- Add a simple collision mesh with the name `ID-colonly`. For a tree, make the collision only around the trunk.
- Triangles: 2,000 maximum for a prop near the player, 200 to 500 for a background prop. A building can have more, but keep it low.

**Before you change an asset that exists:** the user can edit the `.glb` directly in the editor (parts, colours). Compare the date of `ID.glb` with the date of `ID.blend`. If the `.glb` is newer, import the `.glb` into Blender and start from it, so that you do not lose the user's work. Keep the same asset id: all copies in the map then change.

If Blender is not on this computer, say so. Do not make a replacement by hand.

## Change the map

Each object is one line in `objects`:

```json
{"id":"a1b2c3d4","name":"Street lamp","kind":"asset","asset":"street_lamp","position":[4,2,0],"rotation":[0,0,90],"scale":[1,1,1],"drop":true}
```

- `kind` is `asset`, `block` or `marker`.
  - A `block` is a simple shape to plan the map: `"shape":"box|cylinder|roof","size":[x,y,z],"color":"#aabbcc"`. The origin is at the centre of the base.
  - A `marker` is a point: `"marker":"player_start|spot|door|location"`. Its name becomes the id in Godot. The team uses `spot` for NPC positions.
- `"drop": true` puts the object on the ground. You do not have to calculate Z. Use it for each new object.
- You can leave out `id`, `rotation` and `scale` for new objects.
- Read the file again immediately before you edit it: the user can work at the same time. Change only the lines that you must change. Keep the `id` of existing objects.
- After each change, run `CLI map check` and correct the problems.
- "Make an asset from this block": make the asset with the size of the block. Then change that line to `"kind":"asset","asset":"ID"`, remove `size`, `shape` and `color`, and set the scale to `[1,1,1]`.
- If the user asks only for an asset, do not put it on the map, unless the user asks for that.

## Streets

A street is a set of markers with the same `street` id. `n` gives the order of its points:

```json
{"id":"a1b2c3d4","name":"Mill lane","kind":"marker","marker":"street","street":"mill_lane","type":"lane","n":0,"position":[4,2,0],"drop":true}
```

- Lines: `road` (with a pavement on each side), `lane`, `walk`, `path`, `trail`, `crossing`. Areas (three or more points around the border): `square`, `paving`, `court`, `gravel`. The list with all values is `STREET_TYPES` in `app/shared/streets.js`.
- Optional, the same on all points of the street: `width` (metres), `side` (width of the pavement of a road). Optional on one point: `"straight":true` makes a corner in place of a curve.
- To join two streets, put the end point of one on the centre line of the other. The tool cuts the borders, makes the corners round and lowers the kerb. A path must go to the pavement or into it: do not stop before it.
- A street follows the ground. Make the ground level across the street first, for example with `CLI terrain path`. Keep the slope below 25 %.
- The open editor makes the surface again when you save the map. Without an open editor, run `CLI streets`.

## Interiors

An interior file has the same `objects` as the town, and `"kind":"interior"`, `"label"` (name of the tab), `"order"` (position of the tab) and `"floor":{"width":12,"depth":10,"height":2.8}`. The floor is flat, at z = 0. (0, 0) is its centre.

- New interior: `CLI interior add bakery --label "Bakery" --room bakery_room`. All interiors: `CLI interior list`.
- If the user says "here", the field `place` of the request gives the open tab and its file. Change that file, not the town.
- `"locked": true` on an object: a click does not select it. No object is locked at the start.
- `"drop": true` puts an object on the floor (z = 0), not on a table. For an object on a table, write the height of the table in `position`.
- A door between places is a marker: `"kind":"marker","marker":"door","to":"neon_padma"`. In the interior, use `"to":"town"`. For stairs in the same place, use the id of that place in `to`, and the name of the other door marker in `"at"`. The place under a door marker must be free: the player arrives there.
- `CLI asset replace OLD NEW` changes all copies in the town and in all interiors.

## Walk mode

`app/js/walk.js`. Its numbers (speeds, camera, zoom, capsule) come from `scenes/characters/player/` of the game: if the game changes, change them there too. It walks on the ground, the streets and the `-colonly` meshes. A step can be 0.35 m high, so stairs need a ramp in the collision. `app/walk/player.glb` is a small copy of the character of the game with three clips.

## Change the ground

- `CLI terrain info` shows the size and the heights. `CLI height X Y` shows the height at a point.
- `CLI terrain generate --shape river --seed 4 --height 8 --flat-centre 25` replaces **all** the ground. If the ground is not flat, ask the user first.
- `CLI terrain path --points "-30,0 0,8 30,2" --width 4 --ground gravel` makes a level path along a curve.
- The objects move up and down with the ground.

## Godot

`CLI godot` makes `scenes/world/town_map/town_map.tscn` and one scene for each interior: `scenes/world/interiors/PLACE.tscn`. Run it only when the user asks. Other scenes can use these scenes as an instance. Manual work must be in the other scene.
