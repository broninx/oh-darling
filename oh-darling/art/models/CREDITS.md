# Model credits

This file lists where each 3D model in `art/models/` comes from, and its license.
The code of the project has the Apache 2.0 license (`LICENSE` in the repository root). The models in this table have their own license.

## Models from other people

| File | Source | Author | License |
| --- | --- | --- | --- |
| `characters/ual/UAL1_Standard.glb` | Universal Animation Library (mannequin and 43 animations), https://quaternius.com | Quaternius | CC0 (see `characters/ual/LICENSE.txt`) |
| `characters/mc/mc.glb`, `characters/neha/neha.glb`, `characters/roger/roger.glb`, `characters/mayor/mayor.glb`, `characters/pr_agent/pr_agent.glb` | Made by the team with MPFB 2 (MakeHuman for Blender), https://static.makehumancommunity.org/mpfb.html | Team; body, clothes, hair, eyes and their textures from the MakeHuman system assets | CC0 (MPFB output and MakeHuman system assets) |
| The animations in the 5 character GLBs above | Universal Animation Library, baked to the MPFB rig in Blender | Quaternius | CC0 |

## Models made by the team

These models do not use parts from other people. The colours are vertex colours and Blender materials (D45).

| File | Blender file (outside the repository) |
| --- | --- |
| `town/town_v4_buildings.glb`, `town/town_v4_ground.glb`, `town/town_v4_park.glb`, `town/town_v4_square.glb`, `town/town_v4_vegetation.glb`, `town/doors/town_v4_home_mc_door.res` | `oh_darling_town_v4.blend` |
| `town/home_v4_ground.glb`, `town/home_v4_first.glb` | `oh_darling_home_mc_v4.blend` |
| `town/pub_banyan_exterior.glb`, `town/pub_banyan_interior.glb`, `town/doors/pub_banyan_*_door.res` | `oh_darling_pub_banyan_test.blend` |
| `town/townhall_v4_*.gltf`, `town/doors/townhall_v4_ext_door.res` | `oh_darling_townhall_v4.blend` |
| `town/roger_margins_v4_exterior.glb`, `town/roger_shelter_v4_interior.glb`, `town/doors/roger_shelter_*_door.res` | `oh_darling_roger_margins_v4.blend` |
| `town/mayor_car.glb` | `oh_darling_mayor_car.blend` |
| `town/day1_props_town.glb`, `town/day1_props_hall.glb` | `oh_darling_day1_props.blend` |

## Rules

- Add one row for each new model: the file, where it comes from, the author and the license.
- Put the license text of a downloaded pack next to its model (for example `characters/ual/LICENSE.txt`).
- Use only licenses that allow a game: CC0, CC-BY, or a free license of the author. A CC-BY model must also appear in the game credits.
- Do not add a model if you do not know its license.
- Models in `_unused/` keep their license file there (for example `_unused/art/models/characters/mc/LICENSE_quaternius_ubc.txt`).
