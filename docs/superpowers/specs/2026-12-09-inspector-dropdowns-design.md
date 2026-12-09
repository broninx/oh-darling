# Dropdowns in the Inspector for names that exist (design)

**Date:** 2026-12-09. **Asked by:** broninx. **Branch:** `t15-inspector-dropdowns` (made from `broninx-experiments`).

## Intent and why

A level maker types event names, mood names and dialogue titles in the Inspector. One wrong letter gives a rule that is never true or an empty dialogue, and it is hard to see. The Inspector must show a dropdown with the names that exist.

## Goals

- Event names: a dropdown from `data/events.json` (10 fields).
- Mood names: a dropdown of the 5 moods (3 fields).
- Dialogue titles: a dropdown of the titles of the dialogue file that the same object has (5 fields).

## Non-goals

- Sound names (`Door.open_sfx`) and spot ids (`NpcAppearance.spot_id`). Later.
- A change of a field name, of a field type or of the data in a scene.

## Anti-goals

- A value that a scene has now must not change or go away, also if it is not in the list.
- No code of a game script must run in the editor because of this.

## Approaches

| | How | Trade-off |
| --- | --- | --- |
| A (chosen) | The built-in `_validate_property()` gives the Inspector the hint `PROPERTY_HINT_ENUM` and the list of names. | The script must be `@tool`. 5 scripts get `@tool` and a guard. |
| B | An editor plugin of our own with an `EditorInspectorPlugin`. | A new plugin in `project.godot` (the lead's file) and more code. |
| C | `@export_enum` with the names in the code. | Works only for a fixed list (the moods). Events and titles come from files. |

broninx chose A. C is used for the 2 mood fields of scripts that do not need `@tool`.

## Tested facts (Godot 4.7.2, headless editor, 2026-12-09)

- A `String` with `PROPERTY_HINT_ENUM` gets the editor `EditorPropertyTextEnum` (a dropdown).
- A `PackedStringArray` with `PROPERTY_HINT_TYPE_STRING` and the hint string `"4/2:a,b"` gets a dropdown for each item. `@export_enum` on a `PackedStringArray` gives the same hint.
- A value that is not in the list stays. The dropdown shows its text with no item selected. An empty value shows as empty.

## Design

- **`InspectorHints`** (`scenes/components/inspector_hints/inspector_hints.gd`, `@tool`, static functions only):
  - `choose_one(property, names)`: one text field becomes a dropdown.
  - `choose_many(property, names)`: each item of a text list becomes a dropdown.
  - `get_event_names()`: the keys of `data/events.json`, in file order. It reads the file again when the file changed.
  - `get_mood_names()`: the 5 moods (`StoryCondition.MOOD_NAMES`).
  - `get_titles(dialogue)`: the titles of a `DialogueResource` (`get_cues()`). Empty if there is no file.
  - An empty list of names leaves the field as a text box.
- Each script with such a field has `_validate_property()`. It does nothing outside the editor.
- A title field depends on the dialogue field of the same object. The dialogue field gets a setter that calls `notify_property_list_changed()` in the editor, so the list follows the file.
- New `@tool` scripts: `StoryCondition`, `NpcAppearance`, `DialogueTrigger`, `Door`, `EventSwitch`. `ConditionGate` and `InteractionComponent` are `@tool` already. The 3 node scripts return at the start of `_ready()` in the editor, and the trigger stops its process functions there.
- `MoodPreset.mood` and the `mood` of the glass rain get `@export_enum` with the 5 names. No `@tool`.
- To empty an optional field (`Once Event`, `Locked Title`), the user clicks the revert arrow of the Inspector.

## Fields

| Case | Fields |
| --- | --- |
| Events | `required_events`, `blocked_events` in `StoryCondition`, `ConditionGate`, `DialogueTrigger`, `Door`. `once_event` in `DialogueTrigger`. `event_id` in `EventSwitch`. |
| Moods | `moods` in `DialogueTrigger`. `mood` in `MoodPreset` and in `glass_rain.gd`. |
| Titles | `dialogue_title` in `InteractionComponent`. `title` in `DialogueTrigger` and `NpcAppearance`. `closed_title` in `Door`. `locked_title` in `ConditionGate` (the file of its `interaction`). |

## Left to the builder

- The exact order of the code in each script.
