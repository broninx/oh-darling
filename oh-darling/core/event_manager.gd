# ==============================================================================
#  EVENT MANAGER  (autoload)
# ==============================================================================
#  TASK
#    Track boolean story events (e.g. door unlocked, character met, cutscene
#    seen). Valid event IDs and default states live in res://data/events.json;
#    only runtime state is saved through SaveManager.
#
#  OWNS (no other script may change these values)
#    - _default_events : static registry loaded from events.json (read-only)
#    - _events         : runtime map of event_id -> bool
#
#  SIGNALS IT SENDS
#    - event_changed(event_id, value) : emitted only when an event flips state
#    - events_reloaded                : emitted after reset() or load_save_data()
#
#  SIGNALS IT LISTENS TO
#    - none
#
#  PUBLIC API
#    - check_event(id) -> bool         : true if occurred, false otherwise
#    - set_event(id, value = true)     : mark an event as happened (or off)
#    - get_save_data() / load_save_data(data) / reset()
#
#  HOW DIALOGUE FILES USE IT
#    do EventManager.set_event("met_marco")
#    [if EventManager.check_event("met_marco")]
#    [if not EventManager.check_event("unlocked_attic_door")]
#
#  MUST NOT
#    - Write to res://data/events.json at runtime. Save state via SaveManager.
#    - Call other managers or modify world nodes directly.
#
#  TODO (team decision)
#    - Hook get_save_data() / load_save_data() in SaveManager and reset() in
#      GameManager.new_game().
# ==============================================================================
extends Node
## Boolean story event registry loaded from JSON and persisted via SaveManager.

signal event_changed(event_id: String, value: bool)
signal events_reloaded

const DATA_PATH: String = "res://data/events.json"

var _default_events: Dictionary = {}  # Static defaults from JSON (read-only)
var _events: Dictionary = {}          # Runtime state: event_id -> bool


func _ready() -> void:
	_load_defaults()
	_events = _default_events.duplicate()


## Returns true if the event has occurred, false otherwise.
func check_event(event_id: String) -> bool:
	if not _default_events.has(event_id):
		push_warning("EventManager.check_event(): unknown event_id '%s'." % event_id)
		return false
	return bool(_events.get(event_id, false))


## Marks an event as happened (default true) or resets it to false.
func set_event(event_id: String, value: bool = true) -> void:
	if not _default_events.has(event_id):
		push_warning("EventManager.set_event(): unknown event_id '%s'." % event_id)
		return
	var old_value: bool = bool(_events.get(event_id, false))
	if old_value == value:
		return
	_events[event_id] = value
	event_changed.emit(event_id, value)


## Resets all events back to their default values from events.json.
func reset() -> void:
	_events = _default_events.duplicate()
	events_reloaded.emit()


func get_save_data() -> Dictionary:
	return { "events": _events.duplicate() }


func load_save_data(data: Dictionary) -> void:
	_events = _default_events.duplicate()
	var saved: Dictionary = data.get("events", {})
	for event_id: String in saved:
		if _default_events.has(event_id):
			_events[event_id] = bool(saved[event_id])
	events_reloaded.emit()


# Loads the static event list and initial boolean states from JSON once at startup.
func _load_defaults() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("EventManager: %s not found." % DATA_PATH)
		return
	var text: String = FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("EventManager: invalid JSON in %s." % DATA_PATH)
		return
	_default_events.clear()
	for event_id: String in parsed:
		_default_events[event_id] = bool(parsed[event_id])


## Debug functions
## DEBUG ONLY. Used by the debug panel. Game code must not call this.
func debug_get_all_events() -> Dictionary:
	return _events.duplicate()