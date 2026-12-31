# oh-darling
A project for the 2026 Videogame Design and Programming (VDP) course at the Politecnico di Milano.

# Oh Darling: Project Guide

This file explains how to work in the Godot project. Read it before you add code.

Game design: see `gdd.md`. Engine: **Godot 4.7**. Language: typed GDScript.
Open the project, wait for the first import, and press Play. The main scene is `scenes/world/main.tscn`.

---

## 1. Folders

```
core/        the autoloads (managers) and core/debug_panel/
data/        Resource scripts and .tres data (moods, schedules) and JSON data (events,evidence)
             (data/npcs/ = the NPC data: where each NPC is, and with which dialogue)
dialogue/    .dialogue files: characters/ (one folder for each character),
             places/ (one folder for each place), thoughts/ and test/
scenes/      scenes AND their scripts, grouped by feature
             (scenes/components/ = reusable parts: interactables, condition_gate,
              interior_zone, npc_spot, npc_director)
             (scenes/world/ = the main scene main.tscn, and the levels in levels/)
             (scenes/test/ = test tools, and temporary test scenes.
              npc_spot_check/ checks the NPC spots,
              project_check/ checks the names in the whole project)
             (scenes/characters/ = the player and the NPCs in npcs/)
art/         models, textures, portraits, shaders
audio/       music stems and sound effects
addons/      plugins (do not edit)
```

Two rules:

- **Scene and script stay together.** `player.tscn` and `player.gd` live in the same folder.
- **All names use snake_case.** Example: `neon_padma.tscn`.

---

## 2. Autoloads

An autoload is a script that Godot loads first and keeps for the whole game. Each one has ONE task. **Read the comment at the top of each script before you change it.** It lists the task, the data, the signals and the rules.

| Autoload | Task |
| --- | --- |
| `GameManager` | Runs the game state (`MAIN_MENU`, `EXPLORATION`, `DIALOGUE`, `PAUSED`, `JOURNAL`). Opens dialogues and toggles the journal. |
| `EmotionManager` | Keeps the hidden emotions. Gives the mood and the Distortion level. |
| `SaveManager` | Writes and reads the one autosave file. |
| `AudioManager` | Plays the music stems. Follows the mood. |
| `UiManager` | Shows and hides menus, HUD and journal. (The name is `UiManager`.) |
| `DebugPanel` | Debug tool. Not a game manager. |
| `EventManager` | Tracks boolean story events loaded from data/events.json. |
| `EvidenceManager` | Tracks discovered clues, NPC discussions, and mood-tagged journal thoughts from data/evidence.json |

`DialogueManager` is the plugin autoload. Only `GameManager` talks to it.

---

## 3. Rules

1. **Data changes in ONE place.** Only `EmotionManager` changes emotion values. Only `TimeManager` changes the clock. Only `EventManager` changes the events. Only `EvidenceManager` changes the evidences and journal thoughts. Other scripts ask, or listen.
2. **Managers do not call each other. They send signals.** Connect to a signal in `_ready()`. Do not read a manager in `_process()`.
```gdscript
func _ready() -> void:
	EmotionManager.mood_changed.connect(_on_mood_changed)
```
3. **Only `GameManager` opens a dialogue.** Call `GameManager.start_dialogue(resource, "start")`. Do not call `DialogueManager` directly.
4. **World input works only in `EXPLORATION`.** A script that reads input in the world must check `GameManager.state`, or listen to `state_changed`. Do not pause the tree for a dialogue.
5. **Data goes in `data/` files, not in code.** Schedules and mood presets are `.tres` Resources. Story events and evidence texts live in `.json` files (`data/events.json`, `data/evidence.json`).
6. **Do not show hidden numbers to the player.** The player reads the world. (Only the debug panel may show them.)
7. **Components do not use `get_parent()`.** A component knows only what you give it (an export).

Moods are strings: `"fog"`, `"overcast"`, `"clear"`, `"bright"`, `"storm"`. Distortion is an integer from 0 to 3.

---

## 4. Basic scene structure

A level scene looks like `scenes/test/test_scene.tscn`:

```
Level (Node3D)
├── Player                 instance of player.tscn (has its own camera)
├── Item / NPC ...         instances of item.tscn and npc.tscn
├── Structure (Node3D)     floor and walls
├── Furniture (Node3D)     props that never change, invisible walls
├── DirectionalLight3D
└── WorldEnvironment
```

- One sub-scene for each place. Do not copy a scene for each day or time.
- The player is in the group `player`. Objects use this group to measure the distance.
- Do not edit the same `.tscn` file as another person at the same time.

### The town scene (prototype)

For the prototype, all of day 1 is in ONE scene: `scenes/world/town.tscn` (T08). Each place is a sub-scene with its own file. The town scene has an instance of each one.

```
Town (Node3D)
├── DirectionalLight3D
├── WorldEnvironment
├── Streets                instance of streets/streets.tscn (roads, square, park, other buildings)
├── Places (Node3D)
│   ├── Home               instance of places/home/home.tscn
│   ├── TownHall           instance of places/town_hall/town_hall.tscn
│   ├── NeonPadma          instance of places/neon_padma/neon_padma.tscn
│   └── RogerShelter       instance of places/roger_shelter/roger_shelter.tscn
├── Player
├── MoodFilter
└── DistortionFilter
```

- Edit only the sub-scene of your place. Only the T08 owner edits `town.tscn`.
- **Open map.** There is no level loading and there are no doors. The player walks from place to place.
- The town is a greybox: CSG boxes with `use_collision`. Small props that repeat (tree, market stall) are in `scenes/world/props/`.
- The camera looks from the south-east. So the north and west walls of a building are 3 m high, and the south and east walls are 1 m high (a cutaway).

A building (home, Town Hall, Neon Padma) has this structure:

```
Home (Node3D)
├── Floor, Walls           visible, with collision. Window holes are CSG subtractions.
├── Furniture              props, items and NPCs
├── Exterior (Node3D)      roof and upper south and east walls, no collision
├── Lights                 OmniLight3D lamps, no shadows
├── InteriorAmbient        ReflectionProbe, "interior" on: a dark ambient light inside
└── InteriorZone           hides Exterior while the player is inside (see section 5)
```

The roof and the upper walls block the sun, so the room is dark. Light comes in only through the windows and from the lamps.
- A level has no NPC instance. It has `NpcSpot` markers under `Npcs`, and the `NpcDirector` puts each NPC at the spot of its active row (see "NPC places" in section 5). The only exception is the Mayor that a `DialogueCue` shows at the archive desk.

### Player

The game runs at 1920 x 1080 (`project.godot`, display settings).


`player.tscn` is a `CharacterBody3D`. The camera is a child of the player. The player moves in two ways, and stops outside `EXPLORATION`:

| Way | Input | What the player does |
| --- | --- | --- |
| Keys | **WASD** | Moves relative to the camera. Shift (hold) jogs. |
| Click walk | Left click on the ground | Walks to that point, around walls and furniture. |
| Click walk | Left click on an object or a person | Walks near it. Then the interaction starts by itself. |
| Click walk | Double click | The same as a click, but the player jogs. |

- A new click replaces the walk. A WASD key stops it.
- The player stops near an object at `approach_distance` (an export of `player.tscn`, 1.6 m), or at the `interaction_range` of the object if that is smaller.
- The second click of a double click only starts the jog. It does not choose a new target.
- A click on the ground shows a splash of paint on the target: `MoveMarker` (`scenes/components/move_marker/`, a child node of `player.tscn`). A click on an object or a person shows no marker.
- The click walk is a queue of `PlayerAction` items (`MOVE`, then `INTERACT`). Other code can use it: `walk_to(point)`, `approach(interaction)`, `cancel_actions()`, `has_actions()`.
- The path comes from `LevelNavigation` (`scenes/components/level_navigation/`, a child node of `player.tscn`). It makes the navigation mesh from the static collision of the level, each time a level loads. So a level scene needs no `NavigationRegion3D`. Only a `StaticBody3D` is an obstacle for the path.
- The town mesh takes about 4 seconds, on a thread. Until the mesh is ready, the player walks in a straight line.

### Input Map

| Action | Key |
| --- | --- |
| `move_left`, `move_right`, `move_up`, `move_down` | W, A, S, D |
| `pause` | Escape |
| `debug_toggle` | F1 |
| `highlight_interactables` | Ctrl, or right mouse button |
| `jog` | Shift (hold) |T
| `toggle_journal` | Tab |

The left mouse button (the click walk and the interaction) is not an action. The scripts read the button directly.

---

## 5. How to add things

### Add an item

1. Drag `scenes/components/interactables/item.tscn` into the scene.
2. Right-click it and choose **Editable Children**.
3. On `MeshInstance3D`, set the mesh.
4. On `InteractionComponent`, set `dialogue_resource` and `dialogue_title`.

### Add an NPC

1. Do not edit `npc.tscn`. Choose *Scene → New Inherited Scene* from `scenes/components/interactables/npc.tscn`.
2. On `InteractionComponent`, set `dialogue_resource` and `dialogue_title`. `target_mesh` and the click shape (a capsule) are already set.
3. For a colour, set `surface_material_override/0` on `Model/Character/Armature/GeneralSkeleton/Mannequin`. For a real model, see "Add a character model".
4. Save it in `scenes/characters/npcs/`.
5. Put the dialogue files in the folder of the character: `dialogue/characters/<name>/`.

The 4 characters of the game do not use these steps. They are in `scenes/characters/npcs/models/` (for example `neha_model.tscn`), each with its own model, and they do not inherit `npc.tscn`. The 4 greybox examples that were made with these steps are in `_unused/scenes/characters/npcs/` (D79).

### Add a character model

The player and every NPC have the same model setup:

```
Player / Npc
├── Model                  CharacterModel: turns toward the walk direction, sends the speed
│   ├── Character          the model (now: the UAL mannequin, art/models/characters/ual/)
│   └── AnimationTree      blends the animations by speed (locomotion.tres)
└── ...
```

- The mannequin and its 43 animations come from the **Universal Animation Library** by Quaternius (CC0). It is imported with a humanoid `BoneMap` (`SkeletonProfileHumanoid`), so the bones have the standard humanoid names.
- `scenes/components/character_model/locomotion.tres` is a `BlendSpace1D` on speed (m/s): `Idle` at 0, `Walk` at 1.35, `Jog_Fwd` at 4.0. `Walk` plays 1.4x faster than in the file (custom timeline 0.95 s), `Jog_Fwd` 0.76x slower (custom timeline 1.23 s). Open it in the AnimationTree editor to change it.
- The player walks (`SPEED` in `player.gd`, 1.35 m/s) and jogs while Shift is held (`JOG_SPEED`, 4.0 m/s). No sprint. Each speed is the real speed of its animation. If you change one, change the other, or the feet slide.
- The mannequin is scaled to 1.80 m (0.984; the file is 1.83 m). The scale is on the `Character` node.
- Only `Model` turns. The player body does not turn, because the camera is its child.
- Other useful animations in the file: `Idle_Talking`, `Sitting_Idle`, `Sitting_Talking`, `Interact`, `PickUp_Table`, `Walk_Formal`.

**Import settings of a character `.glb`** (Advanced Import Settings, select `Skeleton3D`):

1. Retarget → Bone Map: New BoneMap. Then Profile: New SkeletonProfileHumanoid. Check that all bones are mapped.
2. Retarget → Remove Tracks: leave **"Except Bone Transform" off**. In Godot 4.7.2 it deletes almost all animation tracks (errors "Index p_track is out of bounds").
3. Reimport.

**To put in a new model:**

1. Export it as glTF (`.glb`), facing +Z. Import it with the settings above.
2. In the character scene, delete `Character` and add the new model as a child of `Model`. Name it `Character`.
3. On `AnimationTree`, set `Anim Player` to the AnimationPlayer of the model, and `Root Node` to the model.
4. If the model has no animations, it can use the animations of the mannequin, because the bone names are the same. Copy the mannequin's AnimationPlayer, or save its animations as an Animation Library.
5. On an NPC, set `target_mesh` of `InteractionComponent` to the `MeshInstance3D` of the model.

### Add a new kind of object

Make a scene with a `Node3D` root, a `MeshInstance3D` and an instance of `interaction_component.tscn`. Set `target_mesh` on the component.

### How `InteractionComponent` works

It makes one object clickable. The mouse is over the object and the player is close enough: the object shows an outline. A left click makes the player walk near the object first (the click walk, see **Player** in section 4). Then it sends the signal `interacted` and starts the dialogue (if one is set). So a click on a far object works too, after the walk. While the player holds `highlight_interactables`, all usable objects show a highlight. It works only in `EXPLORATION`.

| Field | Meaning |
| --- | --- |
| `target_mesh` | The `MeshInstance3D` that gets the overlays. The collision shape is made from it. |
| `dialogue_resource`, `dialogue_title` | What a click starts. The default title is `start`. |
| `interaction_range` | The outline shows, and the interaction starts, only when the player is this close (meters). Default 6. `0` means no limit, and no walk: the click works from any distance. |
| `hover_material`, `highlight_material` | The two overlays. |
| `enabled` | The owner's switch. |

Another component (or a `ConditionGate`) stops the object with `block(source)` and frees it with `unblock(source)`. Do not use `enabled` for this. Each source has its own block, so two sources cannot remove each other's block.

Limits: do not scale the target mesh in a non-uniform way. Call `refresh()` after you change `target_mesh.mesh` in code. A wall or a `Control` in front of the object blocks the mouse.

### Show the inside of a building: `InteriorZone`

`scenes/components/interior_zone/interior_zone.tscn` is an `Area3D`. While the player is inside it, every `GeometryInstance3D` under its `exterior` node casts shadows only. You cannot see the roof and the front walls, but the light inside does not change.

1. Put the roof and the upper walls under one node (`Exterior`).
2. Add `interior_zone.tscn` to the place scene. Give it a `CollisionShape3D` child that fills the room.
3. Set `exterior` in the Inspector.

It sends `player_inside_changed(inside)` (for example, for audio).

**Rule for all big `Area3D` nodes** (zones, triggers): set `input_ray_pickable` to off. If not, the area catches the mouse clicks, and the objects inside it cannot be clicked.

### Lock or hide something: `ConditionGate`

First try the dialogue file. If an object only needs a different line (closed shop, line for one mood), use an `if` in the `.dialogue` file. No node is needed.

Use a `ConditionGate` (`scenes/components/condition_gate/condition_gate.tscn`) when an object must appear, disappear, or stop being clickable.

1. Add the gate as a child of the object (use **Editable Children** on an instance).
2. In **Conditions**, fill in only what you need. All must be true. A field with its default value is ignored.
3. In **Effects**, drag in the nodes to change. Do not write these node fields by hand in a `.tscn` file.

| Conditions | Meaning |
| --- | --- |
| Min Day / Max Day | Day range. Max 0 = no limit. |
| From Hour / To Hour | Hour range. 22 to 4 crosses midnight. 0 to 24 = any time. |
| Moods | Ticked moods only. None ticked = any mood. |
| Min Distortion | Lowest Distortion level. |
| Required Events | Events of `data/events.json` that must all be true. |
| Blocked Events | If one of these events is true, the gate is false. |
| Invert | Reverse the result. |

| Effects | Meaning |
| --- | --- |
| Hide Target | Shown when true. Hidden and disabled (not clickable) when false. |
| Interaction | The `InteractionComponent` is blocked when false. |
| Locked Title | With Interaction: the object is not blocked. A click starts this dialogue title. |

Examples: a note from day 2 = Min Day 2 + Hide Target. An NPC away at night = From 7, To 22 + Hide Target. A shop closed after 19:00 = From 9, To 19 + Interaction + Locked Title.

It checks when the scene loads. After that it checks only in `EXPLORATION`, so a change waits for the dialogue to end (Staging Rule). For another effect, connect to its signal `changed(met)`. For a rule the fields cannot express, extend the script and override `_extra_check() -> bool`. It saves nothing.

### NPC places: `NpcSpot`, `NpcData`, `NpcDirector`

The 4 NPCs use this system (D78, D80). Design: `docs/superpowers/specs/2026-12-08-npc-appearances-design.md`.

| NPC | `id` | Data | Spots |
| --- | --- | --- | --- |
| Roger | `ROGER` | `data/npcs/roger/` | `town_shelter_front`, `town_mayor_car`, `shelter_bed` |
| Neha | `NEHA` | `data/npcs/neha/` | `pub_counter` |
| The Mayor | `CHRIS` | `data/npcs/chris/` | `hall_mayor_office` |
| The PR agent | `PR_AGENT` | `data/npcs/pr_agent/` | `hall_pr_desk` |

| Part | File | What it is |
| --- | --- | --- |
| `NpcSpot` | `scenes/components/npc_spot/` | A `Marker3D` in a level with a `spot_id`. Its position and rotation are the place and the look direction. |
| `NpcAppearance` | `data/npcs/npc_appearance.gd` | One row: a `spot_id`, a `StoryCondition`, a dialogue file and a title. |
| `NpcSchedule` | `data/npcs/npc_schedule.gd` | The rows of one NPC, in order. File: `data/npcs/roger/roger_d1.tres`. |
| `NpcData` | `data/npcs/npc_data.gd` | The `id`, the scene and the schedules of one NPC. File: `data/npcs/roger/roger.tres`. |
| `Npc` | `scenes/characters/npcs/npc.gd` | The script on the root of the NPC scene. `go_to_spot()` is the only function that moves an NPC. |
| `NpcDirector` | `scenes/components/npc_director/` | One node in `main.tscn`. It makes each NPC at the spot of its active row. |

- **The first true row wins.** Put the special cases on top and the normal day below.
- A row has no level path. The NPC is in the level that has the spot. If no row is true, the NPC is not in the world.
- There is one node of each NPC, or none. Do not put an instance of an NPC in a level.
- The NPC scenes have no dialogue of their own. The row gives the dialogue file and the title.
- **The row chooses by the clock. The title chooses by the story.** A row says "from 7 to 10, the title `route_morning`". The title has the event checks ("you already talked"). Do not write a title `start` that reads the clock and jumps: add a row.
- A clock check stays in a title only when it chooses a line for an NPC that stayed after its hours (the last case of the table below). Examples: `car` and `busy` of Roger, `closed` of Neha.
- **The last row of each place must have a title that works at each hour.** An NPC that stays in a place after its hours takes that row (the last case of the table below). Example: Roger outside his shelter has the rows `route_morning` and `busy`. `busy` is the last one, and it has a line for each hour.
- A second body that a level holds itself (the Mayor of the `DialogueCue` at the archive desk) gets the same dialogue as the node of the NPC. The director does not move it.

When a change applies (Staging Rule: the player never sees a jump):

| Case | When |
| --- | --- |
| A level loads | At once. |
| The NPC stays at its spot, only the row changes | The dialogue changes at once. |
| The NPC arrives in the loaded level | Only when the camera does not show the spot. |
| The NPC leaves or moves to another spot | At the next level load. Until then it stays, with the dialogue of the last row of its place. |

The last three cases are checked only in `EXPLORATION`.

To add a place or a talk for an NPC (the example is Roger):

1. In the level scene, add a `Marker3D` with the script `npc_spot.gd` (or instance `npc_spot.tscn`). Put it on the floor.
2. Set **Spot Id**. The id is unique in the whole game, and it starts with the place (`town_mayor_car`).
3. Open `data/npcs/roger/roger_d1.tres` in the Inspector. Add a row to **Appearances**, above the normal rows: the spot id, a condition, the dialogue and the title. For a new talk in a place that exists, do only this step and the next one.
4. Run the spot check. The last line must be `SPOT CHECK: 0 problems`.

```
godot --headless --path . res://scenes/test/npc_spot_check/npc_spot_check.tscn
```

### Start a dialogue with no click: `DialogueTrigger`

Add `scenes/components/dialogue_trigger/dialogue_trigger.tscn` to a level. The comment at the top of its script lists the 5 ways to start (**When**). Its conditions are the same as those of a `ConditionGate` and of an NPC row, and the same script checks them (`StoryCondition`):

| Field | Meaning |
| --- | --- |
| `Min Day`, `Max Day` | The day is in this range. `Max Day` 0: no last day. |
| `Hours` | The clock is in one of the ranges. Empty: any time. |
| `Moods` | Mood names, for example `fog`. Empty: any mood. |
| `Min Distortion` | The Distortion level is this or higher. |
| `Required Events`, `Blocked Events` | Events of `data/events.json`. |
| `Once Event` | The trigger sets it when it starts, so the dialogue comes only once. |
| `Skip Levels` | Levels where the trigger does nothing. |

### Close a door for the hour or for the story: `Door`

A door (`scenes/components/door/door.tscn`) has the group **Open When**. All its rules must be true, and the same script checks them (`StoryCondition`):

| Field | Meaning |
| --- | --- |
| `Open Hours` | The clock is in one of the ranges. Empty: any time. |
| `Min Day`, `Max Day` | The day is in this range. `Max Day` 0: no last day. |
| `Required Events`, `Blocked Events` | Events of `data/events.json`. |

A click on a closed door starts its **Closed Dialogue**. The door has one closed dialogue for all the rules. If a door can be closed for more than one reason, the dialogue file chooses the text with `if` lines.

Use a door rule when the player must read why the door is closed. Use a `ConditionGate` when the door must be hidden or must not answer a click.

### Choose a name in the Inspector, do not type it: `InspectorHints`

These fields are dropdowns in the Inspector. You choose a name that exists, so a wrong letter is not possible:

| You choose | Fields | The names come from |
| --- | --- | --- |
| An event name | `Required Events` and `Blocked Events` (`ConditionGate`, `DialogueTrigger`, `Door`, the condition of an NPC row), `Once Event` (`DialogueTrigger`), `Event Id` (`EventSwitch`) | `data/events.json` |
| A mood name | `Moods` (`DialogueTrigger`), `Mood` (a `MoodPreset`, the glass rain) | The 5 moods |
| A dialogue title | `Dialogue Title` (`InteractionComponent`), `Title` (`DialogueTrigger`, an NPC row), `Closed Title` (`Door`), `Locked Title` (`ConditionGate`) | The dialogue file of the same object |
| A sound name | `Open Sfx` (`Door`) | The sound table of `AudioManager` (`SFX_PATHS`) |
| A spot id | `Spot Id` (an NPC row) | The `NpcSpot` markers in the saved levels |

- **A new event:** add it to `data/events.json`. Then select the node again, and the name is in the list.
- **A new spot:** save its level. Then the id is in the list.
- **A title:** first set the dialogue file. With no file, the field is a text box.
- **A name that is not in the list** stays in the scene. The dropdown shows its text, but no item of the list is selected. This means that the name is wrong.
- **To empty a field** (for example `Once Event`), click the revert arrow of the Inspector.
- **A new field of this kind:** read the comment at the top of `scenes/components/inspector_hints/inspector_hints.gd`. The script with the field must be a `@tool` script, and a `@tool` node script must return at the start of `_ready()` in the editor.
- **A list field has no start value:** write `@export var names: PackedStringArray`. Do not write `= []` (an export loses the values, D67) and do not write `= PackedStringArray()` (a `@tool` script saves the empty list in each scene, D82).

### Yellow warnings in the editor

A node with a wrong value has a yellow triangle in the Scene panel. Put the mouse on the triangle to read the text. These warnings find a name that was correct and became wrong later (for example, a writer renamed a title).

| Warning | Nodes |
| --- | --- |
| The title is not in the dialogue file | `InteractionComponent`, `DialogueTrigger`, `Door` (`Closed Title`), `ConditionGate` (`Locked Title`) |
| An event is not in `data/events.json` | `ConditionGate`, `DialogueTrigger`, `Door` |
| The door can be closed, but it has no `Closed Dialogue`. A click on the closed door does nothing. | `Door` |
| `Max Day` is smaller than `Min Day` | `ConditionGate`, `Door` |

An NPC row is not a node, so it has no triangle. The `NpcDirector` prints a warning in the Output panel when the game starts, and the project check finds it too.

### Check the names before a pull request: the project check

A wrong name in a `.dialogue` file gives no error when you save the file. You see it only when the player gets to that line. The project check reads all the files in some seconds and finds these errors. Run it before a pull request:

```
godot --headless --path . res://scenes/test/project_check/project_check.tscn
```

Or open the scene in the editor and press F6. The last line must be `PROJECT CHECK: 0 problems`. A problem has the file and the line:

```
PROBLEM: dialogue/characters/roger/roger_day1_shelter.dialogue:41: unknown event 'ROGER_D1_meet'.
```

| It checks | Against |
| --- | --- |
| Event names in the dialogue files (`set_event`, `check_event`) | `data/events.json` |
| Sound names (`play_sfx`, `stop_sfx`) | The sound table of `AudioManager` |
| Mood names (after `get_mood()`) and emotion names (`EmotionManager.shift`) | The names of `EmotionManager` |
| Evidence ids and their NPC ids | `data/evidence.json` |
| Each manager and each function of a manager in a dialogue file | The autoloads |
| The titles that the scenes use | The dialogue file of each node |
| Each quoted `res://` path in the text files | The files and folders of the project |
| All that the NPC spot check checks | See "NPC places" |

- **The speakers.** It prints the speaker names that have no portrait, with the number of their lines. This is not a problem. Read the list: a name with 1 or 2 lines can be a typing error.
- **Old problems.** 3 wrong paths were there before this tool (D79): 2 shaders of `journal.tscn` and a folder name in `audio_manager.gd`. They print as `OLD PROBLEM` and they are not in the count. The list is `KNOWN_PROBLEMS` in `project_check.gd`. When you fix one, remove it from the list.
- **Limits.** It reads the text. It does not find a wrong story, and it does not check a name that the code makes at runtime.

### Make something depend on the mood

For an object that appears or hides by mood, use a `ConditionGate`. For anything else:

1. Connect to `EmotionManager.mood_changed` in `_ready()`.
2. Read `EmotionManager.get_mood()` once, to set the first state.
3. Do **not** change an object while the player looks at it (GDD: Staging Rule). Change it when it leaves the frame, or after a dialogue.

### Distortion and Echoes: a guide (T10, T11)

The player sees the world wrong when the mind is far from clear. There are two tools for this:

- the **Distortion** changes the whole room (an object out of place, the room sways, props float);
- an **Echo** changes one object (the calendar with every day crossed out, a figure at the window).

Both exist only in **fog** and **storm**. Both follow the GDD Staging Rule: a change happens only when the camera does not see the object, or when a dialogue ends. The player never sees an object change under the eyes.

All the objects in the day 1 levels are **examples**. They show how the components work. The level owners choose the final objects, and can move or remove them.

#### When they show

| Dereism | Distortion level | What the player sees |
| --- | --- | --- |
| below 0.25 | 0 | Nothing |
| 0.25 | 1 | One object out of place (`DistortionAnomaly`) |
| 0.5 | 2 | The room sways and tilts (`DistortionMotion`). The Echoes with `Min Distortion` 2 show. |
| 0.75 | 3 | The room sways more, and the props in `distortion_break` float. The Echoes with `Min Distortion` 3 show. |

- The **level** comes from dereism. The **mood** (fog or storm) decides which variant shows.
- The **Echo zone** is a different thing: the mental state past 0.75 (`EmotionManager.is_echo_zone()`). It is only for the text of the dialogues (a wrong name, a line nobody said). It does not show or hide any object.

The files:

| Folder | What is inside |
| --- | --- |
| `scenes/components/distortion/` | `DistortionAnomaly` (level 1), `DistortionMotion` (levels 2 and 3) |
| `scenes/components/echoes/` | `EchoSpot` (one Echo), `ViewCheck` (the helper that answers "can the camera see this?") |
| `art/echoes/` | Placeholder art: flat yellow shapes for storm, dark blue shapes for fog. Read `PLACEHOLDER.md`. |

#### Level 1: an object out of place

1. Open the level. Select the node `Interactables`.
2. **Add child node** (Ctrl+A), search `DistortionAnomaly`. It is a component, not an `InteractionComponent`.
3. Add a `Marker3D` as a child of the anomaly. Call it `WrongSpot`. Put it where the object must **not** be, and turn it.
4. In the Inspector set:
   - `Target`: the object that moves (with its collision). Example: the alarm clock in `home_interior.tscn`.
   - `Wrong Spot`: the marker.
   - `Min Level`: 1.
5. Put the marker **inside the room**, near the object. A marker near the origin of the scene is far from the house, and the player never sees it.

It sends `anomaly_changed(active)`.

#### Level 2: the sway

There is nothing to add. `DistortionMotion` is in `art/shaders/distortion_filter.tscn`, so `main.tscn` already has it.

The world image (`WorldView`) moves and tilts, and zooms in a little so the window edges never show. The camera does not turn, so the movement and the clicks stay correct. Tune it on the node `DistortionMotion`: `Tilt Degrees`, `Sway Offset`, `Sway Speed`, `Level 3 Factor`.

#### Level 3: floating props

1. Select the **mesh** node of the prop (not the body with the collision).
2. In the **Node** tab, **Groups**, add it to `distortion_break`. A scene group is enough: it does not need to be global.
3. At level 3 it goes up a little and turns slowly. At level 2 or lower it goes back.

Tune it on `DistortionMotion`: `Break Lift`, `Break Bob`, `Break Turn`, `Break Speed`.

#### Echoes: one object, seen wrong

An `EchoSpot` changes one object in its own way:

- it **changes**: the real object hides and a variant shows (`Storm Echo`, `Fog Echo`);
- it **moves**: the object goes to a `Marker3D` (`Storm Spot`, `Fog Spot`), with its turn;
- **both**: the variant shows at the marker.

Storm is grand (gold light, everything turns to the protagonist). Fog is threatening (figures that turn away, objects that accuse).

**How to add one**

1. Select `Interactables`. **Add child node**, search `EchoSpot`. Put it on the object. Give it a clear name (`CalendarEcho`).
2. `Normal`: the real object. It can be a mesh inside a `.glb` (Editable Children). Leave it empty for an Echo that appears from nothing (the figure at the window).
3. For a **change**: add the variant as a child of the spot, and set `Storm Echo` or `Fog Echo`.
   - Use a **`Sprite3D`** with a texture from `art/echoes/`. Do **not** use a `Decal`: the project uses the Compatibility renderer, and it does not draw decals.
   - Only visuals: no collision and no `InteractionComponent`. A collision would hide the Echo from `ViewCheck`.
4. For a **move**: add a `Marker3D` where the object goes, turn it, and set `Storm Spot` or `Fog Spot`.
5. Set `Min Distortion`: 1 for small things, 2 for presences and symbols, 3 for the big ones. Default 2.
6. Leave a field empty for "nothing in that mood". A spot can have only `Fog Echo` (the window).

The variants are hidden when the scene starts. The real object stays clickable. The dialogue chooses the text with `if EmotionManager.get_mood() == ...`.

**Make it visible.** The painted filter (`PaintBake`) erases thin lines (under 2 or 3 cm) and dark colours on a dark background, above all in fog.

- Use **full** shapes, big, with no thin lines.
- Storm: full yellow, with `Modulate` gold (1, 0.75, 0).
- Fog: dark blue on a light surface, **black** on a dark place (the figure at the window).
- Put the sprite **2 cm** in front of the surface, or the surface covers it.
- For an object hidden by furniture (box 17 among the shelves), a sign that floats above it is a placeholder. The final place is not decided yet.

**The examples of day 1**

| Level | Spot | Object | Storm | Fog |
| --- | --- | --- | --- | --- |
| `home_interior.tscn` | `CalendarEcho` | The calendar | Gold sheet | Blue label |
| `home_interior.tscn` | `WindowEcho` | The bedroom window | — | Black figure |
| `town_exterior.tscn` | `FlyerEcho` | The flyer near the mayor's car | Gold sheet | Blue sheet |
| `town_exterior.tscn` | `FlyerRogerEcho` | The flyer in front of Roger's shelter | Gold sheet | Blue sheet |
| `town_hall_interior.tscn` | `Box17Echo` | Box 17 on the shelves | Gold sign above | Blue sign above |

| Level | Node | What |
| --- | --- | --- |
| `home_interior.tscn` | `DistortionAnomaly` | The alarm clock goes to `WrongSpot` (level 1) |
| `home_interior.tscn` | 5 plants `SM_Home4_Bedroom_Plant_*` | In `distortion_break` (level 3) |

**Signals.** `echo_changed(mood)`: `"storm"`, `"fog"` or `""` (normal), once at start too. `echo_seen(level)`: the player saw the Echo.

#### Echoes feed the paranoia

When the player keeps an Echo on screen for `Seen Time` seconds (1 by default) while exploring, the spot calls `add_seen_echo()` on the `EmotionChain`. Paranoia goes up at the end of the next dialogue. Each spot counts once per day.

This works only with `Echoes From Spots` on, on the `EmotionChain` node of `main.tscn`. It is on now. With it off, any Distortion level 1 to 3 counts as one Echo seen.

#### The paint bake

Fog, clear and overcast are painted once in tiles (`PaintBake`). Storm is painted live. Live, only the player, the NPCs and the clickable objects are painted again.

So an object that moves or appears in fog would keep its old picture. For this, `EchoSpot`, `DistortionAnomaly` and `DistortionMotion` call `invalidate()` on the group `paint_bake` after each change, like the `InteriorZone`. If you write a new component that moves or hides a prop, do the same:

```gdscript
get_tree().call_group(&"paint_bake", &"invalidate")
```

Press **F9** to switch the paint off and check if a problem comes from the paint.

#### Test

1. Press **F1** (debug panel).
2. Push energy up for storm, or down for fog.
3. Move dereism: 0.25 = level 1, 0.5 = level 2, 0.75 = level 3.
4. **Look away** from the object, or open and close a dialogue. The change happens then (Staging Rule).
5. Look at the Echo for 1 second. The Output shows the step of the chain at the end of the next dialogue.

To see only the sway, set `Preview Level` on `DistortionMotion`.

**If you see no difference**

- The mood is clear, bright or overcast: there is no Distortion.
- Dereism went down: the chain lowers it after a dialogue when self perception is near 0 (under `Self Gate`, 0.4). Set it again with F1.
- The camera sees the object: the change waits until it leaves the frame.
- `Min Distortion` is higher than the level.
- The Echo is too thin or too dark for the paint (see "Make it visible").
- A `Decal` in place of a `Sprite3D`.
- The marker of an anomaly is far from the room.

#### Why it works like this

| Choice | Why |
| --- | --- |
| Engine effects, not a screen shader | The team chose an effect with no broken screen. A screen shader would cover the whole image, the UI too. Moving objects and the world image keeps the picture clean. |
| The sway moves `WorldView`, not the camera | If the camera turned, the clicks would hit the wrong place. Moving the image keeps the clicks and the movement correct. |
| Changes only off camera or after a dialogue | GDD Staging Rule. |
| Dereism gives the level, the mood gives the variant | Dereism is how far the mind is from reality, so it decides how much changes. The mood decides the tone: storm grand, fog threatening. One object can have both. |
| The Echo zone is separate | The Echo zone is about the mental state, not dereism. It changes the text (unreliable lines). Objects follow the Distortion. |
| A marker for the wrong place or the move | The level owner places it in the editor and sees where it goes, with its turn. No numbers in the code. |
| Only the mesh floats at level 3 | The collision stays in place. The player does not get stuck, and the clicks stay correct. The float is only visual. |
| `ViewCheck` uses the centre, the 8 corners and rays | One point is not enough: a big object can be on screen with its centre outside. The rays stop the check through walls. |
| Seen for 1 second, while exploring | A glance by chance does not count. In a dialogue the camera does not move freely, so it does not count there. |
| Once per spot per day | Without it, looking at one Echo many times would push the paranoia up with no limit. |
| Paranoia goes up at the end of a dialogue | Time moves only in dialogues, so the whole chain makes its step there. |
| `Echoes From Spots` can be off | It is the old way, from before the EchoSpots: Distortion stands for an Echo. It stays as a fallback for a level with no spots. |
| `invalidate()` after each change | Fog is painted once in tiles. Without a new paint, the player would still see the old picture of the object. |
| Full shapes, strong colours, 2 cm out | The paint filter erases thin lines and dark on dark. A sprite on the surface flickers with it (z-fighting). |
| The objects of day 1 are examples | They show the components working in the real levels. The level owners choose the final objects. |
| The sign above box 17 | The shelves hide the box from the camera. A sign above it is visible. The final place, if it'll be final, still to decide. |

### The emotion chain

`EmotionChain` (`scenes/components/emotion_chain/`) makes one step of the chain of the hidden axes at the end of each dialogue, because time moves only in dialogues:

```
mood -> self perception -> dereism -> Distortion (echoes) -> paranoia -> energy -> mood
```

| Step | What happens |
| --- | --- |
| Mood -> self perception | Bright and storm push it up, overcast and fog down (storm and fog twice). In clear it goes back towards 0. |
| Self perception -> dereism | In fog or storm, far from 0 (past `Self Gate`), dereism goes up. Otherwise it goes down (`Dereism Only Fog Storm`, on by default). |
| Echoes -> paranoia | Each Echo seen since the last dialogue pushes paranoia up (`Paranoia Per Echo`, more for a higher level). With no Echo it goes down. With `Echoes From Spots` off, Distortion 1 to 3 stands for one Echo. |
| Paranoia -> energy | Paranoia pushes energy further to the side the player is on. |

- It is one node in `scenes/world/main.tscn`, with `Echoes From Spots` on.
- The speeds are fields in the Inspector. They are placeholders.
- It changes the axes only with `EmotionManager.shift()`. Each step is written in the Output panel (`chain: ...`).

### Write a dialogue

Files use the Dialogue Manager plugin format (`.dialogue`). Use tabs. The title (`~ start`) must match `dialogue_title`.

```
~ start
Roger: You come to my shelter again.
if EmotionManager.get_mood() == "storm"
	Roger: You see it too. The pig watches us.
else
	Roger: Are you well, archivist?

- Yes. The pig is a sign. [if EmotionManager.get_mood() in ["bright", "storm"]] => agree
- It is only junk. => deny

~ agree
do EmotionManager.shift("energy", 15)
do TimeManager.advance(20)
=> END
```

To check or trigger story events and evidences in a dialogue (every ID must exist in `data/events.json` or `data/evidence.json`):

```
do EventManager.set_event("pile_filed")
do EvidenceManager.discover_evidence("harvest_flyer")

- Ask about the flyer [if EvidenceManager.check_evidence_found("harvest_flyer") and not EvidenceManager.check_evidence_npc("ROGER", "harvest_flyer")]
	Jolly Roger: That paper? Just the Mayor celebrating his successfull love life.
	do EvidenceManager.discuss_evidence("ROGER", "harvest_flyer")
- Calm down the Mayor [if EventManager.check_event("pile_filed")]
	Roger: Now that is what I call a clean desk!
```

Dialogue files ask only for the mood **name**. The thresholds stay in `EmotionManager`. The files in `dialogue/test/` are tests.

### Add a new screen

1. Make the scene in `scenes/ui/`.
2. In the UI root script: `UiManager.register_screen(&"my_screen", $MyScreen)`.
3. Add its rule in `UiManager._apply_state()`.

### Save new data

The prototype does not save (see "Prototype" below). Use these steps after the prototype.

1. Give your script `get_save_data() -> Dictionary` and `load_save_data(data)`.
2. Add one line in `SaveManager.save()` and one line in `SaveManager.load_game()`.
3. Change `SAVE_VERSION` if old saves are no longer valid.

### Use a tween

Do not call `create_tween()` before you know that you will add at least one tweener. An empty tween gives the error "started with no Tweeners".

---

## 6. Debug panel

Press **F1** in any scene. It shows the state, the mood, the Distortion level, the day and the time. It has buttons to change the energy value and to move the clock (`+10 min`, `+60 min`, `+1 day`). The list **Events** has one tick box for each story event of `data/events.json`: a tick sets the event to true. Use it to test a door, an NPC row or a trigger with no need to play the dialogue that sets the event. The last lines show each NPC: `here` (in this level), `away` (its place is in another level), `waits` (it comes when the camera does not show its place) or `no row`, with the place and the title (`town_shelter_front > busy`). `next:` is the row that the NPC gets at the next level load. It is an autoload, so you do not add it to a scene. It does not exist in a release build.

In a debug build, `GameManager` starts a new game when it loads, and this deletes the save file.

---

## 7. Code style

- Use **static types**: `var day: int = 1`, `func advance(amount: int) -> void:`.
  The script editor of Godot marks a variable, a parameter or a function with no type with a yellow warning (project setting `debug/gdscript/warnings/untyped_declaration`, level "Warn"). The game still runs. The plugins in `addons/` are not checked.
- Use `##` for documentation comments on public functions and signals.
- Use tabs, not spaces.
- Start private names with `_`: `_recalculate()`.
- Name signals in the past tense: `mood_changed`.
- Do not use `class_name` in an autoload script.
- Keep functions short. If a function has more than about 30 lines, split it.

---
## 8. Dialogues and emotions

### Overview

- **Use `shift()` for the answers only.** The character's own push (barista, love interest) lives in `EmotionImpact`. The dialogue can still decide how big it is and which lines give it, but with tags. See "Character pushes" below.
- **Dialogue files:** `dialogue/` has 4 folders (D79). The file names are in lower case, with `_` and no spaces.
  - `characters/<name>/`: the talks with a person (`roger`, `neha`, `chris`, `mayor`, `pr_agent`).
  - `places/<place>/`: the objects, the doors and the thoughts of one place (`home`, `town_hall`, `neon_padma`, `roger_shelter`).
  - `thoughts/`: thoughts of the MC that do not belong to one place.
  - `test/`: test files. The game does not use them.
  - A dialogue path is plain text in the scenes, in other dialogue files (`import`) and in `project.godot`. Godot does not change it when a file moves outside the editor. Move a dialogue file in the Godot FileSystem dock, or search the project for the old path.
- **Emotions:** `core/emotion_manager.gd` (autoload `EmotionManager`). It is the only script that changes emotion values.
- **Character push:** the `EmotionImpact` component in `scenes/components/emotion_impact/`. It is a child node of each NPC.

### The hidden emotions

Four hidden axes make one number, the **mental state** (-1 to 1). The mental state gives the mood. Dereism gives the Distortion level. The player never sees these numbers.

| Axis | Range | Meaning |
| --- | --- | --- |
| `energy` | -1 to 1 | Low (towards fog) or high (towards storm). Weight 0.5. |
| `self_perception` | -1 to 1 | Self-esteem. With energy, it gives the side (fog or storm). |
| `dereism` | 0 to 1 | Loss of contact with reality. Weight 0.35. Gives the Distortion level. |
| `paranoia` | 0 to 1 | Fear of being watched. Weight 0.15. |

The side is the sign of `self_perception + energy`. Then:

    intensity    = 0.5 * side * energy * |energy| + 0.35 * dereism + 0.15 * paranoia^2   (0 to 1)
    mental state = side * intensity

| Mental state | Mood |
| --- | --- |
| -1 to -0.5 | `fog` (below -0.75: Echo zone, see `is_echo_zone()`) |
| -0.5 to -0.25 | `overcast` |
| -0.25 to 0.25 | `clear` |
| 0.25 to 0.5 | `bright` |
| 0.5 to 1 | `storm` (above 0.75: Echo zone, see `is_echo_zone()`) |

- **Distortion** exists only in fog and storm: dereism 0.25 gives 1, 0.5 gives 2, 0.75 gives 3. In the other moods it is 0.
- The weights and thresholds live only in `emotion_manager.gd`. A dialogue never repeats them.

### Change emotions from a dialogue

Put `do EmotionManager.shift("axis", amount)` under an answer, one tab in, before the reply. It adds `amount` to that axis. The value stays inside the axis range.

    - Are you threatening me?
    	do EmotionManager.shift("paranoia", 0.3)
    	do EmotionManager.shift("energy", 0.2)
    	Mayor: I would never...

- **Use small numbers.** The axes go from -1 to 1, so 0.1 to 0.3 per answer is a normal push. `shift("energy", 15)` (the example in "Write a dialogue") uses the old scale.
- **Use the exact axis names:** `energy`, `self_perception`, `dereism`, `paranoia`. A wrong name does nothing.
- **Dereism and paranoia stop at 0.** A negative push only brings them back towards 0.
- **Push in the dialogue only for the answer.** The character's own push (barista, love interest) goes in `EmotionImpact`, not in the file (see "Character pushes" below).
- The mood changes at once after a `shift`. The screen filter can change while the dialogue is open.

### Character pushes: `EmotionImpact`

Talking to a character always gives that character's own push on one axis, usually energy. It doesn't matter what the player answers. The push lives in an `EmotionImpact` node in the NPC scene, and you always need that node, because the axis and the mode are set only there.

**Rule: energy is a fixed value for each character. All other axes come only from the dialogues.**

- **Energy** gets one fixed value per character, in its `EmotionImpact`. We tune it once the real dialogues are in.
- **Self-perception, dereism and paranoia** have no fixed value. Only the answers change them, with `do EmotionManager.shift(...)` in the `.dialogue` file.

| Character | Axis | Amount | Mode | Timing | Note |
| --- | --- | --- | --- | --- | --- |
| Neha (barista) | energy | 0.4 | `REGULATE` | `DURING` | Brings the player back towards clear. |
| Roger | energy | 0.8 | `ADD` | `DURING` (steps 3) | His day 1 dialogues use `[#push]` tags. |
| PR Agent (LI 1) | energy | to decide | to decide | | |
| Contractor (LI 2) | energy | to decide | | | No NPC in the town yet. |
| Mayor | energy | to decide | | | |


| Mode | What it does |
| --- | --- |
| `ADD` | Adds `amount` with its sign. |
| `FOLLOW` | Pushes further where the value already is: 0 or more goes up, below 0 goes down. |
| `REGULATE` | Bright or storm: the value goes down. Overcast or fog: it goes up. Clear: nothing. |

| Timing | When the push comes |
| --- | --- |
| `AFTER` (default) | All at once when the dialogue ends. |
| `DURING` | Starts after the player's first answer, then `amount / steps` per line. Whatever is left comes at the end, so you always get the full `amount`. |
| `LINES` | Only on this character's lines, an equal part each. Set **Character name** exactly as it's written before the colon. |

The Inspector timing only matters when the dialogue has no `[#push]` tag.

#### Set the push from the dialogue

Writers can pick the total and the lines that push, with a tag at the end of the line:

| Tag | Where | What it does |
| --- | --- | --- |
| `[#impact=0.3 \example]` | First line | Total for this talk, instead of **Amount**. Same axis and mode. |
| `[#push]` | Any line | This line gives an equal part. |
| `[#push=0.3]` | Any line | This line gives exactly 0.3. |

    Roger: Ten years I sat at that desk, kid. [#push=0.4]
    Roger: Then I read one page I shouldn't have. [#push]

If there's at least one `[#push]`, only tagged lines push and the Inspector timing is ignored. If there are none, `[#impact=...]` just changes the total, and the Inspector timing still decides when it comes.

**How it's split.** A tagged line gives its part when it shows up. A `[#push]` line gives:

    part = (rest of the total - fixed values still to come) / (1 + [#push] lines still to come)

We can't know in advance which branch the player takes, so "still to come" is a guess: the average of the branches (`DialogueLineCounter`, in `dialogue_line_counter.gd`). It's redone at every line. Whatever is left arrives when the dialogue ends, so the total always comes out exact.

Example: total 0.8, one line with `[#push=0.3]`, one with `[#push=0.4]`, about seven with `[#push]`. The fixed ones take 0.7 and the seven share the last 0.1, roughly 0.014 each. High fixed values leave almost nothing for the rest.

**Watch out:**

1. A line pushes after its answers are checked. The game looks at the conditions on the answers under a line first, then gives that line's push. If you want a push to change the mood of a menu (and so which answers are grey), tag an earlier line.
2. Tags count for the whole talk, imported files included. Counting starts from the file set in the `InteractionComponent`. If that file imports a dialogue with `[#push]`, the character's other dialogues with no tags give their whole push at the end.
3. The `shift()` lines in the answers add up on top. The push is the character, the shifts are what the player picks.

**Check it:** press F1. Under "Pushes" you'll see the last ones: who, which line, how much, why, and the running total. The same lines show up in Godot's Output panel, starting with `[EmotionImpact]`.

To add one:

1. Open the NPC scene.
2. Add a child node `EmotionImpact`.
3. Set **Interaction** to the NPC's `InteractionComponent`.
4. Set **Axis**, **Amount**, **Mode** and **Timing** in the Inspector. For `LINES`, set **Character name** too.

---
## 9. Git

- **Each person owns a folder.** Ask the owner before you change a file in their folder.
- **Do not edit the same `.tscn` file at the same time.** Say in the group chat when you take a scene.
- **Use small commits and short branches.** Merge into `main` often.
- **Do not commit** the `.godot/` folder.
- A new autoload, a new signal or a change in `project.godot` needs the lead. Tell the team.
- If you pull a change in `project.godot`, reload the project (*Project → Reload Current Project*).

---

# PROTOTYPE (December 6)

Proposed in the group chat on 2026-11-25. Wait for the team to agree (see `documents/decisions.md`, D23 to D26).

- **Goal:** day 1 of the story, playable from start to end.
- **Why:** the full game is one in-game week (about 2 to 6 hours). The prototype needs only day 1. The time goes into dialogues and story, as the professors said.
- **Places:** home, Town Hall, Neon Padma, Roger's shelter, and the streets with a part of the town outside.
- **One scene:** all places are in one town scene (see section 4). There is no level loading.
- **No save:** the prototype does not save or load.
- **No NPC schedules:** put each NPC where it is on day 1. If an NPC moves, use one instance for each place and a `ConditionGate` with hours. Roger does not follow this rule from 2026-12-09: he uses the `NpcDirector` (D78).
- **Rule:** make a system only if the game uses it 3 or more times. Otherwise, use an `if` in the `.dialogue` file or a `ConditionGate`.

The cut systems are not lost. We can add them after the prototype.

# TASKS

Each task is one unit of work for **one** programmer. The status is on the Figma board.

The column "Prototype" shows what the prototype needs:

| Value | Meaning |
| --- | --- |
| Done | The code exists. |
| Needed | The prototype needs it. |
| Smaller | The prototype needs a small version. See the task text. |
| After | Not in the prototype. |
| Ask | Not decided yet. Ask the team. |

| ID | Task | Main folder | Prototype |
| --- | --- | --- | --- |
| T00 | Foundation | `core/`, `project.godot` | Done |
| T01 | Debug panel | `core/debug_panel/` | Done |
| T02 | Dialogue balloon | `scenes/ui/dialogue_ui/` | Needed |
| T03 | Player and movement | `scenes/characters/player/` | Done |
| T04 | Isometric camera rig | `scenes/camera/` | Ask |
| T05 | Painterly shader and mood presets | `art/shaders/`, `data/moods/` | Ask |
| T06 | Interaction system | `scenes/components/interactables/` | Done |
| T07 | NPC schedules | `scenes/characters/npcs/`, `data/` | After |
| T08 | World greybox and locations | `scenes/world/` | Smaller |
| T09 | HUD and menus | `scenes/ui/` | Done |
| T10 | Distortion effects | `art/shaders/` | Done |
| T11 | Echoes | `scenes/components/echoes/` | Ask |
| T12 | Sensitive objects | `scenes/components/sensitive/` | Ask |
| T13 | Audio: stems, tuning, effects | `audio/`, `core/audio_manager.gd` | Ask |
| T14 | Save and load completion | `core/save_manager.gd` | After |
| T15 | Story flags | `core/` | Smaller |
| T16 | Vertical slice: one full in-game day | everyone | Needed (this is the prototype) |
| T17 | Build, export and playtest | `export_presets.cfg` | Ask |
| T18 | Dialogues: Locations' observation | `dialogue/` | Ask |
| T19 | Dialogues: Neha Sharma | `dialogue/` | Ask |
| T20 | Dialogues: Chris MacLean | `dialogue/` | Done |
| T21 | Dialogues: Jolly Roger | `dialogue/` | Ask |
| T22 | Journal UI | `scenes/ui` | Smaller |
| T23 | Interactive evidences | `scenes/world/props` | Smaller |
| T24 | Title art and evidences art | `art/` | Ask |

**T02 Dialogue balloon.** A custom balloon for the Dialogue Manager plugin, in the style of Disco Elysium: a scrolling log, inner voices, numbered choices, locked choices, a theme that follows the mood. It opens only through `GameManager.start_dialogue()`. If the plugin does not send `dialogue_ended`, the balloon calls `GameManager.end_dialogue()` when it closes. It may call `GameManager.on_choice_made()` after each choice (autosave). It must stop its own input, so a click on it does not reach the world.

**T03 Player and movement.** WASD movement and the click walk (a left click on the ground, an object or a person), in `EXPLORATION` only. The player walks (1.35 m/s), and jogs with Shift or a double click (4.0 m/s). No sprint. Contract: group `player`, and the click walk functions `walk_to()`, `approach()`, `cancel_actions()` and `has_actions()`.

**T04 Camera rig.** A fixed-angle isometric camera that follows a target. It reacts to `mood_changed`: in Storm it sways a little, in Fog it moves back. Now the camera is a child of the player, with `scenes/camera/player_camera.gd` (Disco Elysium style): the mouse wheel zooms, and the camera moves a little toward the mouse when the mouse leaves the screen centre. Both only in `EXPLORATION`. The script only moves the camera, it never turns it. If the rig becomes separate, the player movement code (which reads the camera direction) must change too.

**T05 Shader and mood presets.** The five painted looks with **one** shader. A `MoodPreset` Resource with five `.tres` files. An `EnvironmentController` listens to `mood_changed` and tweens the values in 1 to 2 seconds. `MoodPreset` fields: `mood`, `hue_shift`, `saturation`, `value`, `palette`, `brush_size`, `light_color`, `light_energy`, `fog_density`, `camera_sway`, `camera_distance`, `ui_theme`. The game must stay at 60 FPS on a normal laptop.

**T06 Interaction system.** The `InteractionComponent` (see section 5). Contract: `dialogue_resource`, `dialogue_title`, the signal `interacted`, `block()`, `unblock()` and `is_available()`.

**T07 NPC schedules.** `NpcData` (`id`, `display_name`, `portrait`, list of `ScheduleEntry`). `ScheduleEntry` has `start_hour`, `end_hour` and `spot_id`. A `ScheduleComponent` on the NPC finds the active entry with `TimeManager.is_between()` and puts the NPC at the matching spot (`Marker3D` in the group `spots`). With no active entry, it calls `block(&"schedule")` on the `InteractionComponent`. (A `ConditionGate` with hours can do the simple cases.) The NPC changes place only through one function (`go_to_spot()`). Schedules are `.tres` files.
*Prototype: not needed. Put one NPC instance in each place, with a `ConditionGate` for the hours.*
*Status (2026-12-09): the 4 NPCs use the `NpcDirector` (D78, D80, branch `t07-npc-director`). The text above is the old plan. The design `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` replaces `ScheduleEntry`, `ScheduleComponent` and the group `spots` with `NpcAppearance`, `NpcDirector` and the group `npc_spots`.*

**T08 World greybox.** A walkable town made of boxes: Town Hall with archive, Square, Neon Padma, Park and shelter, protagonist's home, two stores. Each place has a `Location` node with a `LocationData` Resource (`id`, `open_hour`, `close_hour`), and `is_open()` reads `TimeManager`. The scene holds the `spots` markers for T07. Keep node names stable.
*Prototype: one town scene (`scenes/world/town.tscn`) with home, Town Hall, Neon Padma, Roger's shelter, the streets and a part of the town outside (see section 4). Each place is a sub-scene. Not needed yet: `LocationData` and the `spots` markers. Open map (no doors).*
*Status (2026-11-25): the greybox exists. It has the town, the 4 places, the 4 test NPCs (`scenes/characters/npcs/`) and test items that use the dialogues in `dialogue/test_characters/`.*

**T09 HUD and menus.** The HUD clock listens to `time_changed`. The main menu has New Game, Continue (disabled without a save) and Quit. The pause menu has Resume and Back to menu (`process_mode` = "When Paused"). All screens register with `UiManager`. This task also makes the real `Main` scene.
*Prototype: there is no save, so the main menu has no Continue button (New Game and Quit only).*

**T10 Distortion effects.** The three visual levels from the GDD, driven by `distortion_changed`. Level 1: small anomalies (a signal for T11 and T12). Level 2: the room sways or tilts. Level 3: the scene breaks into fragments. Level 0 costs nothing.

**T11 Echoes.** Things the player sees that are not real. The tone follows the mood. An `EchoSpot` marker holds `echo_scene`, a `mood` filter and `min_distortion`. (A `ConditionGate` can do the mood and Distortion filter.) An Echo appears or disappears only outside the camera view, or after a dialogue. This task makes the reusable node `OffscreenSwapper` for this rule.

**T12 Sensitive objects.** The window, the mirror and the door. Each has an `InteractionComponent` and a `MoodVariants` component. `MoodVariants` holds a Resource that maps each mood (and Distortion level) to a dialogue title, a description and a visual variant. In Fog and Storm the object shows an Echo. Changes use `OffscreenSwapper`.

**T13 Audio.** Real stems in `AudioManager`, loops, the `MOOD_VOLUMES_DB` table, and `play_sfx(name)`. Fix the tween error in `_apply_mood()` first.

**T14 Save and load.** Add story flags, NPC state, player position and Dialogue Manager variables. Connect the autosave. Handle a broken save file with no crash. Autosave only: no manual save and no second slot.
*Prototype: not needed. The prototype does not save. The dialogue balloon must not call `GameManager.on_choice_made()`, because that function saves.*

**T15 Story flags.** One place for story facts. Write a half-page proposal first. The lead approves it, because it may add an autoload. Suggested API: `set_flag()`, `has_flag()`, the signal `flag_changed`, `get_save_data()` and `load_save_data()`.
For name coherence, current APIs: `set_event()`, `check_event()` and `event_changed()`

**T16 Vertical slice.** One complete in-game day with Roger, Neha and the Mayor, and at least three moods. A new player must be able to play it with no crash.
*Prototype: this is the prototype. Day 1, ready on December 6.*

**T17 Build and playtest.** Export presets for Windows and Linux, a test on a clean computer, and a playtest with someone outside the team.

**T18 - T21 Dialogues.** A first partial draft of the dialogues with 3 characters and observations about the surroundings.

**T22 Journal UI.** Opened/closed with Tab in `EXPLORATION` (or closed with Esc), pauses the tree via `GameManager.State.JOURNAL`. Displays an index of discovered clues and two-page spreads with clickable evidence photos (re-examining in a new mood logs and types out the new thought via `EvidenceManager`).

**T23 Interactive evidences.**  For the prototype a couple of props that can be collected or photographed and put into the journal with MC's thoughts.
*Thoughts are stacked based on MC actions, such as talking with someone about it or observing the evidence in a new mood.*

**T24 Title and evidence's art.** 5 different title art, each for mood. Evidences (for the prototype, a flyer and two photos, one portraying a list of names and one about G.E.R.D.A.) are mostly photographs of objects.
