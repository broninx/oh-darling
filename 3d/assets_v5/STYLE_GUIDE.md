# Oh Darling 3D style guide, version 5

For the modeling threads. Read this file, then your batch in `ASSET_LIST.md`. The sample picture is `reference/sample_scene.png`.

## 1. The look in one paragraph

**A painted miniature of a town that is too clean.** Real proportions, thick simple shapes, soft edges, flat muted colours, warm light and cool shade. From Disco Elysium: muted ochre, olive and dusty blue, worn objects that tell a story, rooms cut open like a stage. From other isometric games: strong silhouettes and dark cut lines on the walls. The Godot shader paints the brush strokes, so the model gives only clear shapes and clear colour areas. This is the "Clear" mood of the GDD. The shader makes the other four moods.

Two worlds, one style:

| | The Mayor's town | The margins and the archive |
|---|---|---|
| Shape | Symmetric, straight, equal distances | Nothing is parallel, parts lean 2 to 8 degrees |
| Surface | Clean, no damage at all | Patches, dents, mixed materials |
| Colour | Cream, navy, oxblood, brass | Rust, grey wood, tarp blue, olive |

The home of the MC and the Neon Padma are between them: clean, warm and a little irregular.

## 2. What the camera sees

- Orthographic, pitch 40, yaw 45, from the **south-east**. View height: 13.6 m outside, 11.6 m in a large room, 9.5 m in a medium room, 7.5 m in a small room.
- At 1080p, 1 cm is about 0.8 to 1.4 pixels. The brush strokes are larger than that.
- So the player sees the **top, the south side and the east side** of each object. Put the detail there. An asset can be turned in the editor, so do not leave the other sides empty, but keep them simple.

## 3. Shape and detail

| Rule | Value |
|---|---|
| Smallest detail that you model | 2.5 cm. Smaller things become colour or do not exist |
| Smallest thickness | 2 cm for legs, bars, frames (make thin real things thicker). Rods 1.2 cm |
| Bevel | 0.8 to 1.2 cm on furniture, 2 to 3 cm on stone and large parts, 0 on parts below 3 cm |
| Round parts | 6 to 8 sides below 5 cm, 12 to 16 for a lamp or a pot, 20 to 24 for a table or a fountain |
| Soft things | `cushion()`, always a little thick and full |
| Large, medium, small | About 70% calm surface, 20% medium parts, 10% small accents |
| Repeated small things (books, bottles, leaves) | Groups of 3 to 8 blocks with different height and tone. Leave gaps |
| Irregularity | Turn loose objects 2 to 6 degrees. Not in the Mayor's places |
| Story | Each hero prop has **one** sign of use (an open drawer, a folded blanket). Not three |
| Text | No readable text, except the large sign THE NEON PADMA. Use lines and blocks |
| Leaves | Large single leaves or closed leaf masses (`blob`). No small leaf cards |

Triangles: use what the shape needs. The limit in the list is a maximum. Background props stay at 200 to 500.

## 4. Colour and material

- Use **only** the materials of `kit/od_palette.py`, by name: `"Wood_Walnut"` becomes `MI_OD_Wood_Walnut`. No image textures (decision D45), no new materials, no node trees. If a colour is missing, use the nearest one.
- At most 8 materials for a prop and 14 for a room or a building. 2 to 5 is normal.
- Final colour = material x vertex colour `Col`. The kit makes `Col`: tone of each part, soft contact shade, a small floor gradient. Set `tone=` (0.9 to 1.1) to separate two parts of the same material. Each part gets a random tone of 4.5% if you do not set it.
- One asset: 1 main colour, 1 second colour, 1 small accent. Saturated colours (red, mustard, teal) only on accents, fabrics and shop fronts.
- Metal is dark iron or warm brass. No chrome, except on the Mayor's car.
- Glow and neon materials only for real light sources. Night parts that switch on (mandalas, signs) go in `layer("neon")`.

| Place | Walls | Floor | Main furniture | Accents |
|---|---|---|---|---|
| mc_home | Plaster_White | Wood_Oak planks, Ceramic_White + Plaster_Blue tiles | Wood_Walnut, Fabric_Cream, Fabric_Olive | Leaf greens, Fabric_Ochre |
| neon_padma | Plaster_Ochre, Paint_Teal wainscot | Wood_Walnut planks | Wood_Oak, Fabric_Plum | Metal_Brass, neon colours |
| town_hall_offices | Plaster_White, Paint_Navy wainscot | Stone_Light checker with Stone_Grey, Paint_Navy or Plaster_Ochre (floors 0, 1, 2) | Wood_Dark, Paint_White | Fabric_Oxblood, Metal_Brass |
| town_hall_archive | Plaster_Grey, Plaster_Olive wainscot | Stone_Grey, Stone_Dark | Metal_Zinc, Wood_Walnut, Cardboard | One Paint_Red label, Glow_Warm |
| roger_shelter | Wood_Grey, Metal_Zinc, Metal_Rust | Soil, Cardboard, Wood_Grey | Wood_Grey, Tarp_Green | Fabric_Oxblood, Glow_Warm |
| bakery | Plaster_Cream, Paint_Sage wainscot | Stone_Light + Terracotta checker | Wood_Oak, Paint_White | Bread, Metal_Copper |
| lavender_co | Plaster_Cream, Plaster_Lavender wainscot | Wood_Light planks | Wood_Light, Paint_White | Flower_Lavender, Metal_Zinc |
| mayor_home | Plaster_Cream, Paint_Navy wainscot | Wood_Dark planks | Wood_Dark, Fabric_Navy | Metal_Brass, Fabric_Oxblood |
| pr_agent_home | Plaster_Rose, Plaster_White | Wood_Light planks | Paint_White, Fabric_Rose | Metal_Brass, Fabric_Plum |
| contractor_home | Plaster_Olive | Wood_Oak planks | Wood_Light, Leather_Brown | Paint_Mustard, Metal_Iron |
| town | Brick_Red, Brick_Ochre, Stone_Light trim | none | Slate_Blue, Slate_Brown roofs | One door colour for each house |

Shared furniture (batch 2) goes to many places: use wood, cream, olive and blue, unless the note gives a colour.

## 5. Size, origin, names

- 1 unit = 1 m. Z up. **Front to -Y.** Transforms are applied (the kit does it).
- Origin: on the floor, centre of the base. `wall_...`: centre of the back face, the back at y = 0. `ceiling_...`: the top, z = 0.
- Characters are 1.55 to 1.89 m. Seat height 0.45, table 0.75, counter 0.90, bar 1.10, door 2.10 x 0.90.
- File: `glb/CATEGORY/ID.glb`. Use the ID, the category and the size from the list exactly. `a.layer("leaf")` makes the mesh `ID_leaf`. Collision is `ID-colonly`. Points are `SOCKET_door_1`, `SOCKET_light_1`, `SOCKET_seat_1`.
- A layer that moves (door leaf, clock hands) keeps its origin at the asset origin.
- **"Replaces: yes" in the list:** the map already uses this ID. Keep the origin and the direction of the current model. The current sizes are in `current_ids.json`, the buildings are in `reference/building_fronts.json`.

## 6. How a room is built

```
            NORTH wall: full height          Seen from above.
        +-------------------------+          The camera looks from the
        |                         |          bottom right corner.
 WEST   |                         |  EAST wall: 1.0 m high
 wall:  |                         |  (upper part in ID_exterior)
 full   |                         |
        +-------------------------+
          SOUTH wall: 1.0 m high (upper part and roof in ID_exterior)
```

- One floor = one asset. Only walls, floor, window frames, skirting, rails, fixed stairs and columns that carry the room. **No furniture and no doors.**
- Inside height 3.0 m (shops, homes), 3.2 m (Mayor), 3.5 m (Town Hall, pub), 3.95 m (archive), 2.65 m (shelter). Walls 0.2 m thick. Inside floor surface at z = 0. Room centre at x = 0, y = 0.
- Partitions inside: 0.12 m thick and 1.0 m high. An opening in a partition is a gap of 0.95 m with no door.
- All cut wall tops use the dark material `Cut`. This black line is a signature of the style. `room()` does it.
- `room()` makes the walls, the sub-floor, the door points and `ID_exterior`. Then add `planks()` or `tiles()`, `window()`, `trim()` and `collide_room()`. See `scripts/sample/bakery_room.py`.
- Windows in the north and west walls get a full frame. A window in the south or east wall is only a gap in the low wall (`window()` is not necessary there).
- Doors stand in an opening of 1.0 x 2.15 m (inside doors 0.95 x 2.1). The door asset has its own frame, which covers the edge of the hole by 2 cm on each side. The door front (-Y) points **out of the room**. The kit turns `SOCKET_door_N` for you.
- The outside door must be on the side in this table, so that it agrees with the building.

### Room plans

For `home_*`, `hall_*`, `pub_interior` and `shelter_interior`, keep the current plan: `reference/plan_ID.json` has the walls, partitions, stairs and doors in metres from the room centre, and `reference/now_ID.png` shows it. Keep the positions of walls, stairs and doors to 10 cm, because the game logic uses them. Change the look, not the plan.

New rooms (inside sizes, centre = 0,0; partitions are x0, y0, x1, y1):

| Room | Inside | Outside door | Partitions | Areas |
|---|---|---|---|---|
| bakery_interior | 7.0 x 8.0 | east, y -2.2 | done | Shop in the south, kitchen in the north, back door west |
| lavender_interior | 7.0 x 8.0 | east, y -2.2 | (-3.5, 1.6, .6, 1.72) (1.6, 1.6, 3.5, 1.72) | Shop in the south, drying room in the north. East window y 1.0, 2.6 m wide. North windows x -1.8 and 1.8 |
| mayor_interior | 10.0 x 8.5 | east, y -2.4 | (-5, .94, -3.4, 1.06) (-2.4, .94, 1.4, 1.06) (2.4, .94, 5, 1.06) (-1.06, 1.06, -.94, 4.25) (-2.86, -4.25, -2.74, -2.9) (-5, -1.66, -2.74, -1.54) | Study north-west, bedroom north-east, bathroom south-west, living room in the rest. North windows x -3 and 2, west window y -.3 |
| pr_agent_interior | 8.0 x 8.0 | south, x -1.5 | (-4, .54, -1.6, .66) (-.6, .54, 1.2, .66) (2.2, .54, 4, .66) (-.26, .66, -.14, 4) (1.94, -4, 2.06, -2.9) (1.94, -1.94, 4, -1.82) | Bedroom north-west, dressing office north-east, bathroom south-east, living room south-west. North windows x -2.1 and 1.9 |
| contractor_interior | 8.5 x 8.0 | east, y -1.5 | (-4.25, .74, -2.2, .86) (-1.2, .74, 1.2, .86) (-.06, .86, .06, 4) (2.2, .74, 4.25, .86) | Bedroom north-west, bathroom and kitchen store north-east, kitchen south-west, living room with workshop south-east. North windows x -2.1 and 2.1, west window y -1.6 |

## 7. How a building is built

- Exterior only: no inside, dark or lit glass (`Glass_Dark`, some `Glow_Window`). Windows are frame + glass + sill on the wall, 6 to 10 cm deep.
- Bricks: do not model all bricks. Use 8 to 15 loose brick groups per wall, 1 cm out, with a different tone, plus corner stones and stone bands.
- Roof: rows of tiles as long steps (0.5 m), with 10 to 20 single tiles in another tone.
- The front door is a part of the building in `layer("door")`, with `SOCKET_door_1`.
- Model the house with the front to -Y and the centre at 0,0. Then use `a.at((x, y, 0), rz=rz_for_kit)` **before** the parts, with the values of `reference/building_fronts.json`. `reference/buildings_now.png` shows the current ones.
- Write one `house()` function in your script and give it parameters. Each house needs its own mix of door colour, brick, roof, windows and garden, not another shape for each.
- All sides must be complete: on the map, houses stand in all directions.

## 8. Work steps

1. `bash /mnt/project-files/assets_v5/kit/setup.sh` (about 1 minute). It gets the EL4CTEO skill pack (commit 164b01d) and Blender 5.3.1 as a Python module.
2. Read these skill files: `blender-core`, then `blender-hardsurface-modeling` (props), `blender-environment-kits` (rooms, nature), `blender-asset-qa`. The project rule is to use this pack with no exception. The kit already follows its recipes and runs its tools `qa_check`, `export_asset` and `check_export`.
3. Read the text at the top of `kit/od_kit.py` and the function descriptions. Then look at `scripts/sample/`.
4. Write your scripts in `/home/user/v5/batchN/`, 5 to 10 assets in one script. Each asset is `a = Asset(...)`, parts, `a.collide_box(...)`, `a.done()`.
5. `bash /home/user/v5/kit/run_all.sh /home/user/v5/batchN/*.py`. An asset that fails a check prints `NOT DELIVERED` with the reason and is not copied to the shared folder.
6. `python3 /home/user/v5/kit/od_sheet.py /home/user/v5/sheet.jpg batch:N`, then **look at the picture**. A check cannot see an ugly model. Correct shapes that you cannot recognise in 1 second.
7. Copy your scripts to `/mnt/project-files/assets_v5/scripts/batchN/`.

Common errors:

| Message | Cause |
|---|---|
| `z-fighting` | Two faces look in the same direction in the same plane. Move one part by 4 mm or more |
| `floating` | A part does not touch the others. Push it 5 mm into its neighbour |
| `origin` or `size` | The parts are not centred, or the size is different from the list |

Rules for many threads:

- Write only the files of your batch. Do not change `kit/`, `ASSET_LIST.md`, `assets.json` or the files of another batch. If the kit has a fault, correct it in your local copy and tell the coordinator.
- Do not write temporary files to the shared folder.
- Map editor import, from `/mnt/project-files/map_editor/project/`: `node tools/map_editor/cli.mjs import /mnt/project-files/assets_v5/glb`. **Only one thread can run it at a time.** The coordinator decides who. More rules: `/mnt/project-files/map_editor/HOW_TO_ADD.md`.

## 9. Not tested

The samples passed the checks of the skill pack and load in the map editor. They were not tested in Godot. The brush picture is a simple filter, not the Godot shader.
