# Dynamic Camera Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A semi-fixed camera: a fixed zoom for each place, a small wheel range around it, a dialogue framing between the player and the clicked object, and a small opening when the player moves.

**Architecture:** `PlayerCamera` calculates its zoom as a product of four smoothed layers (place preset, wheel, movement, dialogue). A new `CameraZone` component (an `Area3D`) in each interior floor gives the camera a `CameraPreset` file through the group `player_camera`. `InteractionComponent` gives the camera the dialogue focus point through the same group.

**Tech Stack:** Godot 4.7.2, typed GDScript, tabs. No plugin, no autoload change.

**Spec:** `docs/superpowers/specs/2026-12-07-dynamic-camera-design.md`

## Global Constraints

- All Godot paths below are relative to the project folder `oh-darling/` (`res://`).
- Godot command (not on PATH). In PowerShell, from the repository root:
  `$godot = "C:\Users\xdani\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"`
- Run the test: `& $godot --headless --path oh-darling res://scenes/test/_tmp_dynamic_camera/camera_test.tscn`
  It prints `PASS <name>` or `FAIL <name>: <detail>` for each check, then `CAMERA TEST: <n> failed`. Exit code 0 means no failure.
- Static types, tabs, `snake_case`, private names start with `_`.
- A component does not use `get_parent()`. No new autoload, no manager signal, no `project.godot` or Input Map change.
- The camera never turns. It reads `GameManager.state` only in `state_changed` (and once in `_ready()`).
- World input (the wheel) works only in `EXPLORATION`.
- No node reference (`NodePath` export) is written by hand in a `.tscn`.
- Each script starts with a banner comment in the style of the project (TASK, HOW TO USE, PUBLIC API, MUST NOT), in simple English.
- Commits: only when Daniel says so. No Claude attribution line in a commit (memory rule). Each task names its commit, but the commit waits for his OK.
- The main menu view (`menu_zoom` 5.0, `menu_smooth` 1.2, `_pull_back()`) must look the same as today.

## Review Focus

1. A zone is freed while the player is in it (a door loads another level): the camera must drop it and go to the next zone or to the default preset. Test in Task 2 (`zone_freed`).
2. Stairs teleport the player: the new zone can enter before the old zone leaves. The new zone must stay active. Test in Task 2 (`zone_order`).
3. The wheel is at its limit, then the preset changes to one with a smaller range: the wheel value is clamped. Test in Task 2 (`wheel_clamp_on_preset`).
4. The dialogue focus is at the player position (distance 0): no NaN, the offset is zero. Test in Task 3 (`focus_zero`).
5. `set_dialogue_focus()` arrives when the state is not `DIALOGUE` (a click on an object without a dialogue, a failed start): the camera ignores it. Test in Task 3 (`focus_outside_dialogue`).

---

### Task 1: `CameraPreset`, the four preset files, and `CameraZone`

**Files:**
- Create: `scenes/camera/camera_preset.gd`
- Create: `data/camera/outside.tres`, `interior_large.tres`, `interior_medium.tres`, `interior_small.tres`
- Create: `scenes/components/camera_zone/camera_zone.gd`, `camera_zone.tscn`
- Test: `scenes/test/_tmp_dynamic_camera/camera_test.gd`, `camera_test.tscn`

**Interfaces:**
- Produces:
  - `class_name CameraPreset extends Resource` with `@export` fields `zoom: float = 1.0`, `wheel_in: float = 0.15`, `wheel_out: float = 0.15`, `look_distance: float = 3.5`.
  - `class_name CameraZone extends Area3D` with `@export var preset: CameraPreset`, `@export var priority: int = 0`.
  - The zone calls `enter_zone(self)` and `leave_zone(self)` on the group `&"player_camera"`.
  - The test file has the helper `_check(name: String, ok: bool, detail: String = "") -> void` and a list of test functions that `_ready()` runs in order (awaited), then `get_tree().quit(1 if failed > 0 else 0)`.

- [ ] **Step 1: Write the failing test.** `camera_test.tscn` is one `Node` with the script. `camera_test.gd` runs:

```gdscript
func _test_presets() -> void:
	var expected: Dictionary = {
		"outside": [1.0, 0.15, 0.15, 3.5],
		"interior_large": [0.85, 0.15, 0.10, 2.5],
		"interior_medium": [0.7, 0.15, 0.10, 2.0],
		"interior_small": [0.55, 0.10, 0.10, 1.0],
	}
	for key: String in expected:
		var preset := load("res://data/camera/%s.tres" % key) as CameraPreset
		var want: Array = expected[key]
		_check("preset_" + key, preset != null
				and is_equal_approx(preset.zoom, want[0])
				and is_equal_approx(preset.wheel_in, want[1])
				and is_equal_approx(preset.wheel_out, want[2])
				and is_equal_approx(preset.look_distance, want[3]))


func _test_zone_scene() -> void:
	var zone := (load("res://scenes/components/camera_zone/camera_zone.tscn") as PackedScene).instantiate() as CameraZone
	add_child(zone)
	_check("zone_not_pickable", zone != null and not zone.input_ray_pickable)
	zone.queue_free()
```

- [ ] **Step 2: Run the test.** Expected: a parse error or FAIL, because `CameraPreset` does not exist.
- [ ] **Step 3: Write `camera_preset.gd`.** Use `@export_range` on each field (zoom 0.2 to 3.0; wheel 0.0 to 0.5; look 0.0 to 10.0 with `suffix:m`), with a `##` line for each.
- [ ] **Step 4: Write the four `.tres` files** with the values of the test (`[gd_resource type="Resource" script_class="CameraPreset" format=3]`, one `ext_resource` for the script).
- [ ] **Step 5: Write `camera_zone.gd` and `camera_zone.tscn`.** Copy the pattern of `scenes/components/ambience_zone/ambience_zone.gd`: `input_ray_pickable = false` in `_ready()`, `body_entered` / `body_exited` with the group `player`, a private `_inside` flag, and `_exit_tree()` that calls `leave_zone` if `_inside`. The `.tscn` is one `Area3D` named `CameraZone` with the script (the shape is added in each level). A `push_warning` in `_ready()` if `preset` is null.
- [ ] **Step 6: Run `& $godot --headless --path oh-darling --import`, then the test.** Expected: all `PASS`, `CAMERA TEST: 0 failed`.
- [ ] **Step 7: Commit (after Daniel's OK):** `Add CameraPreset files and the CameraZone component`

---

### Task 2: `PlayerCamera` zoom layers (preset, wheel, movement)

**Files:**
- Modify: `scenes/camera/player_camera.gd` (whole file; keep `_pull_back()` and `_target_look()` logic)
- Test: `scenes/test/_tmp_dynamic_camera/camera_test.gd`

**Interfaces:**
- Consumes: `CameraPreset`, `CameraZone` (Task 1).
- Produces (public, on `PlayerCamera`):
  - `@export var default_preset: CameraPreset = preload("res://data/camera/outside.tres")`
  - `func enter_zone(zone: CameraZone) -> void`
  - `func leave_zone(zone: CameraZone) -> void`
  - `func get_active_preset() -> CameraPreset`
  - `func nudge_wheel(direction: int) -> void` (-1 = one step in, +1 = one step out; the wheel input calls it)
  - `func get_target_zoom() -> float` (the product of the layer targets, not smoothed; not valid in the main menu)
  - `static func move_open_for_speed(speed: float, walk_speed: float, jog_speed: float, walk_open: float, jog_open: float) -> float`
  - `func jump_to_game_view() -> void` (exists; new meaning below)
- Exports. Removed: `zoom_min`, `zoom_max`, `look_distance`. Kept: `zoom_step` (default 0.05, a step of the relative wheel value), `zoom_smooth` 8.0, `look_dead_zone`, `look_smooth`, `menu_zoom`, `menu_smooth`. New: `preset_smooth: float = 2.0`; group "Movement": `walk_speed: float = 1.35`, `jog_speed: float = 4.0`, `walk_open: float = 0.03`, `jog_open: float = 0.08`, `move_smooth: float = 1.5`.

- [ ] **Step 1: Write the failing tests.** The test makes its camera like this (helper `_make_camera() -> PlayerCamera`): instance `res://scenes/characters/player/player.tscn`, call `set_physics_process(false)` on it, add it, return its `Camera3D` child as `PlayerCamera`. Zones for tests are `CameraZone.new()` with a preset and a priority, added as children of the test node (no shape, no physics).

```gdscript
func _test_layers() -> void:
	var cam: PlayerCamera = _make_camera()
	var small := load("res://data/camera/interior_small.tres") as CameraPreset
	var large := load("res://data/camera/interior_large.tres") as CameraPreset
	_check("default_preset", is_equal_approx(cam.get_target_zoom(), 1.0))

	# Wheel: clamped to the range of the preset (outside: 0.15 in, 0.15 out).
	for i: int in 20:
		cam.nudge_wheel(1)
	_check("wheel_out_limit", is_equal_approx(cam.get_target_zoom(), 1.15))
	for i: int in 40:
		cam.nudge_wheel(-1)
	_check("wheel_in_limit", is_equal_approx(cam.get_target_zoom(), 0.85))

	# The wheel choice is relative and stays; it is clamped to the new range.
	for i: int in 40:
		cam.nudge_wheel(1)  # +0.15 outside
	var zone_a: CameraZone = _make_zone(small, 0)
	cam.enter_zone(zone_a)
	_check("zone_preset", cam.get_active_preset() == small)
	_check("wheel_clamp_on_preset", is_equal_approx(cam.get_target_zoom(), 0.55 * 1.10))

	# Order: the new zone enters before the old one leaves (stairs).
	var zone_b: CameraZone = _make_zone(large, 0)
	cam.enter_zone(zone_b)
	cam.leave_zone(zone_a)
	_check("zone_order", cam.get_active_preset() == large)

	# Priority wins over "newest".
	var zone_c: CameraZone = _make_zone(small, 5)
	cam.enter_zone(zone_c)
	var zone_d: CameraZone = _make_zone(large, 0)
	cam.enter_zone(zone_d)
	_check("zone_priority", cam.get_active_preset() == small)

	# A freed zone is dropped.
	zone_c.free()
	_check("zone_freed", cam.get_active_preset() == large)
	cam.leave_zone(zone_b)
	cam.leave_zone(zone_d)
	_check("zone_none", cam.get_active_preset() == cam.default_preset)

	# jump_to_game_view() goes to the zoom of the active preset at once.
	cam.enter_zone(zone_a)
	cam.jump_to_game_view()
	await get_tree().process_frame
	_check("jump_to_preset", is_equal_approx(cam.size, 13.6 * cam.get_target_zoom()),
			"size %f" % cam.size)


func _test_move_open() -> void:
	var f: Callable = PlayerCamera.move_open_for_speed
	_check("move_rest", is_equal_approx(f.call(0.0, 1.35, 4.0, 0.03, 0.08), 0.0))
	_check("move_slow", is_equal_approx(f.call(0.3, 1.35, 4.0, 0.03, 0.08), 0.0))
	_check("move_walk", is_equal_approx(f.call(1.35, 1.35, 4.0, 0.03, 0.08), 0.03))
	_check("move_jog", is_equal_approx(f.call(4.0, 1.35, 4.0, 0.03, 0.08), 0.08))
	_check("move_fast", is_equal_approx(f.call(9.0, 1.35, 4.0, 0.03, 0.08), 0.08))
	_check("move_mid", is_equal_approx(f.call(2.675, 1.35, 4.0, 0.03, 0.08), 0.055))
```

  Note: `jump_to_game_view()` also sets the wheel smoothing to its target, so `get_target_zoom()` equals the shown zoom after one frame. The movement layer is 0 there (the test player does not move).

- [ ] **Step 2: Run the test.** Expected: FAIL or a parse error (`get_target_zoom` does not exist).
- [ ] **Step 3: Rewrite the zoom part of `player_camera.gd`.** The rules that the tests do not fix:
  - Smoothed layer values: `_preset_zoom` (to `get_active_preset().zoom`, speed `preset_smooth`), `_wheel` (to `_target_wheel`, speed `zoom_smooth`), `_move_open` (speed `move_smooth`), each with `lerpf(a, b, 1.0 - exp(-speed * delta))`.
  - Game zoom = `_preset_zoom * (1.0 + _wheel) * (1.0 + _move_open) * _dialogue` (`_dialogue` is 1.0 until Task 3).
  - Main menu: while `_in_menu` or `_menu_move`, `_zoom` goes with `menu_smooth` toward `menu_zoom` (in the menu) or toward the game zoom (after Play). When it is nearer than 0.01 to the game zoom, `_menu_move` ends. Outside the menu, `_zoom` is the game zoom. The layers keep running under the menu move, so there is no jump at the switch.
  - `_zones: Array[CameraZone]` in enter order. `get_active_preset()` first removes entries that are not valid (`is_instance_valid`), then returns the preset of the entry with the highest `priority` (the last one wins a tie). A zone with a null preset is skipped. No zone: `default_preset`.
  - `enter_zone` and `leave_zone` call a private `_clamp_wheel()` that clamps `_target_wheel` to `-preset.wheel_in .. +preset.wheel_out` of the active preset. `get_target_zoom()` also uses the clamped value.
  - `nudge_wheel(direction)`: `_target_wheel += direction * zoom_step`, then clamp. `_unhandled_input()` calls it for the wheel buttons, only when `_active`.
  - Movement: find the player once with `get_tree().get_first_node_in_group("player") as CharacterBody3D` (keep it, check `is_instance_valid`). The flat speed is `Vector2(velocity.x, velocity.z).length()`. The target is `move_open_for_speed(...)` when `_active`, else 0.
  - `move_open_for_speed`: 0 at or below 0.3 m/s; linear from 0.3 to `walk_speed` (0 to `walk_open`); linear from `walk_speed` to `jog_speed` (`walk_open` to `jog_open`); `jog_open` above.
  - `_target_look()` uses `get_active_preset().look_distance` in place of the removed export.
  - `jump_to_game_view()`: `_menu_move = false`, `_preset_zoom` and `_wheel` jump to their targets, `_move_open = 0`, `_look = Vector3.ZERO`, `_zoom` = the game zoom.
  - Update the banner comment (TASK, the layer formula, PUBLIC API, the same MUST NOT list).
- [ ] **Step 4: Run the test.** Expected: all `PASS`.
- [ ] **Step 5: Run `& $godot --headless --path oh-darling --quit`.** Expected: no script error in the output (a removed export that a scene still sets would show here; `player.tscn` sets none of them).
- [ ] **Step 6: Commit (after Daniel's OK):** `Make the camera zoom semi-fixed with place presets`

---

### Task 3: Dialogue framing

**Files:**
- Modify: `scenes/camera/player_camera.gd`
- Modify: `scenes/components/interactables/interaction_component.gd` (`interact()`, and the banner)
- Test: `scenes/test/_tmp_dynamic_camera/camera_test.gd`

**Interfaces:**
- Consumes: Task 2.
- Produces (on `PlayerCamera`):
  - `func set_dialogue_focus(point: Vector3) -> void` (a world position; used only while the state is `DIALOGUE`)
  - `func get_target_centre_offset() -> Vector3` (the wanted move of the view centre from the player, world axes, `y` = 0)
  - Exports, group "Dialogue": `dialogue_zoom: float = 0.8`, `dialogue_max_offset: float = 4.0` (m), `dialogue_smooth: float = 2.5`.

- [ ] **Step 1: Write the failing test.** The test changes the state of the camera by calling its handler directly: `cam._on_state_changed(GameManager.State.DIALOGUE, GameManager.State.EXPLORATION)`.

```gdscript
func _test_dialogue() -> void:
	var cam: PlayerCamera = _make_camera()  # The player is at the origin.
	var explore: int = GameManager.State.EXPLORATION
	var talk: int = GameManager.State.DIALOGUE

	cam.set_dialogue_focus(Vector3(4.0, 1.0, 0.0))
	_check("focus_outside_dialogue", cam.get_target_centre_offset() == Vector3.ZERO)

	cam._on_state_changed(talk, explore)
	_check("dialogue_zoom", is_equal_approx(cam.get_target_zoom(), 0.8))
	_check("focus_none", cam.get_target_centre_offset() == Vector3.ZERO)

	cam.set_dialogue_focus(Vector3(4.0, 1.0, 2.0))
	_check("focus_middle", cam.get_target_centre_offset().is_equal_approx(Vector3(2.0, 0.0, 1.0)))

	cam.set_dialogue_focus(Vector3(20.0, 0.0, 0.0))
	_check("focus_limit", cam.get_target_centre_offset().is_equal_approx(Vector3(4.0, 0.0, 0.0)))

	cam.set_dialogue_focus(Vector3.ZERO)
	var zero: Vector3 = cam.get_target_centre_offset()
	_check("focus_zero", zero == Vector3.ZERO and not is_nan(zero.x))

	cam.set_dialogue_focus(Vector3(4.0, 0.0, 0.0))
	cam._on_state_changed(explore, talk)
	_check("focus_cleared", cam.get_target_centre_offset() == Vector3.ZERO)
	_check("dialogue_zoom_back", is_equal_approx(cam.get_target_zoom(), 1.0))
```

- [ ] **Step 2: Run the test.** Expected: FAIL or a parse error.
- [ ] **Step 3: Add the dialogue layer to `player_camera.gd`.**
  - `_in_dialogue` is set in `_on_state_changed()`. Leaving `DIALOGUE` clears the focus.
  - `_dialogue` goes to `dialogue_zoom` or 1.0 with `dialogue_smooth`. `get_target_zoom()` includes the target of this layer.
  - `get_target_centre_offset()`: half of the flat vector from the player to the focus, limited to the length `dialogue_max_offset` (`Vector3.limit_length`). Zero without a focus, without a player, or outside a dialogue.
  - `_centre: Vector3` follows it with `dialogue_smooth`.
  - In `DIALOGUE`, `_look` goes to `Vector3.ZERO` with `look_smooth` (today it stops where it is). In `PAUSED` it stays where it is, as today.
  - Orthographic position: `_base_offset + _look + _centre + transform.basis.z * _pull_back()`.
- [ ] **Step 4: Change `InteractionComponent.interact()`.** After `GameManager.start_dialogue(...)`: if `GameManager.state == GameManager.State.DIALOGUE`, call `get_tree().call_group(&"player_camera", &"set_dialogue_focus", point)`. `point` is the mesh centre that `_is_player_in_range()` already calculates: move that calculation into a private `_get_centre() -> Vector3` (the `global_position` of the component when `target_mesh` is null) and use it in both places. Add one line to the banner under "WHAT IT DOES / Click".
- [ ] **Step 5: Run the test, then `& $godot --headless --path oh-darling --quit`.** Expected: all `PASS`, no script error.
- [ ] **Step 6: Commit (after Daniel's OK):** `Frame the player and the clicked object in a dialogue`

---

### Task 4: A `CameraZone` on every interior floor

**Files:**
- Modify: `scenes/test/town_v4/levels/home_interior.tscn`, `pub_interior.tscn`, `town_hall_interior.tscn`, `roger_shelter_interior.tscn`
- Test: `scenes/test/_tmp_dynamic_camera/camera_test.gd`

**Interfaces:**
- Consumes: `camera_zone.tscn`, the preset files (Task 1).

Each zone is an instance of `camera_zone.tscn`, a child of the level root, with `preset` set and one `CollisionShape3D` child named `Shape` with its own `BoxShape3D` sub-resource. The box is the `InteriorZone` box of that floor plus 3 m on X and on Z (1.5 m on each side), so the player at a door is inside.

| Level | Node | Position | Box size | Preset |
| --- | --- | --- | --- | --- |
| `home_interior` | `CameraZoneGround` | (156, 1, 0.75) | (12.6, 6, 12.1) | `interior_medium` |
| `home_interior` | `CameraZoneFirst` | (256, 1, 20.75) | (12.6, 6, 12.1) | `interior_medium` |
| `pub_interior` | `CameraZone` | (159, 1, -19) | (18, 6, 22) | `interior_medium` |
| `town_hall_interior` | `CameraZoneGround` | (190, 1, 13) | (23.8, 6, 17.8) | `interior_large` |
| `town_hall_interior` | `CameraZoneFirst` | (290, 1, -7) | (23.8, 6, 17.8) | `interior_large` |
| `town_hall_interior` | `CameraZoneSecond` | (390, 1, -27) | (23.8, 6, 17.8) | `interior_large` |
| `town_hall_interior` | `CameraZoneArchive` | (490, 1, 33) | (23.7, 6, 17.7) | `interior_large` |
| `roger_shelter_interior` | `CameraZone` | (593, 1.3, -27.5) | (8.2, 2.6, 7.2) | `interior_small` |

- [ ] **Step 1: Write the failing test.**

```gdscript
func _test_levels() -> void:
	var expected: Dictionary = {
		"home_interior": [2, "interior_medium"],
		"pub_interior": [1, "interior_medium"],
		"town_hall_interior": [4, "interior_large"],
		"roger_shelter_interior": [1, "interior_small"],
	}
	for key: String in expected:
		var level: Node = (load("res://scenes/test/town_v4/levels/%s.tscn" % key) as PackedScene).instantiate()
		var want: Array = expected[key]
		var preset := load("res://data/camera/%s.tres" % want[1]) as CameraPreset
		var good: int = 0
		for zone: Node in level.find_children("*", "CameraZone", true, false):
			var shape := zone.get_node_or_null("Shape") as CollisionShape3D
			if (zone as CameraZone).preset == preset and shape != null and shape.shape is BoxShape3D:
				good += 1
		_check("zones_" + key, good == want[0], "found %d" % good)
		level.free()
```

  If `find_children` with the class name `CameraZone` finds nothing for a script class, walk the tree and test `node is CameraZone` instead.

- [ ] **Step 2: Run the test.** Expected: 4 `FAIL zones_*: found 0`.
- [ ] **Step 3: Add the zones to the four `.tscn` files by text edit.** For each file: two `ext_resource` lines (the zone scene, the preset), one `BoxShape3D` sub-resource for each zone, and the two nodes for each zone, placed after the `InteriorZone` nodes. Copy the form of the `AmbienceZone` nodes in the same file. Do not change any other line. Do not add `unique_id` values (Godot adds them at the next save).
- [ ] **Step 4: Run `--import`, the test, then `--quit`.** Expected: all `PASS`, no scene load error.
- [ ] **Step 5: Commit (after Daniel's OK):** `Add a CameraZone to every interior floor`

---

### Task 5: Decision log, cleanup and the checks

**Files:**
- Modify: `documents/decisions.md` (new entry at the end of section 4, after D51; change the status line of D31)
- Delete: `scenes/test/_tmp_dynamic_camera/`

- [ ] **Step 1: Find the next free entry number** (`Select-String -Path documents/decisions.md -Pattern '^### D\d+' | Select-Object -Last 5`, then the highest number + 1).
- [ ] **Step 2: Write the entry** "Semi-fixed camera: place presets, zones, dialogue framing". Status: `In code (2026-12-07), on the branch daniel. Experimental. Not committed.` Content: the layer formula, the preset table, the zone table, the dialogue rule, the movement rule, the removed exports, and "T04 has no owner: tell the T04 owner". Add to D31: `Changed by D<n> (2026-12-07): the wheel range and the look distance now come from a CameraPreset.` Use the style of the file (short sentences, simple words).
- [ ] **Step 3: Run the full test one last time**, then delete `scenes/test/_tmp_dynamic_camera/` (and its `.uid` files).
- [ ] **Step 4: Run both project checks:**
  `& $godot --headless --path oh-darling --import` and `& $godot --headless --path oh-darling --quit`. Expected: no script error and no missing resource.
- [ ] **Step 5: Tell Daniel what to test with Play:** each interior and a door in and out, a dialogue with an NPC and with an object, a `DialogueTrigger` (the home front door), a jog, the wheel limits, the main menu and "Back to Menu".
- [ ] **Step 6: Commit (after Daniel's OK):** `Record the semi-fixed camera in the decision log`
