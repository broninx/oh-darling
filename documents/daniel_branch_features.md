# Branch `daniel`: feature list

This branch is experimental. This file lists the features that are only on this branch.
It is short on purpose. The reasons and the test results are in `documents/decisions.md` (the D number of each feature).

Last update: 2026-12-08.

| # | Feature | Decision | Status |
| --- | --- | --- | --- |
| 1 | Semi-fixed camera | D68 | In code. Play test: the dialogue framing was corrected one time. |
| 2 | Dialogue balloon animations | D69 | In code. Play test: not reported yet. |
| 3 | The MC looks at the cursor | D70 | In code. Play test: the turn was corrected one time. |
| 4 | Game cursor (wedge, eye, pointer hand, gold highlight wedge) | D71 | In code. Play test: not reported yet. |

## 1. Semi-fixed camera (D68)

- **What:** each place has one fixed zoom. The wheel changes it only a little. The camera zooms in and centres in a dialogue, and opens a little when the player moves.
- **Files:** `scenes/camera/player_camera.gd`, `scenes/camera/camera_preset.gd`, `scenes/components/camera_zone/`, `data/camera/*.tres`.
- **How to use:**
  - A new place: add a `CameraZone` (`Area3D` with a shape) to the level and give it a `CameraPreset`. If zones overlap, the highest `camera_priority` wins.
  - A new look for a place: make a `.tres` in `data/camera/` (`zoom`, `wheel_in`, `wheel_out`, `look_distance`).
  - Other code talks to the camera through the group `player_camera`: `enter_zone()`, `leave_zone()`, `set_dialogue_focus(point)`, `jump_to_game_view()`.
- **Know this:**
  - The zoom is a product of layers: `preset x wheel x movement x dialogue`. A new camera feature is one more factor, or one more field in `CameraPreset`.
  - `dialogue_box_width` (0.4) on the camera must follow the layout of the dialogue balloon. If the panel changes its width, change this value.
  - `walk_speed` and `jog_speed` on the camera must follow `SPEED` and `JOG_SPEED` in `player.gd`.
  - The exports `zoom_min`, `zoom_max` and `look_distance` of the camera are gone.
- **Shared files changed:** `interaction_component.gd` (it gives the camera the centre of the clicked object), the 4 interior levels (8 `CameraZone` nodes).

## 2. Dialogue balloon animations (D69)

- **What:** the balloon slides in and out, new lines and options fade in, the log glides, the portrait dips when the speaker changes. All are short (0.08 to 0.18 s).
- **Files:** `scenes/ui/dialogue_ui/dialogue_balloon.gd` only. The `.tscn` did not change.
- **How to use:** the exports are in the group "Animation" of the balloon. A time of 0 turns that animation off.
- **Know this:**
  - It works for every dialogue and every thought, because all open through `GameManager.start_dialogue()`.
  - The close calls `GameManager.end_dialogue()` first. The balloon is freed `close_time` later. So for a short time the state is `EXPLORATION` and the old balloon is still in the tree. It takes no input then.
  - The slide moves the `offset` of the `CanvasLayer`. Do not use `offset` of the balloon for other things.
  - The open tween starts two frames late, because the first frame of the balloon can be long.
- **Shared files changed:** `dialogue_balloon.gd` (T02).

## 3. The MC looks at the cursor (D70)

- **What:** the head turns to the cursor up to 60 degrees. If the cursor is farther to the side and calm, the whole model turns, with a slow start, a slow stop and steps.
- **Files:** `scenes/components/head_look/` (`HeadLook`), `scenes/components/character_model/character_model.gd`, `scenes/characters/player/player.tscn` (node `HeadLook`).
- **How to use:**
  - Another character: add `head_look.tscn` to its scene and set `model` to its `CharacterModel` in the Inspector. The skeleton must have a bone named `head` (or set `bone_name`).
  - Tuning: `HeadLook`, groups "Head" and "Body". The steps: `Model`, group "Turn in place".
- **Know this:**
  - No new animation. It uses the built-in `LookAtModifier3D`, added to the skeleton when the game starts. It is not in the scene file.
  - No clip for a turn in place exists. The steps are the walk clip, blended in by the turn speed. The feet can slide a little.
  - `CharacterModel` has two new public functions: `get_speed()` (the real speed, not the blend value) and `turn(angle, delta)`. `HeadLook` calls `turn()` in each frame.
  - It works only in `EXPLORATION`. In other states the head goes back to forward.
  - Not tested: the head while the MC walks.
- **Shared files changed:** `character_model.gd` (all characters use it, the NPCs do not call the new functions), `player.tscn` (T03).

## 4. Game cursor (D71)

- **What:** the mouse cursor is a wedge with a hard shadow. On an object that the player can use now, it becomes a diamond eye. Where the system shows a pointing hand (dialogue options, buttons), it is a hand in the same style. While the player holds the highlight key (Ctrl or the right mouse button), the wedge becomes gold.
- **Files:** `scenes/ui/game_cursor/` (`GameCursor`), `art/ui_components/cursors/cursor_normal.svg` and `cursor_hover.svg`.
- **How to use:**
  - One `game_cursor.tscn` in the main scene. A scene without it uses the system cursor.
  - A new look: edit the SVG files, or set other textures and hotspots on `GameCursor` in the Inspector.
  - Other code that wants the hover cursor: `get_tree().call_group(&"game_cursor", &"set_hover", get_instance_id(), true)`, and `false` to give it back.
- **Know this:**
  - It uses the built-in `Input.set_custom_mouse_cursor()`. The hover cursor replaces the picture of the arrow shape.
  - The hand replaces the picture of the shape `CURSOR_POINTING_HAND`. A `Control` with that cursor shape gets it. The other shapes are system cursors.
  - The gold wedge shows only in `EXPLORATION`, and the eye wins on a usable object. `GameCursor` reads the action `highlight_interactables` by itself.
  - `InteractionComponent` asks for the hover cursor with the rules of the hover overlay (state, blocks, range).
  - A source that leaves the tree must give the hover back. `InteractionComponent` does it.
  - The pictures are 32 px. Not tested: the web build, a HiDPI screen.
- **Shared files changed:** `interaction_component.gd` (T06), `town_v4.tscn` (one new node, `GameCursor`).

## Rules for this file

- Add a feature when it is in the code of this branch. Update its status after a Play test.
- Keep each feature short: what, files, how to use, know this, shared files changed.
- When a feature goes to `main`, move its line to a section "Merged" with the date and the pull request.
