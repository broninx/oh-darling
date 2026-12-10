# Editor checks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stop more typing errors in the editor and make tests faster: 2 more dropdowns, yellow warnings, event switches in the debug panel, and a Godot warning for code with no type.

**Architecture:** All the work is for the editor or the debug build. `InspectorHints` gets 2 lists and 1 check. The components use the built-in `_get_configuration_warnings()`. The debug panel calls only the public API of the managers.

**Tech Stack:** Godot 4.7.2, typed GDScript.

**Spec:** `docs/superpowers/specs/2026-12-09-inspector-dropdowns-design.md` (the same approach), and the list of ideas that broninx chose on 2026-12-09 (ideas 2, 3, 4, 5).

## Global Constraints

- No game behaviour changes. No field name or field type changes.
- An exported `PackedStringArray` has no start value (D67, D82).
- A `@tool` node script returns at the start of `_ready()` in the editor.
- A level that is saved again must get no new line.
- The debug panel holds no game logic. It calls only the public API of the managers.
- Godot binary: `~/apps/Godot_v4.7.2-stable_linux.x86_64` (`G`). Run from `oh-darling/`.

## Review Focus

- The real levels must get no new yellow warning (test L1).
- A title with an alias (`car/start`) is a correct title (test W1b).
- A door with no rule and no closed dialogue gets no warning (test W3c).
- A new event that is set in the game shows in the panel (test P2).
- The new Godot warning must not stop the game: level "warning", not "error".

---

### Task 1: Dropdowns for sound names and spot ids (idea 5)

**Files:** Modify `scenes/components/inspector_hints/inspector_hints.gd`, `scenes/components/door/door.gd`, `data/npcs/npc_appearance.gd`. Test (temporary): `scenes/test/_tmp_checks/`.

**Interfaces (produces):**
- `InspectorHints.get_sfx_names() -> PackedStringArray` (the keys of `SFX_PATHS` in `core/audio_manager.gd`)
- `InspectorHints.get_spot_ids() -> PackedStringArray` (each `spot_id` in `scenes/world/levels/*.tscn`, sorted)

- [ ] Step 1: the failing editor test: S1 `Door.open_sfx` has the sound names, S2 `NpcAppearance.spot_id` has the spot ids.
- [ ] Step 2: run it, see S1 and S2 fail.
- [ ] Step 3: write the 2 functions and the 2 `_validate_property()` cases.
- [ ] Step 4: run it, see S1 and S2 pass. Commit.

### Task 2: Yellow warnings (idea 2)

**Files:** Modify `inspector_hints.gd`, `interaction_component.gd`, `dialogue_trigger.gd`, `door.gd`, `condition_gate.gd`, `npc_director.gd`, `scenes/test/npc_spot_check/npc_spot_check.gd`.

**Interfaces (produces):** `InspectorHints.has_title(dialogue: DialogueResource, title: String) -> bool` (true if there is no file).

- [ ] Step 1: tests W1 to W7 and L1 (see Review Focus). Run, see them fail.
- [ ] Step 2: the warnings: a title that is not in the file (4 components, the director and the spot check for the NPC rows); a door with a rule and no closed dialogue; an unknown event on a trigger or a door.
- [ ] Step 3: run, see them pass. Commit.

### Task 3: Events in the debug panel (idea 3)

**Files:** Modify `core/debug_panel/debug_panel.gd` (the lead's file). Test (temporary, game mode): `scenes/test/_tmp_checks/panel_test.tscn`.

- [ ] Step 1: test P1 (a tick sets the event), P2 (an event that the game sets ticks the box), P3 (`+1 day` gives day 2). Run, see them fail.
- [ ] Step 2: a list of tick boxes in a scroll box, from `EventManager.debug_get_all_events()`, and the button `+1 day` (`TimeManager.advance(1440)`).
- [ ] Step 3: run, see them pass. Commit.

### Task 4: A Godot warning for code with no type (idea 4)

**Files:** Modify `project.godot` (the lead's file).

- [ ] Step 1: read the setting names from Godot 4.7.2 (`ProjectSettings`), do not guess.
- [ ] Step 2: set the warning for a declaration with no type to "warn". Count the warnings in the game scripts.
- [ ] Step 3: commit. Report the count. No clean-up of old code in this plan.

### Task 5: Checks and documents

- [ ] The editor tests 2 times, the save-again test (0 new lines), `--import`, a 600-frame run, the spot check. Remove the tests.
- [ ] README and `documents/decisions.md` (D83). Commit.
