# Story Condition Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task (CLAUDE.md: no subagent skills unless the user asks). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One script holds the rules "day, hours, mood, Distortion, story events", and `ConditionGate` uses it, so a gate can read the events of `EventManager`.

**Architecture:** `StoryCondition` is a `Resource` with the rule fields and one function, `is_met()`, that reads `TimeManager`, `EmotionManager` and `EventManager`. `ConditionGate` keeps its Inspector fields, copies them into a private `StoryCondition` at each check, and asks it. The field `required_flags` (it looked for an autoload that does not exist) goes away. Two fields come: `required_events`, `blocked_events`.

**Tech Stack:** Godot 4.7.2, typed GDScript. No new node type, no new autoload.

**Spec:** `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` (this plan is its step 1 only)

## Global Constraints

- Godot is not in the PATH. Use `G=~/apps/Godot_v4.7.2-stable_linux.x86_64`. Run each command from `oh-darling/` (the folder with `project.godot`).
- Branch `t15-story-condition`, made from `broninx-experiments`. Never delete `broninx-experiments`. Local commits are part of this plan. No push and no pull request until broninx asks.
- No `Co-Authored-By` line and no "Generated with" line in a commit.
- No new autoload, no new signal on a manager, no change to `project.godot`, no change to a file in `core/`.
- No level scene changes. The 3 gates in the levels (`from_hour`, `to_hour`, `hide_target`) must give the same result as before.
- An exported packed array has the default `PackedStringArray()`, never `[]` (D67: the web export loses the scene values).
- Static types, tabs, `snake_case`, private names start with `_`, a banner comment at the top of a new script, no `get_parent()`.
- The temporary test is in `scenes/test/_tmp_story_condition/`. It is never in a commit. Task 3 removes it.
- `data/time_of_day/day_night.tres` is changed on the computer of broninx. Never add it to a commit. Use `git add` with exact paths only.
- Event names for the tests come from `data/events.json`: `ROGER_D1_met`, `HOME_D1_took_pill`.
- All paths below are under `oh-darling/`, except `README.md` and `documents/`.

## Review Focus

- A wrong event name in a gate: the editor must show a warning with the name, and the gate must be false in the game, not crash.
- An event that changes during a dialogue: the gate must wait for `EXPLORATION` (Staging Rule), then change.
- `EventManager.reset()` (back to the main menu): a gate that was open because of an event must close.
- The editor: `ConditionGate` is a `@tool` script and the autoloads are not there. `get_unknown_events()` must work with no autoload, and nothing must call `is_met()` in the editor.
- `StayGate` (a child script of `ConditionGate`): it must still keep its target after the hours end.

---

### Task 1: The `StoryCondition` resource

**Files:**
- Create: `data/story/story_condition.gd`
- Test: `scenes/test/_tmp_story_condition/test.gd`, `scenes/test/_tmp_story_condition/test.tscn` (a `Node` root with the script)

**Interfaces:**
- Consumes: `TimeManager.day`, `TimeManager.is_between(start_hour, end_hour)`, `EmotionManager.get_mood() -> String`, `EmotionManager.get_distortion() -> int`, `EventManager.check_event(id) -> bool`.
- Produces:

```gdscript
class_name StoryCondition
extends Resource

const EVENTS_PATH: String = "res://data/events.json"
const MOOD_NAMES: Array[String] = ["fog", "overcast", "clear", "bright", "storm"]

@export_range(1, 99) var min_day: int = 1
@export_range(0, 99) var max_day: int = 0                      # 0 = no limit
@export var hours: Array[Vector2i] = []                        # (first hour, end hour). Empty = any time
@export_flags("Fog", "Overcast", "Clear", "Bright", "Storm") var moods: int = 0
@export_range(0, 3) var min_distortion: int = 0
@export var required_events: PackedStringArray = PackedStringArray()
@export var blocked_events: PackedStringArray = PackedStringArray()

func is_met() -> bool
func get_unknown_events() -> PackedStringArray
```

- [ ] **Step 1: Make the branch**

```bash
git checkout -b t15-story-condition broninx-experiments
git add ../docs/superpowers/specs/2026-12-08-npc-appearances-design.md ../docs/superpowers/plans/2026-12-08-story-condition.md
git commit -m "Add the design for NPC appearances and the plan for step 1"
```

- [ ] **Step 2: Write the failing test**

`test.gd` extends `Node`. It has a helper `_check(ok: bool, text: String)` that prints `PASS` or `FAIL` and counts, and at the end it prints `RESULT: <n> passed, <m> failed` and calls `get_tree().quit(1 if failed > 0 else 0)`. Part A, in `_ready()`:

```gdscript
TimeManager.reset()      # day 1, 07:00
EmotionManager.reset()   # mood clear, Distortion 0
EventManager.reset()
var c := StoryCondition.new()
_check(c.is_met(), "an empty condition is true")
c.min_day = 2
_check(not c.is_met(), "min_day 2 is false on day 1")
c.min_day = 1
c.max_day = 1
_check(c.is_met(), "max_day 1 is true on day 1")
c.max_day = 0
c.hours = _hours([Vector2i(12, 13)])
_check(not c.is_met(), "12 to 13 is false at 07:00")
c.hours = _hours([Vector2i(12, 13), Vector2i(7, 9)])
_check(c.is_met(), "one of two ranges is enough")
c.hours = _hours([Vector2i(22, 8)])
_check(c.is_met(), "22 to 8 crosses midnight and is true at 07:00")
c.hours = _hours([Vector2i(7, 7)])
_check(not c.is_met(), "7 to 7 is never true")
c.hours = _hours([])
c.moods = 1 << 2
_check(c.is_met(), "the Clear box is true in the mood clear")
c.moods = 1 << 0
_check(not c.is_met(), "the Fog box is false in the mood clear")
EmotionManager.shift("energy", 1.0)
_check(EmotionManager.get_mood() != "clear", "the test left the mood clear")
c.moods = 1 << 2
_check(not c.is_met(), "the Clear box is false in the new mood")
c.moods = 1 << StoryCondition.MOOD_NAMES.find(EmotionManager.get_mood())
_check(c.is_met(), "the box of the new mood is true")
c.moods = 0
EmotionManager.reset()
c.min_distortion = 3
_check(not c.is_met(), "min_distortion 3 is false at Distortion 0")
c.min_distortion = 0
c.required_events = PackedStringArray(["ROGER_D1_met", "HOME_D1_took_pill"])
_check(not c.is_met(), "required events are false when not set")
EventManager.set_event("ROGER_D1_met")
_check(not c.is_met(), "one of two required events is not enough")
EventManager.set_event("HOME_D1_took_pill")
_check(c.is_met(), "all required events set is true")
c.blocked_events = PackedStringArray(["ROGER_D1_met"])
_check(not c.is_met(), "a blocked event that is set makes it false")
c.required_events = PackedStringArray(["ROGER_D1_met", "NO_SUCH_EVENT"])
c.blocked_events = PackedStringArray(["ALSO_WRONG"])
_check(c.get_unknown_events() == PackedStringArray(["NO_SUCH_EVENT", "ALSO_WRONG"]), "get_unknown_events names the two wrong events")
_check(StoryCondition.EVENTS_PATH == EventManager.DATA_PATH, "the events file path is the same as in EventManager")
c = StoryCondition.new()
c.max_day = 1
TimeManager.advance(24 * 60)
_check(not c.is_met(), "max_day 1 is false on day 2")
```

`_hours(pairs: Array) -> Array[Vector2i]` makes the typed array.

- [ ] **Step 3: Run the test to see it fail**

```bash
$G --headless --fixed-fps 60 --path . res://scenes/test/_tmp_story_condition/test.tscn
```

Expected: a parse error, because `StoryCondition` does not exist.

- [ ] **Step 4: Write `data/story/story_condition.gd`**

The interface is above. All fields must be true (AND), in this order: days, hours, moods, Distortion, required events, blocked events. `hours` is true if one range is true (`TimeManager.is_between`). `get_unknown_events()` reads `EVENTS_PATH` with `FileAccess` and `JSON` (a static cache is fine), and gives first the unknown names of `required_events`, then those of `blocked_events`. It must not use an autoload. The banner comment says: the task, the fields, "it does not listen to signals: the user of the condition listens", and "do not call `is_met()` in the editor".

- [ ] **Step 5: Import, then run the test to see it pass**

```bash
$G --headless --import --path .
$G --headless --fixed-fps 60 --path . res://scenes/test/_tmp_story_condition/test.tscn
```

Expected: `RESULT: 20 passed, 0 failed`, exit code 0, and no warning about an unknown event (the test never calls `is_met()` with a wrong name).

- [ ] **Step 6: Commit**

```bash
git add data/story/story_condition.gd data/story/story_condition.gd.uid
git commit -m "Add StoryCondition: one script for day, hour, mood and event rules"
```

### Task 2: `ConditionGate` uses `StoryCondition` and reads events

**Files:**
- Modify: `scenes/components/condition_gate/condition_gate.gd`
- Test: `scenes/test/_tmp_story_condition/test.gd` (part B, after part A)

**Interfaces:**
- Consumes: `StoryCondition` (Task 1), `EventManager.event_changed(event_id, value)`, `EventManager.events_reloaded`.
- Produces, on `ConditionGate` (group "Conditions", after `min_distortion`, before `invert`):

```gdscript
@export var required_events: PackedStringArray = PackedStringArray()
@export var blocked_events: PackedStringArray = PackedStringArray()
```

Each of the two has a setter that calls `update_configuration_warnings()`. `required_flags` does not exist after this task. The other public names do not change (`is_met`, `check_now()`, `_extra_check()`, `changed`, `invert`, the Effects fields).

- [ ] **Step 1: Check that no scene uses the old field**

```bash
grep -rn "required_flags" --include=*.tscn --include=*.tres . | grep -v "^./.godot"
```

Expected: no line.

- [ ] **Step 2: Write the failing test (part B)**

A helper `_gate(script: GDScript = ConditionGate) -> ConditionGate` makes a gate with a new `Node3D` as `hide_target`. The test sets the fields, then calls `add_child()` for the target and the gate, then waits 2 frames. Before part B: `TimeManager.reset()`, `EmotionManager.reset()`, `EventManager.reset()`, `GameManager.change_state(GameManager.State.EXPLORATION)`.

```gdscript
# required_events
var g := _gate()
g.required_events = PackedStringArray(["ROGER_D1_met"])
# add, wait 2 frames
_check(not g.is_met and not g.hide_target.visible, "a gate with a required event starts closed")
EventManager.set_event("ROGER_D1_met")
_check(g.is_met and g.hide_target.visible, "the gate opens when the event is set")
EventManager.reset()
_check(not g.is_met, "the gate closes after EventManager.reset()")
# blocked_events
var b := _gate()
b.blocked_events = PackedStringArray(["HOME_D1_took_pill"])
# add, wait 2 frames
_check(b.is_met, "a gate with a blocked event starts open")
EventManager.set_event("HOME_D1_took_pill")
_check(not b.is_met, "the gate closes when the blocked event is set")
# Staging Rule
EventManager.reset()
GameManager.change_state(GameManager.State.DIALOGUE)
EventManager.set_event("ROGER_D1_met")
_check(not g.is_met, "an event during a dialogue does not open the gate")
GameManager.change_state(GameManager.State.EXPLORATION)
_check(g.is_met, "the gate opens when the dialogue ends")
# invert
var i := _gate()
i.required_events = PackedStringArray(["ROGER_D1_met"])
i.invert = true
# add, wait 2 frames
_check(not i.is_met, "invert reverses a true event rule")
# the hours of the level gates, as before
EventManager.reset()
TimeManager.reset()
var car := _gate()
car.from_hour = 12
car.to_hour = 13
var night := _gate()
night.from_hour = 14
night.to_hour = 7
var stay := _gate(StayGate)
stay.from_hour = 12
stay.to_hour = 13
# add the three, wait 2 frames
_check(not car.is_met and not night.is_met and not stay.is_met, "12-13 and 14-7 are closed at 07:00")
TimeManager.advance(330)   # 12:30
_check(car.is_met and stay.is_met and not night.is_met, "12-13 is open at 12:30")
TimeManager.advance(330)   # 18:00
_check(not car.is_met and night.is_met, "14-7 is open at 18:00, 12-13 is closed")
_check(stay.is_met, "a StayGate stays open after its hours")
# the old field and the editor warning
_check(not ("required_flags" in g), "required_flags does not exist")
var w := ConditionGate.new()
w.required_events = PackedStringArray(["NO_SUCH_EVENT"])
_check(", ".join(w._get_configuration_warnings()).contains("NO_SUCH_EVENT"), "the editor warning names an unknown event")
w.free()
```

- [ ] **Step 3: Run the test to see part B fail**

Same command as Task 1 Step 3. Expected: a script error for `required_events` (the field does not exist on `ConditionGate`), or `FAIL` lines in part B.

- [ ] **Step 4: Change `condition_gate.gd`**

- Remove `required_flags`, `_has_all_flags()`, `_get_story_flags()`, `_warned_no_flags`, and the `StoryFlags` lines in `_ready()`.
- Add the two fields. Keep `MOOD_NAMES` in the gate as `StoryCondition.MOOD_NAMES`, or remove it (no other script uses it).
- `_check()` fills one private `StoryCondition` (kept in a variable) from the fields at each call: `hours` is the one range `Vector2i(from_hour, to_hour)`. It returns `is_met()` of the condition and then `_extra_check()`.
- `_ready()` also connects `EventManager.event_changed` and `EventManager.events_reloaded` to `_on_world_changed`.
- `_get_configuration_warnings()` adds one warning for each unknown event: `"Unknown event '%s'. It is not in data/events.json."`. It uses `get_unknown_events()` only.
- Update the banner: the CONDITIONS list (`required_events`, `blocked_events`), the SIGNALS IT LISTENS TO list, and remove the NOTE about `StoryFlags`.

- [ ] **Step 5: Run the test to see all of it pass**

```bash
$G --headless --import --path .
$G --headless --fixed-fps 60 --path . res://scenes/test/_tmp_story_condition/test.tscn
```

Expected: `RESULT: 34 passed, 0 failed`, exit code 0.

- [ ] **Step 6: Check the two code rules that the test cannot check**

```bash
grep -n "PackedStringArray = \[\]" data/story/story_condition.gd scenes/components/condition_gate/condition_gate.gd
grep -n "StoryFlags\|required_flags\|get_parent" data/story/story_condition.gd scenes/components/condition_gate/condition_gate.gd scenes/components/condition_gate/stay_gate/stay_gate.gd
```

Expected: no line from the two commands.

- [ ] **Step 7: Commit**

```bash
git add scenes/components/condition_gate/condition_gate.gd
git commit -m "Make ConditionGate read story events through StoryCondition"
```

### Task 3: Documents, clean-up and the full check

**Files:**
- Modify: `README.md` (section "Lock or hide something: `ConditionGate`", the row "Required Flags")
- Modify: `documents/decisions.md` (a new entry at the end, and one note in the Q1 row)
- Delete: `scenes/test/_tmp_story_condition/`

- [ ] **Step 1: Update the README**

Replace the row `| Required Flags | Story flags (T15). Always false until StoryFlags exists. |` with two rows: `Required Events` ("Events of `data/events.json` that must all be true.") and `Blocked Events` ("If one of these events is true, the gate is false."). Do not change the T15 text and the task table: the lead decides that (see the report in Step 5).

- [ ] **Step 2: Add the decision entry**

The next free number after the last entry of `documents/decisions.md`. Title: "`StoryCondition`: one script for the world rules, and `ConditionGate` reads events". Status: In code, with the date and the branch `t15-story-condition`. Content, in the style of the file: the problem (`required_flags` looked for `StoryFlags`), the two new fields, that the level scenes did not change, that `EventManager` is now the store of story facts for the world, the tests (34 checks), and a **Check:** line: "the lead must agree that this ends T15 and answers Q1 and Q10". It names the design document. In the Q1 row of the open questions, add at the end: "See the new entry: `ConditionGate` now reads `EventManager`."

- [ ] **Step 3: Remove the temporary test**

```bash
rm -r scenes/test/_tmp_story_condition
git status --short
```

Expected: no line with `_tmp_`.

- [ ] **Step 4: The full check**

```bash
$G --headless --import --path .
$G --headless --path . --quit-after 600
```

Expected: no script error and no warning from a gate. The run always ends with these 2 lines, which are not script errors: "6 ObjectDB instances were leaked" and "3 resources still in use".

- [ ] **Step 5: Commit, and report**

```bash
git add ../README.md ../documents/decisions.md
git commit -m "Record StoryCondition and the event fields of ConditionGate"
```

Report to broninx: the test numbers, and what to test in Godot: open `scenes/world/levels/town_exterior.tscn`, select `Npcs/RogerCar/CarHours`, see the two new fields in the Inspector, type a wrong event name and see the yellow warning; then press Play and check that Roger is outside in the morning, at the car at 12:00, and in the shelter in the evening, as before. Ask the lead about T15.
