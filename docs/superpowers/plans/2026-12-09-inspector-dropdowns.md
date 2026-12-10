# Inspector dropdowns Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Inspector shows a dropdown for event names, mood names and dialogue titles.

**Architecture:** A static helper `InspectorHints` gives the names. Each script with such a field sets the hint in `_validate_property()`, only in the editor.

**Tech Stack:** Godot 4.7.2, typed GDScript, Dialogue Manager.

**Spec:** `docs/superpowers/specs/2026-12-09-inspector-dropdowns-design.md`

## Global Constraints

- No field name, field type or scene data changes.
- A value that is not in the list must stay as it is.
- A `@tool` node script returns at the start of `_ready()` when `Engine.is_editor_hint()` is true.
- `_validate_property()` returns at once when `Engine.is_editor_hint()` is false.
- Godot binary: `~/apps/Godot_v4.7.2-stable_linux.x86_64` (`G`). Run from `oh-darling/`.

## Review Focus

- A scene that has a name that is not in the list: the value stays (test V1).
- A title field with no dialogue file: it stays a text box (test T6).
- The dialogue file changes in the Inspector: the title list follows (test T7).
- A `@tool` script in a level that is open in the editor: no script error (the editor run of the 4 levels).
- The game: the project starts, the spot check gives 0 problems.

---

### Task 1: The test and the helper, then the 3 cases

**Files:**
- Create: `oh-darling/scenes/components/inspector_hints/inspector_hints.gd`
- Modify: `data/story/story_condition.gd`, `data/npcs/npc_appearance.gd`, `data/moods/mood_preset.gd`, `art/vfx/glass_rain/glass_rain.gd`, and in `scenes/components/`: `condition_gate/condition_gate.gd`, `dialogue_trigger/dialogue_trigger.gd`, `door/door.gd`, `event_switch/event_switch.gd`, `interactables/interaction_component.gd`
- Test (temporary): `oh-darling/scenes/test/_tmp_dropdowns/test.tscn`, `test.gd`

**Interfaces (produces):**
- `InspectorHints.choose_one(property: Dictionary, names: PackedStringArray) -> void`
- `InspectorHints.choose_many(property: Dictionary, names: PackedStringArray) -> void`
- `InspectorHints.get_event_names() -> PackedStringArray`
- `InspectorHints.get_mood_names() -> PackedStringArray`
- `InspectorHints.get_titles(dialogue: DialogueResource) -> PackedStringArray`

- [ ] **Step 1: Write the failing test.** A `@tool` scene that runs in the headless editor. It makes an `EditorInspector` for each object and reads the items of the `OptionButton` of each field (for a list, of item 0). Checks: E1 to E10 (the 10 event fields have the 28 event names), M1 to M3 (the 3 mood fields have the 5 moods), T1 to T5 (the 5 title fields have the titles of `roger_day1.dialogue`), T6 (no file: no dropdown), T7 (another file: another list), V1 (a value that is not in the list stays).
- [ ] **Step 2: Run it.** `$G --headless --editor --path . --quit-after 900 res://scenes/test/_tmp_dropdowns/test.tscn`. Expected: all checks but V1 FAIL, no script error.
- [ ] **Step 3: Write `InspectorHints` and the event fields.** Expected after a run: E1 to E10 pass.
- [ ] **Step 4: The mood fields.** Expected: M1 to M3 pass.
- [ ] **Step 5: The title fields and the setters.** Expected: T1 to T7 pass.
- [ ] **Step 6: The checks.** The test 2 times; the 4 levels and `main.tscn` open in the headless editor with no script error; `--import`; a 600-frame run; the spot check. Remove the test.
- [ ] **Step 7: Documents and commit.** README (a short section), `documents/decisions.md` (D82).
