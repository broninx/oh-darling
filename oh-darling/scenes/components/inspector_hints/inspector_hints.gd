# ==============================================================================
#  INSPECTOR HINTS  (editor helper)
# ==============================================================================
#  TASK
#    Make a text field of the Inspector a dropdown of names that exist, so
#    nobody types an event name, a mood name or a dialogue title by hand.
#    A typed name with one wrong letter gives a rule that is never true or
#    an empty dialogue.
#
#  HOW TO USE IT
#    The script that has the field must be a @tool script. Add this function:
#
#        func _validate_property(property: Dictionary) -> void:
#            if not Engine.is_editor_hint():
#                return
#            match String(property.name):
#                "required_events":
#                    InspectorHints.choose_many(property, InspectorHints.get_event_names())
#                "once_event":
#                    InspectorHints.choose_one(property, InspectorHints.get_event_names())
#                "title":
#                    InspectorHints.choose_one(property, InspectorHints.get_titles(dialogue))
#
#    A title list depends on the dialogue field of the same object. Give that
#    field a setter that calls notify_property_list_changed() in the editor,
#    so the list follows the file.
#
#  PUBLIC API  (all static)
#    - choose_one(property, names)  : one text field (String) becomes a dropdown
#    - choose_many(property, names) : each item of a text list
#                                     (PackedStringArray) becomes a dropdown
#    - get_event_names() -> PackedStringArray : the events of data/events.json,
#                                               in the order of the file
#    - get_mood_names() -> PackedStringArray  : the 5 moods
#    - get_titles(dialogue) -> PackedStringArray : the titles of a dialogue
#                                                  file. Empty if no file.
#    - get_sfx_names() -> PackedStringArray : the sound effects of AudioManager
#    - get_spot_ids() -> PackedStringArray  : the ids of the NpcSpot markers in
#                                             the level files, sorted. A new
#                                             spot is in the list after you
#                                             save its level.
#    For the yellow warnings (_get_configuration_warnings()):
#    - has_title(dialogue, title) -> bool : false if the file does not have
#                                           the title. True with no file or
#                                           with an empty title.
#    - get_unknown_events(names) -> PackedStringArray : the names that are
#                                           not in data/events.json.
#
#  RULES
#    - It is for the editor only. The game does not need it: the fields stay
#      String and PackedStringArray, and the scenes hold the same text.
#    - An empty list of names leaves the field as a text box.
#    - A value that is not in the list stays. The dropdown shows its text and
#      no item is selected. The warnings for an unknown event still apply.
#    - To empty a field (for example "Once Event"), click the revert arrow of
#      the Inspector.
#    - A @tool node script must return at the start of _ready() in the editor
#      (Engine.is_editor_hint()). The managers do not work there.
#    - In a @tool script, an exported PackedStringArray must have NO start
#      value ("@export var names: PackedStringArray"). With
#      "= PackedStringArray()" Godot cannot read the default, and it saves
#      the empty list in each scene. With "= []" an export loses the values
#      (D67, D82).
#    - Tested in Godot 4.7.2 (decision D82). Do not change the hint strings
#      without a new test.
# ==============================================================================
@tool
class_name InspectorHints
extends RefCounted
## Gives the Inspector a list of names, so a text field is a dropdown.

## The same file as EventManager.DATA_PATH. The editor has no autoloads.
const EVENTS_PATH: String = "res://data/events.json"
## The script of the AudioManager autoload. Its table SFX_PATHS has the names.
const AUDIO_SCRIPT: String = "res://core/audio_manager.gd"
## The folder of the level scenes. The NpcSpot markers are in these files.
const LEVELS_FOLDER: String = "res://scenes/world/levels"

# The event names, read again when the file changes on the disk.
static var _event_names: PackedStringArray = PackedStringArray()
static var _events_time: int = -1
# The spot ids, read again when a level file changes on the disk.
static var _spot_ids: PackedStringArray = PackedStringArray()
static var _spots_stamp: int = -1


## Makes one text field a dropdown of the names.
static func choose_one(property: Dictionary, names: PackedStringArray) -> void:
	if names.is_empty():
		return
	property["hint"] = PROPERTY_HINT_ENUM
	property["hint_string"] = ",".join(names)


## Makes each item of a text list a dropdown of the names.
static func choose_many(property: Dictionary, names: PackedStringArray) -> void:
	if names.is_empty():
		return
	property["hint"] = PROPERTY_HINT_TYPE_STRING
	property["hint_string"] = "%d/%d:%s" % [TYPE_STRING, PROPERTY_HINT_ENUM, ",".join(names)]


## The event names of data/events.json, in the order of the file.
static func get_event_names() -> PackedStringArray:
	var time: int = FileAccess.get_modified_time(EVENTS_PATH)
	if time == _events_time:
		return _event_names
	_events_time = time
	_event_names = PackedStringArray()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EVENTS_PATH))
	if parsed is Dictionary:
		for key: Variant in (parsed as Dictionary):
			_event_names.append(str(key))
	return _event_names


## The mood names, in the order of the tick boxes of StoryCondition.
static func get_mood_names() -> PackedStringArray:
	return PackedStringArray(StoryCondition.MOOD_NAMES)


## The titles of the dialogue file. Empty if there is no file.
static func get_titles(dialogue: DialogueResource) -> PackedStringArray:
	if dialogue == null:
		return PackedStringArray()
	return dialogue.get_cues()


## The names of the sound effects (the keys of AudioManager.SFX_PATHS).
static func get_sfx_names() -> PackedStringArray:
	var names := PackedStringArray()
	var script := load(AUDIO_SCRIPT) as Script
	if script == null:
		return names
	var table: Variant = script.get_script_constant_map().get(&"SFX_PATHS")
	if table is Dictionary:
		for key: Variant in (table as Dictionary):
			names.append(str(key))
	return names


## The ids of the NpcSpot markers in the level files, sorted. It reads the
## text of the files, so a new spot counts after you save its level.
static func get_spot_ids() -> PackedStringArray:
	var dir := DirAccess.open(LEVELS_FOLDER)
	if dir == null:
		return PackedStringArray()
	var paths := PackedStringArray()
	var stamp: int = 0
	for file_name: String in dir.get_files():
		if file_name.ends_with(".tscn"):
			var path: String = LEVELS_FOLDER.path_join(file_name)
			paths.append(path)
			stamp += FileAccess.get_modified_time(path)
	if stamp == _spots_stamp:
		return _spot_ids
	_spots_stamp = stamp
	var ids: Dictionary[String, bool] = {}
	var regex := RegEx.create_from_string("(?m)^spot_id = \"([^\"]+)\"")
	for path: String in paths:
		for found: RegExMatch in regex.search_all(FileAccess.get_file_as_string(path)):
			ids[found.get_string(1)] = true
	_spot_ids = PackedStringArray(ids.keys())
	_spot_ids.sort()
	return _spot_ids


## False if the dialogue file does not have the title. A title of an imported
## file ("car/start") counts. True with no file or with an empty title: these
## have their own warnings.
static func has_title(dialogue: DialogueResource, title: String) -> bool:
	if dialogue == null or title.is_empty():
		return true
	return get_titles(dialogue).has(title)


## The names that are not in data/events.json. An empty name is not counted.
static func get_unknown_events(names: PackedStringArray) -> PackedStringArray:
	var known: PackedStringArray = get_event_names()
	var unknown := PackedStringArray()
	for event_id: String in names:
		if not event_id.is_empty() and not known.has(event_id):
			unknown.append(event_id)
	return unknown
