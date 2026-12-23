# 3D work: new models, map editor and review page

This folder has the source files of the new models. The game does not read it, so it is outside the Godot project.

| Path | Content |
| --- | --- |
| `oh-darling/art/models/map_assets/` | The 334 new models as GLB files, and copies of the 5 current characters |
| `oh-darling/art/models/map_generated/` | The streets of the new town, made by the map editor |
| `oh-darling/data/maps/` | The map of the town and of the 10 interiors |
| `oh-darling/scenes/world/town_map/`, `oh-darling/scenes/world/interiors/` | The Godot scenes, made from the maps |
| `oh-darling/tools/map_editor/` | The map editor. Start with its `README.md` |
| `3d/assets_v5/` | Blender files, build scripts, style guide and asset list |
| `3d/map_editor/` | The scripts that made the first layouts, and the data of the old town |
| `3d/model_review/` | The code of the model review page |

## Before you use it

- The game does not use the new town yet. `scenes/world/main.tscn` and its levels did not change.
- The doors of the new scenes are markers. No game script moves the player through them yet.
- The map editor makes `town_map.tscn` and each `PLACE.tscn` again at each build. Do not edit these scenes.
- Do not run the scripts in `3d/map_editor/layout_scripts/` after you edit a map. They write over it.
- The scripts in `3d/` use the paths of the computer that made them (`/home/user/...`, `/mnt/project-files/...`). Change these paths before you run them.
- The kit saves its GLB files in `3d/assets_v5/glb/`. That folder is not in Git, because `map_assets/` has the same models. To copy a new model into the game, use `node tools/map_editor/cli.mjs import FOLDER`.
