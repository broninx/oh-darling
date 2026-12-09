# ==============================================================================
#  STORY CONDITION  (resource)
# ==============================================================================
#  TASK
#    One rule about the state of the world: "day 2, from 9 to 12, in the mood
#    fog, after the MC met Roger, and before the MC filed the stack".
#    This is the ONLY script that knows how to check such a rule. Other parts
#    (ConditionGate now; NPC appearances later) hold a StoryCondition and ask
#    is_met().
#
#  FIELDS (all must be true: AND. A field with its default value is ignored.)
#    - min_day / max_day : day range. max_day 0 = no limit.
#    - hours             : a list of (first hour, end hour). The end hour is
#                          not included. One true range is enough. A range
#                          across midnight is valid (22 to 4). Empty = any time.
#    - moods             : tick boxes. No box ticked = any mood.
#    - min_distortion    : 0 to 3.
#    - required_events   : events of data/events.json that must all be true.
#    - blocked_events    : if one of these events is true, the rule is false.
#
#  PUBLIC API
#    - is_met() -> bool                          : the result now
#    - get_unknown_events() -> PackedStringArray : event names that are not in
#                                                  data/events.json (for editor
#                                                  warnings and tests)
#
#  IT READS
#    TimeManager, EmotionManager, EventManager. It changes nothing.
#
#  RULES
#    - It does not listen to signals. The part that uses the condition listens
#      to the managers and asks again (see ConditionGate).
#    - Do not call is_met() in the editor: the managers are not there.
#      get_unknown_events() is safe in the editor. It reads the file itself.
#    - An exported packed array has the default PackedStringArray(), not []
#      (decision D67).
# ==============================================================================
# @tool: only for the dropdowns of the Inspector (_validate_property()).
@tool
class_name StoryCondition
extends Resource
## A rule about the day, the hour, the mood, the Distortion and the story events.

## The same file as EventManager.DATA_PATH. The editor has no autoloads, so
## the path is here too.
const EVENTS_PATH: String = "res://data/events.json"
## The order of the tick boxes of "moods".
const MOOD_NAMES: Array[String] = ["fog", "overcast", "clear", "bright", "storm"]

## First day, included.
@export_range(1, 99) var min_day: int = 1
## Last day, included. 0 means no limit.
@export_range(0, 99) var max_day: int = 0
## Each item is (first hour, end hour). The end hour is not included.
## Empty means any time. (22, 4) crosses midnight.
@export var hours: Array[Vector2i] = []
## The moods where the rule is true. No box ticked means any mood.
@export_flags("Fog", "Overcast", "Clear", "Bright", "Storm") var moods: int = 0
## The lowest Distortion level where the rule is true.
@export_range(0, 3) var min_distortion: int = 0
## Events of data/events.json that must all be true.
@export var required_events: PackedStringArray = PackedStringArray()
## Events of data/events.json. If one of them is true, the rule is false.
@export var blocked_events: PackedStringArray = PackedStringArray()

# The event names of data/events.json. Read once, for all conditions.
static var _known_events: Dictionary = {}
static var _known_events_loaded: bool = false


## True if all the fields are true now. Do not call it in the editor.
func is_met() -> bool:
	var day: int = TimeManager.day
	if day < min_day:
		return false
	if max_day > 0 and day > max_day:
		return false
	if not _is_hour_met():
		return false
	if moods != 0:
		var index: int = MOOD_NAMES.find(EmotionManager.get_mood())
		if index == -1 or (moods & (1 << index)) == 0:
			return false
	if EmotionManager.get_distortion() < min_distortion:
		return false
	for event_id: String in required_events:
		if not EventManager.check_event(event_id):
			return false
	for event_id: String in blocked_events:
		if EventManager.check_event(event_id):
			return false
	return true


## The names in required_events, then in blocked_events, that are not in
## data/events.json. Safe in the editor.
func get_unknown_events() -> PackedStringArray:
	var known: Dictionary = _get_known_events()
	var unknown := PackedStringArray()
	for event_id: String in required_events:
		if not known.has(event_id):
			unknown.append(event_id)
	for event_id: String in blocked_events:
		if not known.has(event_id):
			unknown.append(event_id)
	return unknown


func _is_hour_met() -> bool:
	if hours.is_empty():
		return true
	for hour_range: Vector2i in hours:
		if TimeManager.is_between(hour_range.x, hour_range.y):
			return true
	return false


static func _get_known_events() -> Dictionary:
	if _known_events_loaded:
		return _known_events
	_known_events_loaded = true
	if not FileAccess.file_exists(EVENTS_PATH):
		push_warning("StoryCondition: %s not found." % EVENTS_PATH)
		return _known_events
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EVENTS_PATH))
	if parsed is Dictionary:
		_known_events = parsed
	else:
		push_error("StoryCondition: invalid JSON in %s." % EVENTS_PATH)
	return _known_events


# The Inspector shows the event fields as dropdowns (see InspectorHints).
func _validate_property(property: Dictionary) -> void:
	if not Engine.is_editor_hint():
		return
	match String(property.name):
		"required_events", "blocked_events":
			InspectorHints.choose_many(property, InspectorHints.get_event_names())
