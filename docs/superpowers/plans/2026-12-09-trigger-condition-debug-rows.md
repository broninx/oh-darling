# Step 4: DialogueTrigger uses StoryCondition, the debug panel shows the NPC rows Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A `DialogueTrigger` checks its conditions with `StoryCondition` and can ask for a day and for the distortion. The debug panel shows where each NPC is and which title it has.

**Architecture:** `DialogueTrigger` keeps its exported fields, so no level scene changes. It fills one `StoryCondition` from them at each check, as `ConditionGate` does (D77). The `NpcDirector` makes the debug text itself (`get_debug_lines()`), and the debug panel only shows it.

**Tech Stack:** Godot 4.7.2, typed GDScript.

**Spec:** `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` (step 4). `Door` is not in this plan: broninx decided to leave it.

## Global Constraints

- Branch `t15-trigger-debug-panel`, made from `broninx-experiments`. Small commits, no co-author lines. Never commit `oh-darling/data/time_of_day/day_night.tres`.
- No behaviour change for the 9 triggers of the game: the same fields, the same result.
- `core/debug_panel/debug_panel.gd` is the lead's file. broninx asked for this change. The panel must hold no game logic.
- No new autoload, no new manager signal, no change to `project.godot`.

## Review Focus

- A trigger with a mood name that does not exist: it never starts (as now), and it says so one time.
- A trigger with no conditions: it starts, as now.
- The panel in a scene with no `NpcDirector` (a test scene): no error.
- An NPC that stays after its hours: the panel shows the old row and the next row.

---

### Task 1: The failing test

**Files:** Create `oh-darling/scenes/test/_tmp_step4/test.gd`, `test.tscn` (temporary, not committed).

- [ ] A trigger is an instance of `dialogue_trigger.tscn` with `when = MANUAL` and a dialogue. The test sets fields with `set()` and reads `can_fire()`.
  - Behaviour now (must pass before and after): K1 `hours` 9 to 12 is false at 07:00 and true at 09:30. K2 `moods` with the mood of now is true, with another mood is false, with `nonsense` is false. K3 `required_events` and `blocked_events`. K4 a true `once_event` is false. K5 not in `EXPLORATION` is false. K6 no conditions is true.
  - New: N1 `min_day = 2` is false on day 1 and true on day 2. N2 `max_day = 1` is true on day 1 and false on day 2. N3 `min_distortion = 1` is false with distortion 0.
  - Panel (an instance of `main.tscn`): P1 08:00 in the town, `get_debug_lines()` of the director has 4 lines, Roger's has `here` and `town_shelter_front > route_morning`, Neha's has `away` and `pub_counter > route_morning`. P2 12:30: Roger's line has `town_shelter_front > busy` and `next: town_mayor_car > car`. P3 the label of the debug panel has the 4 ids.
- [ ] Run it. Expected: K1 to K6 pass, N1 to N3 and P1 to P3 fail.

### Task 2: `DialogueTrigger`

**Files:** Modify `oh-darling/scenes/components/dialogue_trigger/dialogue_trigger.gd`.

**Interfaces:** New exports in the group "Conditions", before `hours`: `min_day: int = 1` (1 to 99), `max_day: int = 0` (0 to 99, 0 = no limit), `min_distortion: int = 0` (0 to 3). New private `_get_condition() -> StoryCondition`. `_is_in_hours()` goes away.

- [ ] `can_fire()`: the dialogue and state check, the `once_event` check, then the mood names become the flags of `StoryCondition.MOOD_NAMES` (a name that is not in the list gives one warning; names but no valid flag: false), then `_get_condition().is_met()`, then the level check. Update the banner. Run the test: K and N pass. Commit `Check the conditions of DialogueTrigger with StoryCondition`.

### Task 3: The debug panel

**Files:** Modify `oh-darling/scenes/components/npc_director/npc_director.gd`, `oh-darling/core/debug_panel/debug_panel.gd`.

**Interfaces:** `NpcDirector.get_debug_lines() -> PackedStringArray`, one line for each usable NPC:

| Case | Line |
| --- | --- |
| In the level, the applied row is the active row | `ROGER: here, town_shelter_front > busy` |
| In the level, the active row is another row or none | `ROGER: here, town_shelter_front > busy (next: town_mayor_car > car)` or `(next: no row)` |
| Not in the level, the spot of the active row is in this level | `ROGER: waits, <spot> > <title>` |
| Not in the level, the spot is in another level | `NEHA: away, pub_counter > route_morning` |
| No row is true | `ROGER: no row` |

- [ ] The panel: a label "NPCs" at the end. It finds the director in the group `npc_director` and calls `get_debug_lines()` if the node has it. No director: `(no NpcDirector)`. It refreshes with the other text, on `EventManager.event_changed`, and each second with a `Timer` (an NPC arrives and a level loads with no manager signal). Update the two banners. Run the test: all pass. Commit `Show the place and the title of each NPC in the debug panel`.

### Task 4: Documents and the end

- [ ] `README.md` (the conditions of a trigger, the debug panel), `documents/decisions.md` (D81). Remove the test. `--import`, 600-frame run, spot check. Self-review. Commit.
