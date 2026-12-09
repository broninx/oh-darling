# Move Marker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task (CLAUDE.md: no subagent skills unless the user asks). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show an icon in the cursor style on the ground at the target of a click walk.

**Architecture:** A `Sprite3D` component (`MoveMarker`) lies flat on the ground. It is a child of `player.tscn` with `top_level` on. `player.gd` shows it after a ground click and hides it when the action queue is empty or replaced.

**Tech Stack:** Godot 4.7, typed GDScript, Compatibility renderer, one SVG texture.

**Spec:** `docs/superpowers/specs/2026-12-08-move-marker-design.md`

## Global Constraints

- Colours: cream `#F1EFE8`, dark `#2C2C2A`, gold `#FAC775`.
- Built-in nodes only (`Sprite3D`). No shader, no physics body, no autoload, no change to `project.godot`.
- Static types, tabs, `snake_case`, private names start with `_`, a banner comment at the top of the component.
- No `get_parent()` in the component. No `create_tween()` without a tweener (D21).
- Branch `move-marker`. No commit until Daniel asks.
- All paths below are under `oh-darling/`.

## Review Focus

- A second click during the fade: the marker must show again at the new point, fully visible.
- A click on an object while the marker shows: the marker must hide.
- A dialogue or a pause during the walk: the marker must hide.
- A scene that inherits `player.tscn` (graphics demo, benchmark): the marker must not show at the origin at the start.
- The shadow copy of the picture must be at the lower right of the screen (the camera looks from the south-east).

---

### Task 1: The `MoveMarker` component and its picture

**Files:**
- Create: `art/ui_components/cursors/move_marker.svg`
- Create: `scenes/components/move_marker/move_marker.gd`
- Create: `scenes/components/move_marker/move_marker.tscn`
- Test: `scenes/test/_tmp_move_marker/test_marker.gd` and `.tscn` (temporary)

**Interfaces:**
- Produces: `class_name MoveMarker extends Sprite3D` with `show_at(point: Vector3) -> void`, `hide_marker() -> void`, and the exports `size: float = 0.6`, `lift: float = 0.03`, `pop_time: float = 0.15`, `fade_time: float = 0.2`.

- [ ] **Step 1: Write the failing test.** The scene instances `move_marker.tscn` and asserts:
  - after `_ready()`: `visible == false`
  - after `show_at(Vector3(2, 0, 3))`: `visible == true`, `global_position` is `(2, 0.03, 3)`, `modulate.a == 1.0`
  - after `hide_marker()` and `fade_time + 0.1` s: `visible == false`
  - `hide_marker()`, then `show_at(Vector3(5, 0, 5))` at once, then `fade_time + 0.1` s: `visible == true`, `modulate.a == 1.0`
  - It prints `MARKER TEST PASS` or `MARKER TEST FAIL: <reason>` and quits.
- [ ] **Step 2: Run it.** `godot --headless --path oh-darling res://scenes/test/_tmp_move_marker/test_marker.tscn`. Expected: an error, the scene `move_marker.tscn` does not exist.
- [ ] **Step 3: Draw `move_marker.svg`.** 128 x 128 px, `viewBox` 64. A square ring centred at (32, 32): outer side 40, band 10, cream fill, dark line. A gold square of side 8 in the centre, dark line. A dark copy of both, moved +5 on X only (world +X is the lower right of the screen).
- [ ] **Step 4: Write `move_marker.gd` and `move_marker.tscn`.** In `_ready()`: `top_level = true`, `visible = false`, `pixel_size = size / texture width`. The scene sets `axis` Y, `shaded` off, `cast_shadow` off. `show_at` stops the running tween, sets the position (point + up x `lift`), alpha 1, and tweens `scale` from 0.6 to 1.0 in `pop_time`. `hide_marker` tweens `modulate:a` to 0 in `fade_time`, then sets `visible = false`; it does nothing if the marker is hidden or already fades.
- [ ] **Step 5: Run the import and the test.** Expected: `MARKER TEST PASS`.
- [ ] **Step 6: Look at the picture.** Run a windowed scene with the player camera transform and the marker on a grey floor, save the viewport to a PNG in the scratchpad, and check the diamond shape and the shadow side.

### Task 2: The player shows and hides the marker

**Files:**
- Modify: `scenes/characters/player/player.tscn` (one instance, node name `MoveMarker`)
- Modify: `scenes/characters/player/player.gd` (`_walk_to_click`, `_set_actions`, `cancel_actions`, the idle branch of `_physics_process`, the banner)
- Test: `scenes/test/_tmp_move_marker/test_player.gd` and `.tscn` (temporary)

**Interfaces:**
- Consumes: `MoveMarker.show_at(point: Vector3)`, `MoveMarker.hide_marker()`.

- [ ] **Step 1: Write the failing test.** The scene has a floor (`StaticBody3D`, box 20 x 0.2 x 20, top at y = 0) and an instance of `player.tscn` at the origin. In `EXPLORATION`, after 3 physics frames:
  - at the start: `$Player/MoveMarker.visible == false`
  - `player._walk_to_click(camera.unproject_position(Vector3(3, 0, 0)))`: marker visible, flat distance to `(3, 0, 0)` below 0.05
  - `player.cancel_actions()`, wait `fade_time + 0.1` s: marker not visible
  - click again, then wait until `has_actions()` is false (10 s limit), then `fade_time + 0.1` s: marker not visible, and the player is within 0.3 m of the point
  - click, then `player.walk_to(Vector3(-2, 0, 0))` (a queue that replaces the click, as `approach()` does), wait: marker not visible
  - click, then `GameManager` leaves `EXPLORATION` (the pause): marker not visible after the wait
  - It prints `PLAYER TEST PASS` or `PLAYER TEST FAIL: <reason>` and quits.
- [ ] **Step 2: Run it.** Expected: FAIL, the node `MoveMarker` does not exist.
- [ ] **Step 3: Add the instance to `player.tscn`** (an `ext_resource` and one node line, no node references).
- [ ] **Step 4: Change `player.gd`.** `_walk_to_click` calls `show_at(point)` after `walk_to(point)`. `_set_actions` and `cancel_actions` call `hide_marker()`. The idle branch of `_physics_process` calls `hide_marker()`. Add the marker to the banner.
- [ ] **Step 5: Run both tests.** Expected: `MARKER TEST PASS` and `PLAYER TEST PASS`.

### Task 3: Clean up and check

- [ ] **Step 1:** Delete `scenes/test/_tmp_move_marker/`.
- [ ] **Step 2:** Run `godot --headless --import` and `godot --headless --quit` in `oh-darling/`. Expected: no script error and no new warning.
- [ ] **Step 3:** Add the entry D72 to `documents/decisions.md` (check that D72 is free).
- [ ] **Step 4:** Ask Daniel to press Play and to click the ground.
