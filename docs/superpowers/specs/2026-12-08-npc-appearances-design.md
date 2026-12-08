# NPC appearances: the story state decides where each NPC is and what it says

Date: 2026-12-08. Asked by broninx. Size: a project (4 steps, each one can merge alone).
This is a new design for task T07 ("NPC schedules"). It replaces decision D26.
The owner of T07 and the lead must agree before the code starts.

## Intent

Now an NPC that is in more than one place during the day is more than one copy in the
level scenes. A `ConditionGate` with hours shows the correct copy. Roger has 3 copies.
His dialogue file then checks the hours again to choose the talk.

This does not grow. The game will have more days, and more than one path through each
day. broninx wants NPCs that are in different places and say different things because
of what the player did and decided. Later the NPCs must also walk in the world.

So the place and the dialogue of an NPC become data. One part reads the data and the
story state, and puts each NPC in its place.

## How it is now

| NPC copy | Level | Rule in the scene | Rule again in the dialogue file |
| --- | --- | --- | --- |
| `Npcs/RogerOutside` | `town_exterior` | `ConditionGate` 7 to 12 | `is_between(7, 9)` |
| `Npcs/RogerCar` | `town_exterior` | `StayGate` 12 to 13 | `is_between(12, 13)` |
| `Npcs/RogerModel` | `roger_shelter_interior` | `ConditionGate` 14 to 7 | `is_between(17, 22)` |
| `Npcs/NehaModel` | `pub_interior` | none | hours in `neha_day1.dialogue` |
| `Npcs/MayorModel`, `Npcs/PrAgentModel` | `town_hall_interior` | none | hours and events in the dialogue |

The rules of the world are written in 4 forms:

| Part | Its rule fields |
| --- | --- |
| `ConditionGate` | `min_day`, `max_day`, `from_hour`, `to_hour`, `moods` (tick boxes), `min_distortion`, `required_flags` |
| `DialogueTrigger` | `hours` (list of ranges), `moods` (names), `required_events`, `blocked_events`, `once_event` |
| `Door` | `open_hours` (list of ranges) |
| `.dialogue` files | `if TimeManager.is_between(...)`, `if EventManager.check_event(...)` |

`required_flags` of `ConditionGate` looks for an autoload `StoryFlags`, which does not
exist. No scene uses that field.

## Goals

- One NPC is one node. It is in one place at a time.
- To put an NPC in a new place for a new day or a new story path, a person adds one row
  of data. No level scene changes.
- A row can ask for a day, hours, moods and story events (`EventManager`).
- A row names the dialogue and the title that the NPC has in that place.
- A rule is written in one form, in one script (`StoryCondition`).
- `ConditionGate` can read story events.
- An NPC moves through one function, `go_to_spot()` (decision D14). It teleports now.
  A later step can make it walk, with no change in the data.

## Non-goals

- NPCs that walk. This design only keeps the door open for it (see "Later").
- Numbers in the story state (for example trust from 0 to 10). Events stay true or false.
- A change of `DialogueTrigger` and `Door` to `StoryCondition`. That is step 4, optional.
- The save file. Nothing here is saved: all of it is computed from the clock, the mood
  and the events. Saving the events is task T14.
- The Mayor at the archive desk (`DialogueCue`). He appears during a dialogue. He stays
  as he is.

## Anti-goals

- No new autoload, no new signal on a manager, no change to `project.godot`.
- No level path as plain text in the data (see D76: a moved level breaks such a path).
- An NPC must never be in two places.
- An NPC must never appear or disappear while the camera shows it (Staging Rule, D13).
- No writer must open a level scene to move an NPC.

## Approaches

| Approach | Result | Decision |
| --- | --- | --- |
| A. Keep the copies, add events to each gate | Small work. The same problem with more fields: more copies and more gates for each day and path. | Not chosen. |
| B. Schedules by hours (T07 as in the README) | No more copies. But it knows only the clock, not the story. | Not chosen. |
| C. A list of appearances for each NPC, read by a director | One row for each "where, when, which dialogue". Days and paths are rows. | **Chosen by broninx (2026-12-08).** |
| D. NPCs that decide alone (needs, goals) | Very different each time. A story cannot be written on top of it, and the clock moves only in dialogues. | Not chosen. |

For an NPC that moves while the player can see it, broninx chose (2026-12-08): teleport
out of view now (way A below), short walks later, never a full dialogue during a walk.

## The design

```
 1. FACTS          EventManager, TimeManager, EmotionManager (they exist)
                        |
 2. RULES          StoryCondition (resource): is_met() -> bool
                        |
 3. APPEARANCES    NpcData -> NpcSchedule -> NpcAppearance (resources, .tres files)
                        |
                   NpcDirector (one node in main.tscn) -> Npc.go_to_spot(NpcSpot)
```

### StoryCondition (resource, `data/story/story_condition.gd`)

All fields must be true (AND). A field with its default value is ignored.

| Field | Type | Default | Meaning |
| --- | --- | --- | --- |
| `min_day`, `max_day` | int | 1, 0 | Day range. `max_day` 0 means no limit. |
| `hours` | `Array[Vector2i]` | empty | Each item is (first hour, end hour), as in `Door`. Empty means any time. A range can cross midnight. |
| `moods` | flags | 0 | Tick boxes, as in `ConditionGate`. 0 means any mood. |
| `min_distortion` | int | 0 | 0 to 3. |
| `required_events` | `PackedStringArray` | empty | Events that must all be true. |
| `blocked_events` | `PackedStringArray` | empty | If one of them is true, the condition is false. |

- `is_met() -> bool` reads the three managers. It changes nothing.
- `get_unknown_events() -> PackedStringArray` gives the event names that are not in
  `data/events.json`, for editor warnings and for the test.
- It does not listen to signals. The part that uses it listens, as `ConditionGate` does.
- It must not run `is_met()` in the editor (the managers are not there).

### ConditionGate (step 1)

- It keeps its Inspector fields, so the 3 gates in the levels do not change.
- `required_flags` goes away. New fields: `required_events`, `blocked_events`.
- Inside, it fills a `StoryCondition` from its fields and asks `is_met()`. So the rule
  logic is in one script. `invert` and `_extra_check()` stay in the gate.
- It also listens to `EventManager.event_changed` and `events_reloaded`.
- Its editor warning names each unknown event.

### NpcSpot (`scenes/components/npc_spot/`)

- A `Marker3D` with one field, `spot_id` (for example `town_mayor_car`). It is in the
  group `npc_spots`. Its position and its rotation are the place and the look direction.
- A `spot_id` is unique in the whole game. The name starts with the place.
- The level designer puts the spots in the level scenes. This is the only level work.

### NpcAppearance, NpcSchedule, NpcData (resources, `data/npcs/`)

| Resource | Fields | File |
| --- | --- | --- |
| `NpcAppearance` | `spot_id`, `condition: StoryCondition`, `dialogue: DialogueResource`, `title` (default `start`), `idle_animation` (optional), `leaving_title` (optional, for the later walks) | Inside a schedule file |
| `NpcSchedule` | `appearances: Array[NpcAppearance]`, in order | One for each NPC and each day: `data/npcs/roger/roger_d1.tres` |
| `NpcData` | `id` (for example `ROGER`, as in `evidence.json`), `scene: PackedScene`, `schedules: Array[NpcSchedule]`, in order | `data/npcs/roger/roger.tres` |

- **The first true row wins.** The director reads the schedules in order, and in each
  schedule the rows in order. So the special cases go on top, and the normal day below.
- A row has no level path. The director looks for the `spot_id` in the loaded level.
  If the spot is not there, the NPC is in another level, so it is not in the tree.
- If no row is true, the NPC is not in the world.

Roger in step 2. The rows have the same hours, dialogue and titles as his 3 copies
have now, so no dialogue file changes in that step:

| Order | `spot_id` | Condition | Dialogue |
| --- | --- | --- | --- |
| 1 | `town_mayor_car` | 12 to 13 | `Roger day1.dialogue`, `car` |
| 2 | `town_shelter_front` | 7 to 12 | `Roger day1.dialogue`, `start` |
| 3 | `shelter_bed` | 14 to 7 | `Roger day1.dialogue`, `start` |

- These rows have no day limit, like the gates now. The day changes at midnight, so a
  row "day 1, 14 to 7" is false from 00:00 to 07:00. Day limits come with the content of
  day 2, and a range across midnight then needs two rows or a day range.
- In step 3 each row names the talk itself (`roger_day1_shelter`, `roger_day1_car`,
  `roger_day1_evening`), and the hour checks at the start of `Roger day1.dialogue` go.
  The event checks ("you already talked") stay in the dialogue files, or become rows.

A story path is one more row on top, for example: `town_hall_door`, day 2, 9 to 12,
`required_events` = `ROGER_D1_got_flyer`.

### Npc (`scenes/characters/npcs/npc.gd`, on the root of each NPC scene)

- `go_to_spot(spot: NpcSpot)`: the only function that moves an NPC (D14). It teleports.
- `set_dialogue(resource, title)`: sets the public fields of its `InteractionComponent`.
- It finds its `InteractionComponent` and its `CharacterModel` among its own children.
  So nobody sets a node reference by hand in the 4 NPC scenes.

### NpcDirector (`scenes/components/npc_director/`, one node in `main.tscn`)

- Field: `npcs: Array[NpcData]`. It finds the `LevelLoader` in the group `level_loader`.
- It owns one `Npc` node for each `NpcData` that is in the loaded level. The node is a
  child of the level, so it goes away with the level.
- It listens to `LevelLoader.level_changed`, `TimeManager.time_changed`,
  `EmotionManager.mood_changed` and `distortion_changed`, `EventManager.event_changed`
  and `events_reloaded`, `SaveManager.game_loaded`, `GameManager.state_changed`.
- It checks only in `EXPLORATION`, like `ConditionGate`. A change during a dialogue
  waits for the end of the dialogue.

When it changes an NPC (way A, the Staging Rule):

| Case | When it applies |
| --- | --- |
| A level loads | At once, in each game state (also the town of the main menu). Each NPC with a spot in this level is made at its spot. |
| The NPC stays at its spot, only the dialogue of the row changes | At once. |
| The NPC is not in this level, and its new row has a spot in this level (it arrives) | When the camera does not show the spot (`Camera3D.is_position_in_frustum()`). The director checks again each second until then. |
| The NPC is in this level, and its new row has another spot or no spot (it leaves or moves) | At the next level load. Until then it stays, with the dialogue of its old row. |

The last case is what `StayGate` does now for Roger at the car. With the director, all
NPCs have it, and `StayGate` is not necessary for NPCs.

- Public, for the debug panel and the tests: `get_active_appearance(npc_id)`,
  `get_npc(npc_id)`, `refresh()`.
- It must not change the clock, the mood or the events. It must not use `get_parent()`.
- It must not open a dialogue. The `InteractionComponent` of the NPC does that.

## Steps

Each step is one branch and one pull request. The game works after each step.

| Step | Work | Shared files it changes |
| --- | --- | --- |
| 1 | `StoryCondition`. `ConditionGate` uses it and reads events. The README text of `ConditionGate` ("Required Flags") and of T15 changes. | `condition_gate.gd`, `README.md` |
| 2 | `NpcSpot`, `NpcAppearance`, `NpcSchedule`, `NpcData`, `Npc`, `NpcDirector`. Roger only: 3 spots, 1 data file, his 3 copies and 3 gates go away. | `main.tscn`, `town_exterior.tscn`, `roger_shelter_interior.tscn`, `roger_model.tscn` |
| 3 | Neha, the Mayor, the PR agent. Remove the hour checks from the start of their dialogue files and of Roger's. | `pub_interior.tscn`, `town_hall_interior.tscn`, 3 NPC scenes, the router dialogues |
| 4 (optional) | `DialogueTrigger` and `Door` use `StoryCondition`. The debug panel shows the active row of each NPC. | 2 components, `core/debug_panel/` (the lead) |

Later, not in this design: the walks.

- `go_to_spot()` walks when the old spot and the new spot are both in the loaded level.
  It walks only to the nearest door or out of the camera view, then it teleports.
- During a walk the NPC is blocked (`InteractionComponent.block(&"moving")`). If the row
  has a `leaving_title`, a click gives that one line in place of the block.
- NPC paths need the navigation map. `LevelNavigation` sets the cell size of the default
  map to 0.1 m (D75): keep it, or give the NPCs their own map.
- The click walk of the MC goes to the place where the object was at the click. For an
  NPC that moves, `player.gd` must follow it.

## Tests

Each step has a temporary headless test scene in `scenes/test/_tmp_<name>/`, written
first and seen to fail, then removed (CLAUDE.md).

| Step | The test checks |
| --- | --- |
| 1 | `StoryCondition.is_met()` for each field alone and together (day, hours across midnight, mood, distortion, required and blocked events). A gate with `required_events` opens when the event is set, and closes after `EventManager.reset()`. The 3 old gates give the same result as before. |
| 2 | Roger is at the correct spot for 08:00, 12:30 and 18:00. He is never 2 nodes. He has the correct dialogue and title. He stays at the car after 13:00 until the level loads again. He arrives at a spot only when the camera does not show it. An unknown `spot_id` or event name gives a warning. |
| 3 | The same for the other 3 NPCs. Each day-1 dialogue that opened before still opens at the same hours. |
| All | One check reads each `NpcData`, loads each level, and fails if a `spot_id` is in no level or in two levels. |

Then `godot --headless --import`, a run of 600 frames, and a Play test by a person.

## Left to the builder

- The exact names of private functions and signals inside the new scripts.
- How `ConditionGate` copies its fields into its `StoryCondition` (once, or at each check).
- The size and the form of the editor gizmo of `NpcSpot`.
- How the director asks the camera (the group `player_camera`, or the viewport camera).

## Open points (for broninx and the lead)

1. The owner of T07 and the lead must agree to this design and to the end of D26.
2. Step 2 and step 3 change level scenes that other people own. Ask who has them open.
3. Step 3 changes dialogue files of the writers (only the hour checks at the start).
4. The README text of T07 and D14, D26 must change when step 2 merges. A new decision
   entry records this design.
5. Step 1 ends task T15 without a `StoryFlags` autoload: `EventManager` is the store of
   story facts. This answers Q1 and Q10 of the decision log. The lead must agree.
6. Now Roger is outside from 9 to 12, but his dialogue gives only the "busy" line in
   those hours. The gate hours and the dialogue hours do not match. The writers decide
   in step 3 what a row does in such hours.
