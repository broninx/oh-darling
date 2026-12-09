# ==============================================================================
#  EVIDENCE MANAGER  (autoload)
# ==============================================================================
#  TASK
#    Hold the player's investigation progress: which clues were found, which
#    NPCs discussed them, and which mood-tagged thoughts were recorded in the
#    journal. Static texts live in JSON; only runtime state is saved.
#
#  OWNS (no other script may change these values)
#    - _definitions       : static clue and thought data from evidence.json
#    - _found             : clues the player has found (evidence_id -> true)
#    - _discussed         : clues discussed per NPC (npc_id -> { id: true })
#    - _recorded_thoughts : chronological journal log (evidence, source, mood,
#                           day). Text is resolved live from _definitions.
#
#  SIGNALS IT SENDS
#    - evidence_discovered(evidence_id)        : first time a clue is found
#    - evidence_discussed(npc_id, evidence_id) : first time discussed with NPC
#    - thought_recorded(entry)                 : a new thought was added
#    - journal_reloaded                        : after reset() or load_save_data()
#
#  SIGNALS IT LISTENS TO
#    - none. Reads EmotionManager.get_mood() and TimeManager.day on record.
#
#  PUBLIC API
#    - discover_evidence(id, mood_override = "")        : mark found + log thought
#    - discuss_evidence(npc, id, mood_override = "")    : mark discussed + log
#    - check_evidence_found(id) -> bool                 : true if clue was found
#    - has_new_found_thought(id, mood_override = "")    : true if current mood adds a thought
#    - check_evidence_npc(npc, id) -> bool              : true if discussed
#    - get_evidence_data(id) -> Dictionary              : static clue info (copy)
#    - get_found_evidence_ids() -> Array[String]        : all found clue IDs
#    - get_thoughts_for_evidence(id) -> Array           : resolved thoughts (UI)
#    - get_all_thoughts() -> Array                      : full chronological log
#    - get_save_data() / load_save_data(data) / reset()
#
#  HOW DIALOGUE FILES USE IT
#    do EvidenceManager.discover_evidence("flyer_harvest")
#    [if EvidenceManager.check_evidence_found("flyer_harvest")]
#    [if not EvidenceManager.check_evidence_npc("marco", "flyer_harvest")]
#    do EvidenceManager.discuss_evidence("marco", "flyer_harvest")
#
#  MUST NOT
#    - Write to res://data/evidence.json at runtime. Save state via SaveManager.
#    - Change mood or time values. It only reads them when logging a thought.
#    - Touch Journal UI nodes directly. The UI reads getters or listens here.
#
#  TODO (team decision)
#    - Hook get_save_data() / load_save_data() in SaveManager and reset() in
#      GameManager.new_game().
#    - Decide whether to keep res://data/evidence.json or move to .tres files.
# ==============================================================================
extends Node
## Clues, NPC discussions, and mood-tagged journal thoughts.

signal evidence_discovered(evidence_id: String)
signal evidence_discussed(npc_id: String, evidence_id: String)
signal thought_recorded(entry: Dictionary)
signal journal_reloaded

const DATA_PATH: String = "res://data/evidence.json"

var _definitions: Dictionary = {}               # Static JSON data (read-only)
var _found: Dictionary = {}                     # evidence_id -> true
var _discussed: Dictionary = {}                 # npc_id -> { evidence_id: true }
var _recorded_thoughts: Array[Dictionary] = []  # Chronological journal log


func _ready() -> void:
	_load_definitions()


## Marks an evidence as found and records the discovery thought for the current mood.
func discover_evidence(evidence_id: String, mood_override: String = "") -> void:
	if not _definitions.has(evidence_id):
		push_warning("EvidenceManager.discover_evidence(): unknown evidence_id '%s'." % evidence_id)
		return
	var is_new: bool = not _found.has(evidence_id)
	_found[evidence_id] = true
	if is_new:
		evidence_discovered.emit(evidence_id)
	var mood: String = mood_override if not mood_override.is_empty() else EmotionManager.get_mood()
	_record_thought(evidence_id, "found", mood)


## Marks an evidence as discussed with an NPC and records the NPC thought for the current mood.
func discuss_evidence(npc_id: String, evidence_id: String, mood_override: String = "") -> void:
	if not _definitions.has(evidence_id):
		push_warning("EvidenceManager.discuss_evidence(): unknown evidence_id '%s'." % evidence_id)
		return
	if not _discussed.has(npc_id):
		_discussed[npc_id] = {}
	var is_new: bool = not _discussed[npc_id].has(evidence_id)
	_discussed[npc_id][evidence_id] = true
	if is_new:
		evidence_discussed.emit(npc_id, evidence_id)
	var mood: String = mood_override if not mood_override.is_empty() else EmotionManager.get_mood()
	_record_thought(evidence_id, "npc:" + npc_id, mood)


## Returns true if the player has found the given evidence.
func check_evidence_found(evidence_id: String) -> bool:
	if not _definitions.has(evidence_id):
		push_warning("EvidenceManager.check_evidence_found(): unknown evidence_id '%s'." % evidence_id)
		return false
	return bool(_found.get(evidence_id, false))

## Returns true if inspecting this evidence right now would record a new thought.
func has_new_found_thought(evidence_id: String, mood_override: String = "") -> bool:
	if not _definitions.has(evidence_id):
		return false
	var mood: String = mood_override if not mood_override.is_empty() else EmotionManager.get_mood()
	var new_text: String = _lookup_thought_text(evidence_id, "found", mood)
	if new_text.is_empty():
		return false
	for existing: Dictionary in _recorded_thoughts:
		if existing["evidence_id"] == evidence_id and existing["source"] == "found":
			if existing["mood"] == mood:
				return false
			if _lookup_thought_text(evidence_id, "found", existing["mood"]) == new_text:
				return false
	return true

## Returns true if the player has discussed the given evidence with the given NPC.
func check_evidence_npc(npc_id: String, evidence_id: String) -> bool:
	if not _definitions.has(evidence_id):
		push_warning("EvidenceManager.check_evidence_npc(): unknown evidence_id '%s'." % evidence_id)
		return false
	var npc_map: Dictionary = _discussed.get(npc_id, {})
	return bool(npc_map.get(evidence_id, false))


## Returns a copy of the static definition dictionary (title, icon, etc.) for an evidence.
func get_evidence_data(evidence_id: String) -> Dictionary:
	var def: Dictionary = _definitions.get(evidence_id, {})
	return def.duplicate(true)


## Returns all discovered evidence IDs.
func get_found_evidence_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: String in _found.keys():
		ids.append(key)
	return ids


## Returns resolved thoughts recorded for a specific evidence (ready for Journal UI).
func get_thoughts_for_evidence(evidence_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in _recorded_thoughts:
		if entry.get("evidence_id", "") == evidence_id:
			var resolved: Dictionary = _resolve_entry(entry)
			if not resolved.is_empty():
				result.append(resolved)
	return result


## Returns all recorded thoughts in chronological order (ready for Journal UI).
func get_all_thoughts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in _recorded_thoughts:
		var resolved: Dictionary = _resolve_entry(entry)
		if not resolved.is_empty():
			result.append(resolved)
	return result


func reset() -> void:
	_found.clear()
	_discussed.clear()
	_recorded_thoughts.clear()
	journal_reloaded.emit()


func get_save_data() -> Dictionary:
	return {
		"found": _found.duplicate(),
		"discussed": _discussed.duplicate(true),
		"thoughts": _recorded_thoughts.duplicate(true),
		}


func load_save_data(data: Dictionary) -> void:
	_found.clear()
	var saved_found: Dictionary = data.get("found", {})
	for evidence_id: String in saved_found:
		if _definitions.has(evidence_id) and bool(saved_found[evidence_id]):
			_found[evidence_id] = true

	_discussed.clear()
	var saved_discussed: Dictionary = data.get("discussed", {})
	for npc_id: String in saved_discussed:
		var npc_entries: Variant = saved_discussed[npc_id]
		if not (npc_entries is Dictionary):
			continue
		var valid_entries: Dictionary = {}
		for evidence_id: String in npc_entries:
			if _definitions.has(evidence_id) and bool(npc_entries[evidence_id]):
				valid_entries[evidence_id] = true
		if not valid_entries.is_empty():
			_discussed[npc_id] = valid_entries

	_recorded_thoughts.clear()
	var saved_thoughts: Array = data.get("thoughts", [])
	for item: Variant in saved_thoughts:
		if item is Dictionary and _definitions.has(item.get("evidence_id", "")):
			var clean_entry: Dictionary = item.duplicate()
			clean_entry["day"] = int(clean_entry.get("day", 1))
			_recorded_thoughts.append(clean_entry)

	journal_reloaded.emit()


# Loads static evidence definitions from the JSON file once at startup.
func _load_definitions() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("EvidenceManager: %s not found." % DATA_PATH)
		return
	var text: String = FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("EvidenceManager: invalid JSON in %s." % DATA_PATH)
		return
	_definitions = parsed


# Records a thought entry if text exists for that source/mood and is not a duplicate.
func _record_thought(evidence_id: String, source: String, mood: String) -> void:
	var new_text: String = _lookup_thought_text(evidence_id, source, mood)
	if new_text.is_empty():
		return
	for existing: Dictionary in _recorded_thoughts:
		if existing["evidence_id"] == evidence_id and existing["source"] == source:
			if existing["mood"] == mood:
				return
			if _lookup_thought_text(evidence_id, source, existing["mood"]) == new_text:
				return
	var entry: Dictionary = {
		"evidence_id": evidence_id,
		"source": source,
		"mood": mood,
		"day": TimeManager.day,
		}
	_recorded_thoughts.append(entry)
	thought_recorded.emit(_resolve_entry(entry))


# Attaches the live text from static JSON to a saved thought entry for UI display.
func _resolve_entry(entry: Dictionary) -> Dictionary:
	var evidence_id: String = entry.get("evidence_id", "")
	var source: String = entry.get("source", "")
	var mood: String = entry.get("mood", EmotionManager.MOOD_CLEAR)
	var text: String = _lookup_thought_text(evidence_id, source, mood)
	if text.is_empty():
		return {}
	return {
		"evidence_id": evidence_id,
		"source": source,
		"mood": mood,
		"day": int(entry.get("day", 1)),
		"text": text,
		}


# Looks up the thought text for (evidence_id, source, mood), falling back to "default".
func _lookup_thought_text(evidence_id: String, source: String, mood: String) -> String:
	var def: Dictionary = _definitions.get(evidence_id, {})
	var pool: Dictionary = {}
	if source == "found":
		pool = def.get("found_thoughts", {})
	elif source.begins_with("npc:"):
		var npc_id: String = source.substr(4)
		var npc_map: Dictionary = def.get("npc_thoughts", {})
		pool = npc_map.get(npc_id, {})
	if pool.has(mood):
		return str(pool[mood])
	return str(pool.get("default", ""))
