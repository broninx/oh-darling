# NPC Director, Step 2 (Roger) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One Roger. His place and his dialogue come from a data file that the `NpcDirector` reads. His 3 copies and 3 hour gates go away.

**Architecture:** `NpcSpot` markers in the levels name the places. `NpcData` → `NpcSchedule` → `NpcAppearance` (resources) say "at this spot, when this `StoryCondition` is true, with this dialogue". One `NpcDirector` node in the main scene makes each NPC at the spot of its first true row when a level loads, and applies later changes with the Staging Rule.

**Tech Stack:** Godot 4.7.2, typed GDScript, Dialogue Manager (`DialogueResource`).

**Spec:** `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` (sections NpcSpot, NpcAppearance, Npc, NpcDirector, Steps, Tests). Step 1 is in code (D77).

## Global Constraints

- Run all commands from `oh-darling/` (the Godot project). `G=~/apps/Godot_v4.7.2-stable_linux.x86_64`.
- Branch `t07-npc-director`, made from `t15-story-condition` (it needs `StoryCondition`). Local commits only. No push, no pull request and no merge until broninx asks.
- No co-author line and no "Generated with" line in a commit.
- This is task T07 (`scenes/characters/npcs/`, `data/`). broninx approved the shared files of this plan: `scenes/world/main.tscn`, `scenes/world/levels/town_exterior.tscn`, `scenes/world/levels/roger_shelter_interior.tscn`, `scenes/characters/npcs/models/roger_model.tscn`. Change only the lines that this plan names in them. No other level, no other NPC scene.
- No change in `project.godot`, in `core/` (autoloads), in `addons/`, in a dialogue file, in `condition_gate.gd` or in `stay_gate.gd`.
- Do not write a node reference (`NodePath` export) by hand in a `.tscn` file. The new scripts find their nodes in code.
- No `get_parent()` in a component. Managers are read, not changed. Only `GameManager` opens a dialogue (the `InteractionComponent` does it, not the director).
- Static types, tabs, private names start with `_`. Each new script has the banner comment of the project (task, fields, public API, rules), in simple English.
- An exported packed array has the default `PackedStringArray()`, not `[]` (D67).
- A new `class_name` script needs `$G --headless --import --path .` before a run.
- The temporary test is in `scenes/test/_tmp_npc_director/`. Never commit it. Task 4 removes it.
- Never add `data/time_of_day/day_night.tres` to a commit. `git add` exact paths only.
- The test run always prints `dialogue_balloon.tscn:19 Parse Error` and 2 exit messages ("ObjectDB instances were leaked", "resources still in use"). They are not script errors.
- Not in this step (they wait for the code that reads them): the fields `idle_animation` and `leaving_title` of `NpcAppearance`, the walks, the other 3 NPCs, the debug panel.

## Review Focus

- The player is in the town at 12:00 and sees Roger at the shelter front. Roger must not vanish and must not jump. He stays, with his old dialogue, until the next level load. (Task 2, check B8)
- An event changes during a dialogue with the NPC. Nothing changes until the game is in `EXPLORATION` again. (Task 2, check B6)
- A level with no spot for an NPC, and an NPC with no true row: no node and no error. (Task 2, checks B10, B14)
- Wrong data: an unknown event name, an empty `id`, no scene, a scene whose root is not an `Npc`, the same `spot_id` two times in a level. Each gives a warning and no crash. (Task 2, checks B16 to B19)
- The level changes two times fast. The director must not keep a node that died with the old level. (Task 2, check B11)

---

### Task 1: The spot, the data resources and the `Npc` script

**Files:**
- Create: `scenes/components/npc_spot/npc_spot.gd`, `scenes/components/npc_spot/npc_spot.tscn`
- Create: `data/npcs/npc_appearance.gd`, `data/npcs/npc_schedule.gd`, `data/npcs/npc_data.gd`
- Create: `scenes/characters/npcs/npc.gd`
- Test: `scenes/test/_tmp_npc_director/test.gd`, `test.tscn` (temporary)

**Interfaces:**
- Consumes: `StoryCondition.is_met() -> bool`, `StoryCondition.get_unknown_events() -> PackedStringArray` (step 1). `InteractionComponent.dialogue_resource`, `.dialogue_title` (public fields).
- Produces:

```gdscript
# scenes/components/npc_spot/npc_spot.gd
@tool
class_name NpcSpot extends Marker3D
const GROUP: StringName = &"npc_spots"
@export var spot_id: String = ""          # setter: update_configuration_warnings()
# _ready(): add_to_group(GROUP). Warning in the editor when spot_id is empty.

# data/npcs/npc_appearance.gd
class_name NpcAppearance extends Resource
@export var spot_id: String = ""
@export var condition: StoryCondition     # null = always true
@export var dialogue: DialogueResource
@export var title: String = "start"
func is_met() -> bool

# data/npcs/npc_schedule.gd
class_name NpcSchedule extends Resource
@export var appearances: Array[NpcAppearance] = []

# data/npcs/npc_data.gd
class_name NpcData extends Resource
@export var id: String = ""               # as in data/evidence.json: "ROGER"
@export var scene: PackedScene            # its root has the script npc.gd
@export var schedules: Array[NpcSchedule] = []
func get_appearances() -> Array[NpcAppearance]      # all rows, schedules in order, rows in order; null items are left out
func get_active_appearance() -> NpcAppearance       # the first row with is_met(); null if none

# scenes/characters/npcs/npc.gd
class_name Npc extends Node3D
func go_to_spot(spot: NpcSpot) -> void               # global_transform = spot.global_transform. The only function that moves an NPC (D14).
func set_dialogue(resource: DialogueResource, title: String) -> void
func get_interaction() -> InteractionComponent      # the first one among its own descendants; null + one push_warning if none
```

`Npc` finds its `InteractionComponent` with a loop over its descendants and the `is` operator (do not use `find_children()` with a script class name: not verified in 4.7).
`npc_spot.tscn` is one `Marker3D` node named `NpcSpot` with the script (for "Instantiate Child Scene" in the editor).

- [ ] **Step 1: Make the branch and commit this plan**

```bash
git checkout t15-story-condition && git checkout -b t07-npc-director
git add ../docs/superpowers/plans/2026-12-09-npc-director-roger.md
git commit -m "Add the plan for step 2 of the NPC appearances (Roger)"
```

- [ ] **Step 2: Write the failing test (part A)**

`test.gd` extends `Node`. Same form as the step-1 test: `_check(ok: bool, text: String)` prints `PASS`/`FAIL`, `_ready()` awaits each part, prints `RESULT: %d passed, %d failed`, then `get_tree().quit(1 if _failed > 0 else 0)`. Before part A: `TimeManager.reset()`, `EmotionManager.reset()`, `EventManager.reset()`.

Helpers that the later parts use too:
- `_condition(from_hour: int, to_hour: int, required: PackedStringArray = PackedStringArray()) -> StoryCondition` (`hours` empty when `from_hour == to_hour`).
- `_row(spot_id: String, condition: StoryCondition, title: String) -> NpcAppearance` (dialogue = `load("res://dialogue/roger/Roger day1.dialogue")`).
- `_npc_scene() -> PackedScene`: made in code. Root `Node3D` named `TestNpc` with the script `npc.gd`, a child `MeshInstance3D` with a `BoxMesh`, a child instance of `res://scenes/components/interactables/interaction_component.tscn` with `target_mesh` set in code. Set `owner` of the children to the root, then `PackedScene.pack(root)`.

Checks (the clock is 07:00 after the reset):
- A1 a new `NpcSpot` with `spot_id = "x"` is in the group `npc_spots` after `add_child`.
- A2 an `NpcSpot` with an empty `spot_id` has 1 configuration warning. With `"x"` it has 0.
- A3 `NpcAppearance` with `condition == null`: `is_met()` is true.
- A4 a row with hours 12 to 13 is false at 07:00. After `TimeManager.advance(330)` it is true. Then `TimeManager.reset()`.
- A5 `NpcData` with 2 schedules (schedule 1: rows `car` 12-13, `front` 7-12; schedule 2: row `bed` 14-7): `get_appearances()` has 3 rows in the order car, front, bed.
- A6 at 07:00 `get_active_appearance()` is the row `front`.
- A7 two true rows: the first wins. Add a row with no condition at the END of schedule 2: the active row is still `front`.
- A8 no true row (only the row `car`, at 07:00): `get_active_appearance()` is null.
- A9 a null item in `appearances` and a null item in `schedules`: no error, and they are not in `get_appearances()`.
- A10 an instance of `_npc_scene()` is an `Npc` and `get_interaction()` is not null.
- A11 `go_to_spot()`: a spot at `Vector3(3, 0, -2)` with `rotation.y = PI / 2`. After the call, `npc.global_position.is_equal_approx(Vector3(3, 0, -2))` and `is_equal_approx(npc.global_rotation.y, PI / 2)`.
- A12 `set_dialogue(resource, "car")`: `get_interaction().dialogue_title == "car"` and `dialogue_resource == resource`.

- [ ] **Step 3: Run the test to see it fail**

```bash
$G --headless --import --path .
timeout 120 $G --headless --fixed-fps 60 --quit-after 900 --path . res://scenes/test/_tmp_npc_director/test.tscn 2>&1 | grep -E "FAIL|RESULT|SCRIPT ERROR"
```

Expected: a parse error or `SCRIPT ERROR` that names `NpcSpot` (the classes do not exist).

- [ ] **Step 4: Write the 5 scripts and `npc_spot.tscn`** with the interfaces above.

- [ ] **Step 5: Run the test**

Run: the two commands of Step 3.
Expected: `RESULT: 12 passed, 0 failed`.

- [ ] **Step 6: Commit**

```bash
git add scenes/components/npc_spot data/npcs/npc_appearance.gd data/npcs/npc_appearance.gd.uid data/npcs/npc_schedule.gd data/npcs/npc_schedule.gd.uid data/npcs/npc_data.gd data/npcs/npc_data.gd.uid scenes/characters/npcs/npc.gd scenes/characters/npcs/npc.gd.uid
git commit -m "Add NpcSpot, the NPC data resources and the Npc script"
```

---

### Task 2: `NpcDirector`

**Files:**
- Create: `scenes/components/npc_director/npc_director.gd`, `scenes/components/npc_director/npc_director.tscn`
- Test: `scenes/test/_tmp_npc_director/test.gd` (part B), `level_a.tscn`, `level_b.tscn`, `level_dup.tscn` (temporary)

**Interfaces:**
- Consumes: Task 1. The `LevelLoader` (group `level_loader`): `signal level_changed(scene_path: String)`, `get_current_level() -> Node`, `change_level(scene_path: String, spawn: Vector3)`. `GameManager.state`, `GameManager.State.EXPLORATION`. The signals named below.
- Produces:

```gdscript
# scenes/components/npc_director/npc_director.gd
class_name NpcDirector extends Node
const GROUP: StringName = &"npc_director"
const ARRIVE_CHECK_SECONDS: float = 1.0
const SPOT_HEIGHT: float = 1.7            # the camera check uses the spot and the spot + this height
@export var npcs: Array[NpcData] = []
func get_npc(npc_id: String) -> Npc                         # null if it is not in the loaded level
func get_active_appearance(npc_id: String) -> NpcAppearance # the row that is APPLIED now; null if the NPC is not in the level
func refresh() -> void                                      # the world check now, in each game state
func get_warnings() -> PackedStringArray                    # data problems + problems of the loaded level
```

`npc_director.tscn` is one `Node` named `NpcDirector` with the script.

Rules (the spec table "When it changes an NPC"). The director keeps, for the loaded level: the spots by `spot_id`, and for each NPC id its node and its applied row.

| Event | What the director does |
| --- | --- |
| `_ready()` | `add_to_group(GROUP)`. Connects to the managers. Finds the loader deferred (the loader may get ready later), connects `level_changed`, and builds for a level that is loaded already. Prints each data warning with `push_warning` one time. |
| `level_changed` | In EACH game state. Forgets all nodes and rows. Reads the `NpcSpot` nodes under the level. For each `NpcData`: if the active row has a spot in this level, it instantiates `scene`, adds it as a child of the level root, calls `go_to_spot()` and `set_dialogue()`. |
| A world signal, only when `GameManager.state == EXPLORATION` | For each `NpcData`, with `row` = the active row now: |
| … the NPC is in the level and `row.spot_id` is the spot of its applied row | If `row` is another row: `set_dialogue()` at once, and `row` is the applied row. |
| … the NPC is in the level and `row` is null or has another spot | Nothing. It stays with its applied row until the next level load. |
| … the NPC is not in the level and `row` has a spot in this level | If the camera does not show the spot: make the NPC now. If it shows it: start a `Timer` (`ARRIVE_CHECK_SECONDS`, made in `_ready()`), and check again at each timeout. The timer stops when no NPC waits. |
| … other | Nothing. |

- World signals: `TimeManager.time_changed`, `EmotionManager.mood_changed`, `EmotionManager.distortion_changed`, `EventManager.event_changed`, `EventManager.events_reloaded`, `SaveManager.game_loaded`, `GameManager.state_changed`. One handler with 0 to 2 optional `Variant` arguments, as in `condition_gate.gd`.
- The camera: the first node of the group `player_camera` as `Camera3D`, else `get_viewport().get_camera_3d()`. No camera: the spot is not in view. A spot is in view if `camera.is_position_in_frustum()` is true for `spot.global_position` or for `spot.global_position + Vector3.UP * SPOT_HEIGHT`. (Verified headless in 4.7.2: true in front, false at the side and behind.)
- It uses `is_instance_valid()` before it uses a node that it keeps.
- `get_warnings()`: an `NpcData` that is null, with an empty `id`, with the same `id` as another, or with no `scene`; `"NPC %s: unknown event '%s'."` for each name of `condition.get_unknown_events()` of each row; a row with an empty `spot_id`; for the loaded level: the same `spot_id` on two `NpcSpot` nodes, and a scene whose root is not an `Npc` (the node is freed, the NPC is left out).

- [ ] **Step 1: Write the failing test (part B)**

Temporary levels, written by hand (a `Node3D` root at the origin, `NpcSpot` children with the script `npc_spot.gd`, no node reference):
- `level_a.tscn`: `a_one` at `(0, 0, 0)`, `a_two` at `(200, 0, 0)`.
- `level_b.tscn`: `b_one` at `(0, 0, 0)`.
- `level_dup.tscn`: two spots with the same id `a_one`, at `(0, 0, 0)` and `(5, 0, 0)`.

The rig, made in code by a helper `_make_rig(data: Array[NpcData]) -> void` and removed by `_free_rig()`: a `Node3D` with the script `res://scenes/components/level_loader/level_loader.gd` and `start_level` = `level_a.tscn`; a `Camera3D` in the group `player_camera`, at `(0, 1, 10)`, that looks at `(0, 1, 0)`, current (it shows `a_one`, not `a_two`); an `NpcDirector` with `npcs = data`. Wait 3 frames after the rig. The test scene has no `LevelTransition`, so `change_level()` is done after 2 frames. A helper `_load(path: String)` calls `change_level(path, Vector3.ZERO)` and waits 3 frames. A helper `_count_npcs() -> int` counts the `Npc` nodes in the tree.

Test events (they are in `data/events.json`): `ROGER_D1_met`, `HOME_D1_took_pill`.

Rig 1. `NpcData` id `T`, scene `_npc_scene()`, one schedule with these rows in order: R1 `a_one`, no hours, required `ROGER_D1_met`, title `special`; R2 `a_two`, hours 12-13, title `car`; R3 `a_one`, hours 7-12, title `start`; R4 `b_one`, hours 14-7, title `bed`. Reset the three managers first. Do NOT change the game state before B1 (the state is `MAIN_MENU`).
- B1 after the rig, in `MAIN_MENU`: `get_npc("T")` is not null (a level load applies in each state).
- B2 its position is `a_one` (`(0, 0, 0)`), its title is `start`, `get_active_appearance("T")` is R3.
- B3 `_count_npcs() == 1`, and the node is a child of `loader.get_current_level()`.
- B4 `get_npc("NO_SUCH")` is null and `get_active_appearance("NO_SUCH")` is null.
- B5 `GameManager.change_state(GameManager.State.EXPLORATION)`, then `EventManager.set_event("ROGER_D1_met")`: the title is `special` at once (same spot, other row) and the applied row is R1.
- B6 `EventManager.set_event("ROGER_D1_met", false)` in the state `DIALOGUE`: the title is still `special`. Back to `EXPLORATION`: the title is `start`.
- B7 `refresh()` in the state `DIALOGUE` after `set_event("ROGER_D1_met")`: the title is `special` (refresh ignores the state). Then set the event to false and go back to `EXPLORATION`.
- B8 `TimeManager.advance(330)` (12:30; the active row is R2, another spot of this level): the NPC is still at `a_one`, the title is still `start`, `get_active_appearance("T")` is still R3, `_count_npcs() == 1`.
- B9 `_load(level_b)` then `_load(level_a)`: the NPC is at `a_two` (`(200, 0, 0)`), title `car`.
- B10 `_load(level_b)` at 12:30 (no row with a spot of level b): `get_npc("T")` is null and `_count_npcs() == 0`.
- B11 `change_level(level_a)` and `change_level(level_b)` and `change_level(level_a)` with 1 frame between them, then wait 4 frames: no script error, `get_npc("T")` is valid (`is_instance_valid`) and `_count_npcs() == 1`.
- B12 `TimeManager.advance(390)` (19:00; R4 is active) in level a: the NPC stays at `a_two`. `_load(level_b)`: it is at `b_one`, title `bed`.
`_free_rig()`.

Rig 2 (arrivals). Reset the managers, state `EXPLORATION`. Rows: R1 `a_one`, required `ROGER_D1_met`, title `seen`; R2 `a_two`, required `HOME_D1_took_pill`, title `unseen`.
- B13 after the rig: `_count_npcs() == 0` (no true row, no error).
- B14 `set_event("HOME_D1_took_pill")`: the NPC is at `a_two` at once (the camera does not show that spot).
`_free_rig()`, reset the events, make rig 2 again.
- B15 `set_event("ROGER_D1_met")`: `_count_npcs() == 0`. After 90 frames it is still 0 (the camera shows `a_one`). Then turn the camera (`rotation.y = PI`), wait 90 frames: `_count_npcs() == 1`, at `a_one`, title `seen`.
`_free_rig()`.

Rig 3 (wrong data). State `EXPLORATION`. `npcs` = [null, an `NpcData` with id `""`, an `NpcData` id `W` with no scene, an `NpcData` id `E` with scene `_npc_scene()` and one row `a_one` with required `NO_SUCH_EVENT`, an `NpcData` id `P` whose scene is a packed plain `Node3D` (no `Npc` script) and one row `a_one` with no condition].
- B16 no script error after the rig, and `_count_npcs() == 0`.
- B17 `", ".join(get_warnings())` contains `NO_SUCH_EVENT`.
- B18 it has a warning for the empty id, a warning that names `W` (no scene) and a warning that names `P` (the root is not an `Npc`).
- B19 after `_load(level_dup)`: it contains `a_one` (the same id on two spots), and `_count_npcs() == 0`.
`_free_rig()`.

- [ ] **Step 2: Run the test to see it fail**

Run: the two commands of Task 1 Step 3.
Expected: `SCRIPT ERROR` or a parse error that names `NpcDirector`. Part A still passes if the parser reaches it.

- [ ] **Step 3: Write `npc_director.gd` and `npc_director.tscn`** with the interface and the rules above.

- [ ] **Step 4: Run the test**

Expected: `RESULT: 31 passed, 0 failed` (12 + 19).

- [ ] **Step 5: Commit**

```bash
git add scenes/components/npc_director
git commit -m "Add NpcDirector: it places each NPC from its data"
```

---

### Task 3: Roger uses the director

**Files:**
- Create: `data/npcs/roger/roger_d1.tres`, `data/npcs/roger/roger.tres`
- Create: `scenes/test/npc_spot_check/npc_spot_check.gd`, `npc_spot_check.tscn` (a permanent check tool, like the other tools of `scenes/test/`)
- Modify: `scenes/characters/npcs/models/roger_model.tscn` (the root gets the script `npc.gd`: one `ext_resource` line and one `script =` line)
- Modify: `scenes/world/levels/town_exterior.tscn`, `scenes/world/levels/roger_shelter_interior.tscn`, `scenes/world/main.tscn`
- Test: `scenes/test/_tmp_npc_director/test.gd` (part C), `make_roger.gd` (temporary)

**Interfaces:**
- Consumes: Tasks 1 and 2.
- Produces: the spot ids `town_mayor_car`, `town_shelter_front`, `shelter_bed`. `res://data/npcs/roger/roger.tres` (`NpcData`, id `ROGER`). The node `WorldView/World/NpcDirector` in the main scene.

Roger's rows (the same hours, dialogue and titles as his 3 copies have now):

| Order | `spot_id` | `condition.hours` | `dialogue` | `title` | Place of the spot (the transform of the copy now) |
| --- | --- | --- | --- | --- | --- |
| 1 | `town_mayor_car` | `(12, 13)` | `res://dialogue/roger/Roger day1.dialogue` | `car` | `town_exterior`, `(7.2, 0.06, -9.4)`, no rotation |
| 2 | `town_shelter_front` | `(7, 12)` | the same | `start` | `town_exterior`, `(49.3, 0.02, -24.5)`, no rotation |
| 3 | `shelter_bed` | `(14, 7)` | the same | `start` | `roger_shelter_interior`, `(593.5, 0, -28.3)`, no rotation |

- [ ] **Step 1: Make Roger's data files**

Write them with a temporary script, not by hand: `scenes/test/_tmp_npc_director/make_roger.gd` (`extends SceneTree`, work in `_initialize()`, then `quit()`). It makes the folder `res://data/npcs/roger/`, builds the 3 rows of the table (each with its own `StoryCondition`, `hours` = one `Vector2i`), saves the `NpcSchedule` to `roger_d1.tres` with `ResourceSaver.save()`, loads that file again, and saves an `NpcData` (id `ROGER`, scene `res://scenes/characters/npcs/models/roger_model.tscn`, `schedules` = [the loaded schedule]) to `roger.tres`.

```bash
$G --headless --path . --script res://scenes/test/_tmp_npc_director/make_roger.gd
cat data/npcs/roger/roger.tres data/npcs/roger/roger_d1.tres
```

Expected: `roger.tres` has an `ext_resource` for `roger_d1.tres` and for `roger_model.tscn` (not a copy of the rows). `roger_d1.tres` has 3 rows with the hours and titles of the table and an `ext_resource` for the dialogue file. If `--script` cannot see the class names, run the same code from a temporary scene.

- [ ] **Step 2: Write the spot check tool and see it fail**

`npc_spot_check.gd` (root `Node` of `npc_spot_check.tscn`): it loads each `NpcData` in `res://data/npcs/` (all `.tres` files in the sub-folders, kept only if `is NpcData`), instantiates each `.tscn` of `res://scenes/world/levels/` (not in the tree), and reads the `spot_id` of each `NpcSpot` in it. It prints one line for each problem: a `spot_id` of a row that is in no level, a `spot_id` that is in two levels or two times in one level, a spot with an empty id, an unknown event name of a row. Then it prints `SPOT CHECK: %d problems` and quits with exit code 1 if there is a problem, else 0. It has the banner comment with the command.

```bash
$G --headless --import --path .
timeout 300 $G --headless --path . res://scenes/test/npc_spot_check/npc_spot_check.tscn 2>&1 | grep -E "SPOT CHECK|is in no level"
```

Expected (the levels have no spots yet): 3 lines "is in no level" and `SPOT CHECK: 3 problems`, exit code 1.

- [ ] **Step 3: Write the failing test (part C)**

A rig like in Task 2, but with the real files (if a real level gives errors without the main scene around it, use an instance of `res://scenes/world/main.tscn` as the rig, and its own loader and director): the loader has `start_level` = `res://scenes/world/levels/town_exterior.tscn`, the director has `npcs = [load("res://data/npcs/roger/roger.tres")]`, and the camera is far away (`(0, 500, 0)`, so it shows no spot). Reset the managers, state `EXPLORATION`. `_load()` waits 6 frames here (the town is big). `TOWN` and `SHELTER` are the two level paths.

- C1 at 08:00 (`TimeManager.advance(60)`, then `_load(SHELTER)`, `_load(TOWN)`): `get_npc("ROGER")` is at `Vector3(49.3, 0.02, -24.5)` (`is_equal_approx`), title `start`, and `dialogue_resource.resource_path` ends with `Roger day1.dialogue`.
- C2 `_count_npcs() == 1`, and the level has no node `Npcs/RogerCar`, `Npcs/RogerOutside` (`get_node_or_null`).
- C3 `_load(SHELTER)` at 08:00: `get_npc("ROGER")` is null, `_count_npcs() == 0`, and the level has no node `Npcs/RogerModel`.
- C4 at 12:30 (`advance(270)`), `_load(TOWN)`: he is at `Vector3(7.2, 0.06, -9.4)`, title `car`.
- C5 `advance(60)` (13:30) and `advance(60)` (14:30) in the town: he is still at the car, title `car`, `_count_npcs() == 1` (as `StayGate` did).
- C6 `_load(SHELTER)` at 14:30: he is at `Vector3(593.5, 0, -28.3)`, title `start`.
- C7 `advance(210)` (18:00), `_load(TOWN)`: `_count_npcs() == 0`.
- C8 `director.get_warnings()` is empty.
- C9 the main scene: `load("res://scenes/world/main.tscn").instantiate()` (not in the tree), find the node of type `NpcDirector`: there is exactly 1, `npcs.size() == 1`, `npcs[0].id == "ROGER"`. Then `free()` the instance.
- C10 an instance of `roger_model.tscn` is an `Npc`, its `get_interaction()` is not null, and it is still in the group `npcs` (the paint bake reads that group).

Run: the test command. Expected: C1 to C6, C9 and C10 fail (no spots, the copies are still in the levels, no director in the main scene, `roger_model.tscn` is not an `Npc`). C7 and C8 can pass.

- [ ] **Step 4: Change the 4 scenes**

- `roger_model.tscn`: add the `ext_resource` of `res://scenes/characters/npcs/npc.gd` and the line `script = ExtResource(...)` on the root node `RogerModel`. Nothing else. The node names and the group `npcs` stay.
- `town_exterior.tscn`: remove the nodes `Npcs/RogerCar` (with its `InteractionComponent` override and `CarHours`) and `Npcs/RogerOutside` (with `MorningHours`), and the two lines `[editable path="Npcs/RogerCar"]` and `[editable path="Npcs/RogerCar/InteractionComponent"]`. Add under `Npcs` two `Marker3D` nodes with the script `npc_spot.gd`: `TownMayorCar` (`spot_id = "town_mayor_car"`) and `TownShelterFront` (`spot_id = "town_shelter_front"`), with the transforms of the table. Remove an `ext_resource` line (`gate`, `stay_gate`, `t_roger`) only if `grep` shows that no line of the file uses its id.
- `roger_shelter_interior.tscn`: the same. Remove `Npcs/RogerModel` with `NotAtCar`. Add `Npcs/ShelterBed` (`spot_id = "shelter_bed"`).
- `main.tscn`: add the node `NpcDirector` (an instance of `npc_director.tscn`) with the parent `WorldView/World`, after `LevelLoader`, with `npcs` = a list that holds the `ext_resource` of `roger.tres`. Write the array in the form that Godot writes for an `Array[NpcData]` export: make it with a temporary script first (set `npcs`, pack a scene, save it to the scratch folder, read the line) and copy that form.

Before the edit: `grep -rn "RogerCar\|RogerOutside\|Npcs/RogerModel" --include=*.gd --include=*.tscn --include=*.tres .` must show only the lines of these two levels (a comment in `Roger day1.dialogue` names `RogerOutside`: it stays, step 3 changes that file).

- [ ] **Step 5: Run the test, the spot check and the game**

```bash
$G --headless --import --path .
timeout 300 $G --headless --fixed-fps 60 --quit-after 3000 --path . res://scenes/test/_tmp_npc_director/test.tscn 2>&1 | grep -E "FAIL|RESULT|SCRIPT ERROR"
timeout 300 $G --headless --path . res://scenes/test/npc_spot_check/npc_spot_check.tscn 2>&1 | grep -E "SPOT CHECK|level"
timeout 300 $G --headless --path . --quit-after 600 2>&1 | grep -E "ERROR|WARNING|SCRIPT"
```

Expected: `RESULT: 41 passed, 0 failed` (12 + 19 + 10). `SPOT CHECK: 0 problems`, exit 0. The game run shows only the 2 exit messages.

- [ ] **Step 6: Commit**

```bash
git add data/npcs/roger scenes/test/npc_spot_check scenes/characters/npcs/models/roger_model.tscn scenes/world/levels/town_exterior.tscn scenes/world/levels/roger_shelter_interior.tscn scenes/world/main.tscn
git commit -m "Place Roger with the NpcDirector: one Roger, three spots"
```

---

### Task 4: Documents, clean-up and the full check

**Files:**
- Modify: `README.md`, `documents/decisions.md`
- Delete: `scenes/test/_tmp_npc_director/`

- [ ] **Step 1: Update the README**

- Section 4, the line "An NPC that is in two places during the day has one instance in each place. A `ConditionGate` with hours shows the correct one.": Roger now uses the `NpcDirector`. The other 3 NPCs still use this rule until step 3.
- A new short part in section 4, "NPC places: `NpcSpot`, `NpcData`, `NpcDirector`": what each part is (one line each), the rule "the first true row wins", the table of when a change applies (4 rows, from the spec), how to add a place for Roger (put an `NpcSpot` in the level, give it a unique `spot_id` that starts with the place, add a row in `data/npcs/roger/roger_d1.tres` above the normal rows), and the command of the spot check tool.
- The line "**No NPC schedules:** …" of the prototype rules and the text of **T07**: add one sentence that Roger uses the `NpcDirector` (the new decision entry) and that the old T07 text (`ScheduleEntry`, `ScheduleComponent`, the group `spots`) is replaced by the design document. Do not change the task table.
- The folder list: `data/npcs/`, `scenes/components/npc_spot/`, `scenes/components/npc_director/`, `scenes/test/npc_spot_check/`.

- [ ] **Step 2: Add the decision entry**

The next free number (D78 if nobody added one). Title: "`NpcDirector`: one Roger, his place comes from data". Status: In code, the date, the branch `t07-npc-director`, "Not in `main` yet", and that it changes 4 shared scenes. Content in the style of the file: the problem (3 copies and 3 hour gates for one person); the parts and their files; Roger's 3 rows (the table); the 4 rules of when a change applies; what changed for the player (at 12:00 in the town, Roger does not vanish from the shelter front: he stays until the next level load; before, he changed at once); `StayGate` stays in the project but no level uses it for Roger; the fields `idle_animation` and `leaving_title` of the design wait for the code that reads them; the spot check tool and its command; the tests (41 checks, the spot check, the 600-frame run); **Check:** lines: the lead and the T07 owner must agree (this ends D26 for Roger), and "not seen in the game yet". Add a dated line to D14 and to D26 that points to the new entry.

- [ ] **Step 3: Remove the temporary test**

```bash
rm -r scenes/test/_tmp_npc_director
git status --short
```

Expected: no line with `_tmp_`.

- [ ] **Step 4: The full check**

```bash
$G --headless --import --path .
timeout 300 $G --headless --path . --quit-after 600 2>&1 | grep -E "ERROR|WARNING|SCRIPT"
timeout 300 $G --headless --path . res://scenes/test/npc_spot_check/npc_spot_check.tscn 2>&1 | grep "SPOT CHECK"
timeout 300 $G --headless --editor --path . --quit-after 400 res://scenes/world/levels/town_exterior.tscn 2>&1 | grep -cE "ERROR|SCRIPT"
```

Expected: only the 2 exit messages; `SPOT CHECK: 0 problems`; `0` for the editor run.

- [ ] **Step 5: Commit, and report**

```bash
git add ../README.md ../documents/decisions.md
git commit -m "Record the NpcDirector and Roger's data in the documents"
```

Report to broninx: the test numbers, and what to test in Godot. Reload the project first (new `class_name` scripts). Press Play: (1) leave home in the morning: Roger is in front of his shelter, and his talk is the same as before; (2) go into a building and come out after 12:00: Roger is at the Mayor's car, with the car talk; after the talk he stays there; (3) go into a building and come out: he is not in the town; (4) in the evening he is in his shelter; (5) there is never more than one Roger; (6) his outline, the click walk to him and the painted look are as before. In the editor: open `town_exterior.tscn`, select `Npcs/TownMayorCar`, and see the field `Spot Id`. Also say what the lead must decide (D26, T07).
