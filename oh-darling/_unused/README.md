# Files that the game does not use (moved on 2026-12-04)

Godot does not import this folder (`.gdignore`). Nothing was deleted.
To use a file again, move it back to the path that it has here, without `_unused/`.

| File | Why it is here |
| --- | --- |
| `art/models/town/oh_darling_town.glb` | The town of 2026-11-25. Only `town_hills.tscn` used it. |
| `scenes/world/town_hills.tscn` | The test scene of that town. Town v4 replaced it. |
| `art/models/town/home_v4_interior.glb` | Replaced by `home_v4_ground.glb` and `home_v4_first.glb` (D42). |
| `art/models/town/home_v4_curtains_closed.glb` | The closed curtains of the MC home. No scene used it. |
| `scenes/test/town_v3/town_v3.tscn` | The test scene of town v3. Town v4 replaced it. The graphics demo now shows town v4. |
| `scenes/world/places/home/home_v3_items.tscn` | The items of the v3 home. Only `town_v3.tscn` used it. |
| `art/models/town/town_v3_*.glb`, `home_v3_interior.glb` | The models of town v3. |
| `art/models/town/townhall_textured_*.gltf` and `.bin` | The Town Hall of town v3. Town v4 uses `townhall_v4_*`. The textures were in `art/textures/townhall/` until the evening of 2026-12-04 (see below). |
| `scenes/world/` (`town.tscn`, `places/`, `props/`, `streets/`) | The greybox town of 2026-11-25 (T08 of the README). No scene used it. Town v4 replaced it. |
| `scenes/test/test_scene.tscn`, `scenes/test/room/`, `scenes/test/test_shaders/`, `scenes/characters/test_npc/`, `art/models/room.glb`, `art/models/clock.glb` | The test scenes of November and their models. Only they used each other. |
| `art/textures/townhall/` (13 images, 7 MB) | The textures of the Town Hall. They were a test. The Town Hall v4 now has the colours in the vertex colours (D45). |
| `art/models/town/doors/townhall_textured_ext_door.res` | The Town Hall door with a texture. Replaced by `townhall_v4_ext_door.res`. |
| `art/models/characters/mc/mc.glb`, its textures `mc_T_*.png` and `LICENSE_quaternius_ubc.txt` | The old MC (Quaternius Universal Base Characters, scale 0.387). Replaced on 2026-12-04 by the MPFB MC (proxy741, game engine rig, UAL animations). `mc.glb.import` here is only a copy: the original stays next to the new model. |
| `scenes/characters/npcs/` (`roger.tscn`, `neha.tscn`, `mayor.tscn`, `pr_agent.tscn`) | Moved on 2026-12-09. The 4 greybox test NPCs of November (a mannequin from `scenes/components/interactables/npc.tscn` and a test dialogue). The levels use `scenes/characters/npcs/models/*_model.tscn`. Only the old greybox places here used them. Their dialogue paths have the new layout (`dialogue/test/`). |
