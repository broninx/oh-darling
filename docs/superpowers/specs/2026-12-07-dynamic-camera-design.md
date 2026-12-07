# Dynamic camera: design

Date: 2026-12-07. Branch: `daniel` (experimental). Task area: T04 (camera).
Status: waiting for approval.

## 1. Intent

The camera frames the game by itself. The player does not manage it.

- Each situation (outside, a room, a dialogue) has one fixed zoom that the designer chooses.
- The player can change the zoom with the mouse wheel, but only a little around that fixed zoom ("semi-fixed").
- The camera reacts to what happens: a dialogue, a small room, a jog.
- More camera features come later. A new feature must not change old code.

## 2. Goals, non-goals, anti-goals

**Goals**

1. In a dialogue, the camera centres between the player and the clicked NPC or object, and zooms in.
2. In an interior, the camera zooms in. Each interior has a zoom for its size. All interiors get it: home (2 floors), pub, Town Hall (3 floors and the archive), Roger's shelter.
3. When the player leaves an interior, the camera zooms out to the outside zoom.
4. When the player walks or jogs, the view opens a little.
5. The wheel zoom works only in a small range around the fixed zoom.
6. All values are data: exports and `.tres` files (D08).

**Non-goals (not in this work)**

- Camera rotation. The camera never turns (D17, D31: the player movement reads its direction).
- Fading walls or buildings between the camera and the player.
- Camera shake, cut-scene shots, mood effects (GDD: storm sway, fog pull-back).
- Saving the wheel choice (the prototype does not save, D25).
- New behaviour for the perspective projection. The old perspective path stays, but only the orthographic camera is tested.

**Anti-goals (a failure, also if the code works)**

- The player or the dialogue partner goes out of the frame.
- The zoom pumps in and out when the player taps Shift or walks in short steps.
- The camera fights the wheel: the player zooms, and the camera pushes back.
- The main menu view (D58) or the start of the game (D64) looks different from today.

## 3. What exists today

- `oh-darling/scenes/camera/player_camera.gd` (`PlayerCamera`, group `player_camera`) is on the `Camera3D` child of the player. Orthographic, view height 13.6 m at zoom 1.
- Wheel zoom from 0.45 to 1.4. Mouse look offset up to 3.5 m on the ground plane, with a dead zone.
- Main menu: `menu_zoom` 5.0 with a slow zoom. `jump_to_game_view()` is called by the `LevelLoader`.
- In `DIALOGUE` the look offset stops where it is. The player can be off-centre.
- Each interior is a level (D42). Each floor has an `InteriorZone` with a box that fills the room.
- `InteractionComponent.interact()` starts the dialogue. It already calculates the centre of its target mesh.

## 4. Approaches

| # | Approach | Trade-off |
| --- | --- | --- |
| 1 | A `CameraZone` component in each room, with a `CameraPreset` file. The camera uses the preset of the zone that the player is in. | New nodes in the level scenes. Data in `.tres`. A zone can cover one floor. Easy to extend. |
| 2 | The camera reads the level path from `LevelLoader.level_changed` and has a table. | No scene changes. But data in code, one zoom for a whole level, and it needs the `LevelLoader`. |
| 3 | A zoom export on `InteriorZone`. | No new nodes. But `InteriorZone` gets a second job (D10). |

**Chosen: 1** (Daniel, 2026-12-07), for every interior. Reason: a future feature is a new field in the preset or a new zone. It follows the pattern of `AmbienceZone` and `MusicZone`.

## 5. Design

### 5.1 The zoom is a product of layers

```
zoom = preset.zoom  x  (1 + wheel)  x  (1 + move_open)  x  dialogue_factor
```

| Layer | Value | Changes when |
| --- | --- | --- |
| `preset.zoom` | The fixed zoom of the place | The player enters or leaves a `CameraZone` |
| `wheel` | From `-preset.wheel_in` to `+preset.wheel_out` | The mouse wheel, only in `EXPLORATION` |
| `move_open` | 0 at rest, `walk_open` at walk speed, `jog_open` at jog speed | The speed of the player |
| `dialogue_factor` | `dialogue_zoom` in `DIALOGUE`, else 1 | The game state |

- `wheel` is a relative value. It stays when the preset changes: "a little nearer" outside stays "a little nearer" in the pub. It is clamped again to the range of the new preset.
- The main menu does not use the layers. It uses `menu_zoom`, as today.
- Each layer has its own smooth speed. The camera shows the smoothed product.
- A future feature is one more factor in this product, or a new field in the preset.

### 5.2 `CameraPreset` (new Resource)

File: `oh-darling/scenes/camera/camera_preset.gd`, `class_name CameraPreset`.

| Field | Meaning |
| --- | --- |
| `zoom` | The fixed zoom (1 = view height 13.6 m) |
| `wheel_in` | How far the wheel zooms in (0.15 = 15%) |
| `wheel_out` | How far the wheel zooms out |
| `look_distance` | The largest mouse look offset, in metres at this zoom |

Preset files in `oh-darling/data/camera/` (first values, tune them in the Inspector):

| File | `zoom` | View height | `wheel_in` / `wheel_out` | `look_distance` | Used in |
| --- | --- | --- | --- | --- | --- |
| `outside.tres` | 1.0 | 13.6 m | 0.15 / 0.15 | 3.5 m | The default of the camera (the town) |
| `interior_large.tres` | 0.85 | 11.6 m | 0.15 / 0.10 | 2.5 m | Town Hall: 3 floors and the archive (20.8 x 14.8 m) |
| `interior_medium.tres` | 0.7 | 9.5 m | 0.15 / 0.10 | 2.0 m | Home: 2 floors (9.6 x 9.1 m). Pub (15 x 19 m) |
| `interior_small.tres` | 0.55 | 7.5 m | 0.10 / 0.10 | 1.0 m | Roger's shelter (5.2 x 4.2 m) |

### 5.3 `CameraZone` (new component)

Folder: `oh-darling/scenes/components/camera_zone/` (`camera_zone.gd`, `camera_zone.tscn`), `class_name CameraZone`, an `Area3D`.

- Exports: `preset: CameraPreset`, `priority: int = 0`.
- It needs a `CollisionShape3D` child, like `AmbienceZone`.
- `input_ray_pickable` is off (the rule of D29).
- It finds the player with the group `player`.
- Player enters: `get_tree().call_group(&"player_camera", &"enter_zone", self)`.
- Player leaves, or the zone leaves the tree (a door to another level): `leave_zone(self)`.
- It does not use `get_parent()`. It does not change game data or the state.

The camera keeps the list of the zones that the player is in. It uses the preset of the zone with the highest `priority`. With equal priority, the newest zone wins. With no zone, it uses its own `default_preset` (`outside.tres`).

One `CameraZone` for each floor, with the same box size and position as the `InteriorZone` of that floor:

| Level | Zones | Preset |
| --- | --- | --- |
| `home_interior.tscn` | `CameraZoneGround`, `CameraZoneFirst` | medium |
| `pub_interior.tscn` | `CameraZone` | medium |
| `town_hall_interior.tscn` | `CameraZoneGround`, `CameraZoneFirst`, `CameraZoneSecond`, `CameraZoneArchive` | large |
| `roger_shelter_interior.tscn` | `CameraZone` | small |

The zoom change is smooth, not a jump. A door covers the screen with paint for a short time (D56). When the paint goes away, the camera is still on its way to the new zoom. So the player sees the end of the zoom out or zoom in.

### 5.4 Dialogue

- When the state becomes `DIALOGUE`: `dialogue_factor` goes to `dialogue_zoom` (0.8), and the mouse look offset goes to zero.
- `InteractionComponent.interact()` gets one new line after `GameManager.start_dialogue()`: if the state is now `DIALOGUE`, it calls `set_dialogue_focus(point)` on the group `player_camera`. `point` is the centre of the target mesh (the same point that the range check uses).
- The camera then moves its centre to the middle between the player and `point`, on the ground plane. The move is at most `dialogue_max_offset` (4 m).
- A dialogue without a clicked object (a `DialogueTrigger`, the debug panel) has no focus. The camera centres on the player.
- When the state leaves `DIALOGUE`, the focus is removed, `dialogue_factor` goes back to 1, and the mouse look works again.
- The wheel is off in a dialogue (D07).

### 5.5 Walk and jog

- The camera finds the player with the group `player` (once) and reads the flat speed of the `CharacterBody3D` in `_process()`. The player is not a manager, so this does not break D05.
- `move_open` target: 0 below 0.3 m/s, `walk_open` (0.03) at 1.35 m/s, `jog_open` (0.08) at 4.0 m/s, linear between.
- It follows the target slowly (`move_smooth` 1.5), so a tap on Shift gives almost no change.
- It works only in `EXPLORATION`. In other states the target is 0.

### 5.6 Changes in `player_camera.gd`

- New exports: `default_preset`, group "Dialogue" (`dialogue_zoom`, `dialogue_max_offset`, `dialogue_smooth`), group "Movement" (`walk_open`, `jog_open`, `move_smooth`), `preset_smooth` (how fast the zoom goes to a new preset).
- Removed exports: `zoom_min`, `zoom_max`, `look_distance` (now in the preset). `zoom_step` becomes a step of the relative wheel value.
- New public functions: `enter_zone(zone)`, `leave_zone(zone)`, `set_dialogue_focus(point)`.
- `jump_to_game_view()` jumps to the zoom of the current preset (before: zoom 1).
- The target zoom and the target centre are calculated in small functions without side effects, so a headless test can check them.
- The banner comment is updated. The rules stay: the camera never turns, and it reads `GameManager.state` only on `state_changed`.

### 5.7 Files

| File | Change |
| --- | --- |
| `oh-darling/scenes/camera/player_camera.gd` | Changed (5.6) |
| `oh-darling/scenes/camera/camera_preset.gd` | New |
| `oh-darling/data/camera/*.tres` (4 files) | New |
| `oh-darling/scenes/components/camera_zone/` | New |
| `oh-darling/scenes/characters/player/player.tscn` | `default_preset` on the camera |
| `oh-darling/scenes/components/interactables/interaction_component.gd` | One call in `interact()` (shared component, T06) |
| The 4 interior level scenes | New `CameraZone` nodes (8 in total) |
| `documents/decisions.md` | New entry. It changes D31. |

No autoload, no signal of a manager, no `project.godot` and no Input Map change.

## 6. Constraints

- Godot 4.7, typed GDScript, tabs. No `get_parent()` in a component. No `class_name` problem: none of the new scripts is an autoload.
- The level scenes are shared files. No node reference is written by hand: a `CameraZone` has only a preset (a file) and a box shape.
- The paint strokes are in metres on the view plane (D34), so a zoom also changes the stroke size on the screen. This is the same as the wheel zoom of today. The largest game zoom is now about 1.24 (1.0 x 1.15 x 1.08), below the 1.4 that `far_view_height` expects (D58).
- The paint bake (D51) is off in all presets (D60). With the bake on, a tile is soft when the camera zooms in. An interior is now always zoomed in.

## 7. Test

- A temporary headless test scene in `oh-darling/scenes/test/_tmp_dynamic_camera/` checks: the wheel clamp, the preset of a zone (enter, leave, priority), the dialogue centre (middle point, the 4 m limit, no focus), and `move_open` at rest, walk and jog. It is written first and removed at the end.
- `godot --headless --import` and `godot --headless --quit` with no script errors.
- Daniel presses Play and checks by eye: each interior, a door in and out, a dialogue with an NPC and with an object, a jog, the wheel, the main menu and "Back to Menu".

## 8. Left to the builder

- The exact smooth speeds, and the form of the easing.
- How the `CameraZone` nodes get into the level scenes: a Godot tool script or a careful text edit.
- The number of the new entry in `documents/decisions.md`.

## 9. Calls made by Claude (not decided by Daniel)

1. The three interior sizes and their zooms (5.2). Daniel named the pub and Roger's shelter as small. The pub is 15 x 19 m, so it got "medium".
2. The wheel range of about 15%, and that the wheel choice is relative and stays between places.
3. "Opens up when exploring and running" is read as: 3% at walk speed, 8% at jog speed.
4. The dialogue zoom is 0.8 of the zoom before the dialogue, in every place.
5. The zoom change at a door is smooth, not a jump under the paint.
6. The mouse look offset stays, and is smaller in a small room.
7. A dialogue without a clicked object centres on the player.

## 10. Later (not now)

- An offset of the dialogue centre, if the dialogue balloon covers the pair.
- Zones inside the town (a narrow street, the park).
- Mood effects of the GDD (storm sway, fog pull-back) as new factors.
