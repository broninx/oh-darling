# Map editor for Oh Darling

You shape the ground, put assets on it and write to Claude in the same window. Then one button makes the town scene in Godot.

## Install (one time)

1. Put this folder in the game project: `tools/map_editor/` (next to `project.godot`, in the folder `tools`).
2. Install [Node.js](https://nodejs.org) 20 or newer.
3. For the Claude box: install Claude Code and sign in (run `claude` once in a terminal).
4. For new assets: install Blender 5.2 or 5.3, and Python 3.9 or newer.

## Start

- Mac: double-click `start.command`. If the Mac blocks it, open a terminal and run `node tools/map_editor/server.mjs`.
- Windows: double-click `start.bat`.

The editor opens in your browser. Use Chrome or Edge. Keep the small terminal window open.
The editor saves the map automatically. Ctrl+S saves at once.

## Use

- **Map:** the assets are in the panel on the left. Drag an asset into the map, or click it and then click on the ground. T hides and shows the panel. Drag its right edge to change the width. The keys are the same as in Blender. G, R, S move, rotate and scale. Then X, Y or Z locks to an axis, the same key again uses the local axis, and Shift + the key locks to a plane. Then type a number for an exact value. B, C and Ctrl + right mouse select with a box, a circle and a lasso. Press `?` for the full list.
- **Terrain:** use the brushes, draw a path, or make a random ground and then change it with the brushes. F changes the brush size.
- **Streets:** click the street icon at the top right. Each street has points. Select a point and move it with G: the street, the kerbs and the junctions are made again. E or Shift+D adds a point. In the properties, change the type and the width. Shift+A > Street adds a new road, lane, path, square or crossing. When two streets touch, the editor makes the junction. Do not draw the borders.
- **Asset:** select an asset and press Tab. Move, scale, copy, delete or recolour its parts. Tab saves and goes back.
- **Controls:** properties appear only when you select something. N hides them. Ctrl+Space hides all controls. The icons at the top right are: snap to surfaces (magnet, Shift+Tab, off at the start as in Blender), grid, street points, height lines, list of objects, view, build in Godot.
- **Claude:** press Space, write what you want, and press Enter. Claude knows what you selected and sees the view. You can paste a reference picture.

No middle mouse button: hold Alt and drag with the left button. With a trackpad on a Mac, two fingers orbit the view, Shift pans, and pinch zooms.

- **Places:** the tabs at the top left are the town and the interiors. **+** makes a new interior. Right-click a tab for its name, size, position and delete. Page Up and Page Down change the tab. Each tab has its own undo steps. You can copy objects in one tab and paste them in a different tab.
- **Furniture:** in an interior, an object stands on the surface under the mouse: floor, table or shelf. Wall objects stick to a wall. Doors go into the door openings of a room. The magnet icon stops this.
- **Room:** a click selects the room too. If you do not want this, open the list of objects and click the lock of the room. The house icon shows the outer walls and the roof.
- **Doors between places:** add a "Door" marker, then select where it goes.

- **Walk:** click the walking person at the top right, or press Shift+`. You walk in the map with the character and the camera of the game. WASD or a click walks, Shift or a double click jogs, the wheel zooms. Near a door, press E or click it. Esc goes back to the editor. The paint filter of the game is not in this view.

## Godot

Click the arrow icon at the top right (**Build in Godot**). The editor makes these files in `scenes/world/town_map/`:

- `town_map.tscn`: the map. Each build replaces it, so do not edit it. Use it as an instance in your own scene, and put NPCs and items there.
- `town_play.tscn`: a test scene with the player. Open it and press F6. The build makes it only once.

In `scenes/world/interiors/` there are two scenes for each interior: `PLACE.tscn` (each build replaces it) and `PLACE_play.tscn` (a test scene, made only once). An empty interior gets no test scene.

A door marker is in the group `doors`. Its metadata `target_scene` is the scene that it opens. The build does not make a door of the game (`scenes/components/door/door.tscn`) from it.

Interactable models: `data/maps/interactables.json` has the list, for example `{"assets": {"fountain": {"range": 6, "does": "throws a coin"}}}`. The build adds the `InteractionComponent` of the game to each copy of these models. They get the outline, the click walk and the signal `interacted`. They have no dialogue until you set one.

An animation with a name that ends in `-loop` (the fountain water) starts with the scene.

If the editor does not find Godot, there are two solutions:

- Open `tools/map_editor/godot/build_map_in_editor.gd` in Godot and choose **File > Run**.
- Write the path in `config.local.json` (see below).

Markers become `Marker3D` nodes. NPC spots are in the group `spots`, with the metadata `spot_id`.

## Web page

`node tools/map_editor/make_page.mjs FOLDER [THUMBNAIL.jpg]` makes the editor as a page for a Claude artifact. The page saves map changes in its own database. To use these changes in the project, click the download icon in the page, then run `node tools/map_editor/cli.mjs unpack FILE`.

## Use it from Claude Code

Open the game project in Claude Code and write, for example: "Read tools/map_editor/CLAUDE.md. Make a market stall and put four of them around the fountain." The open editor shows the changes.

## Settings

Instructions for new models and new interiors: `HOW_TO_ADD.md`.

`config.json` is for the full team. `config.local.json` is only for your computer (Git ignores it):

```json
{ "blender_path": "", "godot_path": "", "claude_command": "", "claude_model": "" }
```

`claude_settings.json` lists what Claude can do from the editor: read and change project files, and run the commands of this folder. These commands can start Blender with scripts that Claude writes. Claude cannot change `project.godot` or `addons/`.

## The town in this package

This is the new compact town (December 2026). It uses only the new models. The ground, the streets and all objects are normal map data: you can change each part in the editor.
