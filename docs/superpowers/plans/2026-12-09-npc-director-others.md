# NPC director, step 3: Neha, the Mayor, the PR agent Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The `NpcDirector` places all 4 NPCs. A row of data chooses the talk by the clock. The 3 router dialogues have no `start` title with clock checks.

**Architecture:** The same parts as step 2 (D78). Each NPC gets one `NpcData` file with one schedule. The levels get `NpcSpot` markers in place of the NPC instances. Each router dialogue keeps one title for each part of the day (it holds only the event and evidence checks), and a row names that title.

**Tech Stack:** Godot 4.7.2, typed GDScript, Dialogue Manager.

**Spec:** `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` (step 3).

## Global Constraints

- Branch `t07-npc-director`. Small commits, no co-author lines. Never commit `oh-darling/data/time_of_day/day_night.tres`.
- No behaviour change: at each hour and for each event state, each NPC gives the same first line as before, also an NPC that stays in a place after its hours.
- No dialogue text changes. Only titles, jumps and comments change in the 3 router files.
- No new autoload, no new manager signal, no change to `project.godot`.
- A path is plain text: after a change of a `.dialogue` file run `--import`.
- Godot: `G=~/apps/Godot_v4.7.2-stable_linux.x86_64`, from `oh-darling/`.

## Rulings made in the plan

- **The Mayor at the archive desk** (`Npcs/MayorArchive/MayorModel`, shown by a `DialogueCue`) uses the Mayor's router with the title `start`. The spec says he stays as he is, but `start` goes away. Ruling: the director gives the dialogue of the applied row also to each other `Npc` node of the level that comes from the scene of the same `NpcData` (a "double"). Cost if wrong: about 12 lines in the director to remove, and one `start` title to put back.
- **Clock checks that stay in the dialogue files.** `car` (Roger), `busy` (Roger) and `closed` (Neha) choose a line by the hour. They stay: an NPC that stays in a place after its hours keeps its old row (D78), so the title must work at each hour. For the same reason `busy` gets 2 jumps (07 to 09 and 17 to 22), so it gives the same line as the old `start` did.
- **The NPC scenes have no dialogue of their own.** The director gives it. A scene that names the title `start` would name a title that is not there.
- **The Mayor's id is `CHRIS`** (as in `evidence.json`), the PR agent's is `PR_AGENT`.

## Review Focus

- A Roger that stays at the shelter front, at the car or in the shelter after his hours: the same line as before at each hour (Task 1 simulation).
- The Mayor at the archive desk after the cue: the dialogue of the Mayor's row (Task 2, B3 and B4).
- A model scene used with no director (graphics demo): no error, no dialogue.
- An NPC must not be in a level two times (pub: 1 `Npc`, hall: 2 and the hidden double).
- The spot of each NPC has the same transform as the removed instance.

---

### Task 1: The test and the record of the behaviour now

**Files:** Create `oh-darling/scenes/test/_tmp_npc_step3/test.gd`, `test.tscn` (temporary, not committed).

**Interfaces:** Produces the file `/tmp/claude-1000/s/534265812392/scratchpad/npc_baseline.json`: key `"<file>|<title>|<hour>|<state>"` → the text of the first line (or `<none>`).

- [ ] Step 1: write `test.gd` (`extends Node`). With the user argument `record` it writes the baseline and quits. With no argument it runs the checks.
  - A line: `await DialogueManager.get_next_dialogue_line(resource, title, [], DMConstants.MutationBehaviour.Skip)`. The hour: `TimeManager.reset()`, then `advance(((h - 7 + 24) % 24) * 60 + 30)`. The state: `EventManager.reset()`, `EvidenceManager.reset()`, then the events of the combination.
  - Record: `roger_day1` titles `start` and `car` (events `ROGER_D1_met`, `ROGER_D1_evening`, `ROGER_D1_car`), `neha_day1` `start` (`NEHA_D1_breakfast`, `NEHA_D1_evening`), `chris_d1` `start` (`CML_D1_MORNING1`, `PR_D1_meeting`, `CML_D1_MORNING2_coverband`, `D1_filed_stack`, and 3 evidence states of `harvest_flyer`: no, found, found and discussed with `CHRIS`). Each for 24 hours.
  - Part A (data only), for `ROGER`, `NEHA`, `CHRIS`: for each state and each start hour, a body starts at the spot of the active row. Then 24 hours pass. A row with the same spot gives its dialogue to the body. Another spot or no row changes nothing. At each hour the first line must be equal to the baseline (`car` for the spot `town_mayor_car`, else `start`). A1 Roger, A2 Neha, A3 Chris, A4 the PR agent has one row and it gives a line.
  - Part B (an instance of `res://scenes/world/main.tscn`): B0 the director has the ids `ROGER, NEHA, CHRIS, PR_AGENT`. B1 08:00 town: Roger at `town_shelter_front`, title `route_morning`. B2 pub: `NEHA` at `(156.55, 0, -23.1)`, title `route_morning`, 1 `Npc` in the level. B3 10:30: the same node, title `closed`. B4 hall: `CHRIS` at `(395.6, 0, -31)` title `route_morning`, `PR_AGENT` at `(287.2, 0, -4.7)` title `start`, 3 `Npc` nodes, the double has the Mayor's dialogue and title. B5 12:30: `CHRIS` and the double have `lunch`. B6 town: Roger at the car, title `car`. B7 18:00 shelter: title `route_evening`. B8 `get_warnings()` is empty.
  - Part C (Task 5): C1 the 3 routers have no cue `start`. C2 each of the 4 model scenes has an `Npc` root and no dialogue.
- [ ] Step 2: run with `record`. Expected: the JSON file with 1632 keys.
- [ ] Step 3: run the checks. Expected: FAIL (no `NEHA` data, part B and C fail).

### Task 2: The director gives the dialogue to a double

**Files:** Modify `oh-darling/scenes/components/npc_director/npc_director.gd`.

**Interfaces:** Produces `_set_dialogue(data: NpcData, npc: Npc, row: NpcAppearance) -> void`: it calls `npc.set_dialogue()`, stores the row in `_rows`, and gives the same dialogue to each other `Npc` in the group `npcs` under the level with `scene_file_path == data.scene.resource_path`. `_make_npc()` and `_check_world()` use it. The header comment gets the rule.

- [ ] Step 1: write the function, use it in the 2 places. Step 2: 600-frame run, no script error. Step 3: commit `Give the dialogue of an NPC to its other bodies in the level`.

(Its test is B4 and B5. It can pass only with the data of Task 4.)

### Task 3: The titles for each part of the day

**Files:** Modify `dialogue/characters/roger/roger_day1.dialogue`, `dialogue/characters/neha/neha_day1.dialogue`.

- [ ] Step 1: Roger: add `~ route_morning` (`if not ROGER_D1_met => shelter/start`, else `=> already_shelter`) and `~ route_evening` (`ROGER_D1_evening`, `evening/start`, `already_evening`). At the top of `~ busy` add: `if TimeManager.is_between(7, 9)` → `=> route_morning`, `if TimeManager.is_between(17, 22)` → `=> route_evening`, with a comment. Neha: add `~ route_morning` (`NEHA_D1_breakfast`, `breakfast/start`, `already_breakfast`) and `~ route_evening`. `~ start` stays in this task and jumps to the new titles.
- [ ] Step 2: `--import`, then part A of the test still has the same result for the `start` titles (run `record` to a second file and compare: 0 differences). Step 3: commit `Add a title for each part of the day to Roger's and Neha's routers`.

### Task 4: Spots, data, scenes

**Files:** Create `data/npcs/neha/neha.tres`, `neha_d1.tres`, `data/npcs/chris/chris.tres`, `chris_d1.tres`, `data/npcs/pr_agent/pr_agent.tres`, `pr_agent_d1.tres`. Rewrite `data/npcs/roger/roger_d1.tres`. Modify `scenes/characters/npcs/models/{neha,mayor,pr_agent}_model.tscn`, `scenes/world/levels/pub_interior.tscn`, `town_hall_interior.tscn`, `scenes/world/main.tscn`.

Rows, in order (all in the router file of the NPC, the PR agent in `pr_agent_temp.dialogue`):

| NPC | `spot_id` | Hours | Title |
| --- | --- | --- | --- |
| ROGER | `town_mayor_car` | 12 to 13 | `car` |
| ROGER | `town_shelter_front` | 7 to 9 | `route_morning` |
| ROGER | `town_shelter_front` | 9 to 12 | `busy` |
| ROGER | `shelter_bed` | 17 to 22 | `route_evening` |
| ROGER | `shelter_bed` | 14 to 7 | `busy` |
| NEHA | `pub_counter` | 7 to 10 | `route_morning` |
| NEHA | `pub_counter` | 17 to 2 | `route_evening` |
| NEHA | `pub_counter` | no condition | `closed` |
| CHRIS | `hall_mayor_office` | 7 to 12 | `route_morning` |
| CHRIS | `hall_mayor_office` | 12 to 14 | `lunch` |
| CHRIS | `hall_mayor_office` | 14 to 17 | `route_afternoon` |
| CHRIS | `hall_mayor_office` | no condition | `evening` |
| PR_AGENT | `hall_pr_desk` | no condition | `start` |

- [ ] Step 1: write the data with a temporary scene (`scenes/test/_tmp_npc_step3/make.gd|.tscn`, `ResourceSaver`), not by hand. Scenes: Neha `neha_model.tscn`, Chris `mayor_model.tscn`, PR agent `pr_agent_model.tscn`.
- [ ] Step 2: the 3 model scenes: add the `npc.gd` script to the root (as in `roger_model.tscn`).
- [ ] Step 3: levels: `Marker3D` nodes with `npc_spot.gd` under `Npcs`, with the transform of the instance they replace: `PubCounter` (`pub_counter`), `HallMayorOffice` (`hall_mayor_office`), `HallPrDesk` (`hall_pr_desk`). Remove `Npcs/NehaModel`, `Npcs/MayorModel`, `Npcs/PrAgentModel` and the `ext_resource` lines with no user. `Npcs/MayorArchive` stays.
- [ ] Step 4: `main.tscn`: the 3 new `NpcData` files in `npcs`, after Roger.
- [ ] Step 5: `--import`, the test: part A and B pass, C fails. The spot check: 0 problems. Commit `Place Neha, the Mayor and the PR agent with the NpcDirector`.

### Task 5: Remove `start` and the dialogue of the NPC scenes

**Files:** Modify the 3 router dialogues (`roger_day1`, `neha_day1`, `chris_d1`) and the 4 model scenes.

- [ ] Step 1: delete `~ start` from the 3 routers. Rewrite the header comments (who starts the file, where the hours are). Step 2: in the 4 model scenes remove `dialogue_resource` and its `ext_resource`. Step 3: `--import`, the full test: all pass. 600-frame run, graphics demo 900 frames: no error. Commit `Remove the clock routing from the NPC dialogues`.

### Task 6: Documents and the end

- [ ] `README.md` (the NPC section: the 4 NPCs, how to add a row, the rule for clock checks, the double), `documents/decisions.md` (D80). Remove the temporary test. Full check (`--import`, 600 frames, spot check, the 2 levels in the headless editor). Self-review of the branch diff. Commit `Record step 3 of the NPC director in the documents`.
