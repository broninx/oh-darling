# How to add assets and interiors

`CLI` means `node tools/map_editor/cli.mjs`. Run it from the folder that contains `tools/`, `art/` and `data/`.

## Add a set of new assets

1. Put the models in one folder for each category: `CATEGORY/ID.glb`. Example: `seating/chair_dining.glb`.
2. Run `CLI import FOLDER`. It copies all models into `art/models/map_assets/`, checks them, and lists the problems. You can run it again: it copies only the changed files.
3. If `ID.json` of a room names an empty interior in `places`, the import puts the room in that tab.
4. That is all. The open editor shows the new assets at once.

You can also copy one `.glb` file into `art/models/map_assets/CATEGORY/` without a command.

### Rules for one asset

| Subject | Rule |
|---|---|
| Id | The file name: `a-z`, `0-9`, `_`. It must be unique in all folders |
| Name in the library | Made from the id. `chair_dining` becomes "Chair dining" |
| Category | The folder name |
| Extra facts (optional) | `ID.json` beside the model: `{"name": "Dining chair", "tags": ["oak"], "places": ["mc_home"]}`. The search field uses the tags and places |
| Asset list (optional) | If there is no `ID.json`, the import uses `assets.json` in the folder or beside it |
| Units and axes | Metres. Front to -Y in Blender. All transforms applied |
| Origin | On the floor, at the centre of the base |
| `wall_...` | Sticks to the wall under the mouse. Origin at the centre of the back face |
| `ceiling_...` | Hangs from the ceiling. Origin at the top |
| Collision | A simple mesh with the name `ID-colonly`. Without it, Godot uses one box. A room must have this mesh, or the player cannot go in |

### Replace a current asset

- **Same id:** the new model replaces the old one in the town and in all interiors. The old file goes to `tools/map_editor/.backup/`. Keep the same origin and front direction, or the object moves.
- **New id:** run `CLI asset replace OLD NEW`.

## Add a room

A room is one asset in the category `rooms`: one floor of a building, with no furniture.

- The floor surface is at z = 0. The centre of the floor is at (0, 0).
- Put the roof and the walls near the camera (south and east) in a separate mesh, `ID_exterior`. The editor and Godot hide it in an interior.
- Put an empty in each door opening, at floor level: `SOCKET_door_1`, `SOCKET_door_2`. Give it the same rotation as the door that stands there. Assets in the category `doors` go into these openings.

## Add an interior (a new tab)

In the editor: click **+** beside the tabs, write the name, select the room, click **Make**.

With a command:

```
CLI interior add bakery --label "Bakery" --room bakery_room
```

Or write the file `data/maps/interiors/bakery.json`. Each file in this folder is one tab:

```json
{ "kind": "interior", "label": "Bakery", "order": 6, "floor": {"width": 12, "depth": 10, "height": 2.8},
  "objects": [
    {"kind": "asset", "asset": "bakery_room", "name": "Room", "position": [0, 0, 0]},
    {"kind": "asset", "asset": "table_a", "position": [2, 1, 0], "rotation": [0, 0, 90]},
    {"kind": "marker", "marker": "door", "name": "Exit", "to": "town", "position": [0, -4, 0]}
  ] }
```

Then run `CLI map check bakery`. For a place with more than one floor, put the rooms side by side in the same tab.

### The current tabs

| Id | Tab | Now in the tab |
|---|---|---|
| `mc_home` | Home | Ground floor and first floor, with furniture |
| `neon_padma` | Neon Padma | Pub room, with bar, tables and decoration |
| `town_hall_offices` | Offices | Ground, first and second floor, with furniture |
| `town_hall_archive` | Archive | Archive room, with shelves, desks and cage |
| `roger_shelter` | Shelter | Shelter room, with furniture |
| `bakery`, `lavender_co` | Bakery, Lavender & Co | Shop room, with furniture |
| `mayor_home`, `pr_agent_home`, `contractor_home` | Mayor, PR agent, Contractor | One floor each, with furniture |

Each piece of furniture is a separate object. The layouts are a first version: change them in the editor. Each tab has one door marker, "Exit". In the town, each of the 9 entrances has a door marker. The archive has its door in the Offices tab. The game script that moves the player through a door does not exist yet.

## Make the one-file demo again

`node tools/map_editor/make_demo.mjs OUT.html`. This needs the internet one time. The demo keeps changed maps in the browser. Its download button gives one file with all maps: `CLI unpack FILE` puts them in the full editor.
