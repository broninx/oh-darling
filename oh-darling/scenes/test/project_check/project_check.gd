# ==============================================================================
#  PROJECT CHECK  (test tool)
# ==============================================================================
#  TASK
#    Find the wrong names in the project with no need to play the game. A
#    wrong name in a dialogue file gives no error when you save it: you see it
#    only when the player gets to that line. Run this tool before a pull
#    request.
#
#  HOW TO RUN IT
#    From the project folder:
#      godot --headless --path . res://scenes/test/project_check/project_check.tscn
#    Or open this scene in the editor and press "Run Current Scene" (F6).
#    The last line is "PROJECT CHECK: 0 problems" if all is correct. The exit
#    code is 1 if there is a problem. Each problem has the file and, for a
#    dialogue file, the line.
#
#  WHAT IT CHECKS
#    In each dialogue file (DIALOGUE_FOLDER), in the lines that are not a
#    comment:
#    - Event names (EventManager.set_event, check_event) are in
#      data/events.json.
#    - Sound names (AudioManager.play_sfx, stop_sfx) are in the sound table
#      of AudioManager.
#    - Mood names (after get_mood()) and emotion names (EmotionManager.shift)
#      are names of EmotionManager.
#    - Evidence ids and their NPC ids are in data/evidence.json.
#    - Each manager and each function of a manager exists.
#    In each scene of SCENES_FOLDER (not the test scenes):
#    - A title of an InteractionComponent, a DialogueTrigger, a Door or a
#      ConditionGate is in its dialogue file.
#    In each text file of the project:
#    - Each quoted path that starts with "res:" + "//" is a file or a folder.
#    And all the checks of the NPC spot check (npc_spot_check.gd).
#
#  NOTES
#    - It prints the speaker names that have no portrait, with the number of
#      their lines. This is not a problem (MC and the inner voices have no
#      portrait). Read the list: a name with 1 or 2 lines can be a typing
#      error.
#    - KNOWN_PROBLEMS has the problems that were there before this tool. They
#      print as "OLD PROBLEM" and they are not in the count. When you fix one,
#      remove it from the list (the tool tells you).
#
#  LIMITS
#    - It reads the text of the files. It finds a wrong name, not a wrong
#      story.
#    - It does not check a name that the code makes at runtime (a path with
#      "%s", a variable as an event name).
#
#  RULES
#    - It changes nothing. It is not part of the game.
# ==============================================================================
extends Node
## Checks the names in the dialogue files, the titles in the scenes and the
## file paths of the project.

const DIALOGUE_FOLDER: String = "res://dialogue"
const SCENES_FOLDER: String = "res://scenes"
const SPOT_CHECK_SCRIPT: String = "res://scenes/test/npc_spot_check/npc_spot_check.gd"
const EVENTS_PATH: String = "res://data/events.json"
const EVIDENCE_PATH: String = "res://data/evidence.json"
## The start of a project path. In two parts, so this file has no such path
## that is not real.
const RES: String = "res:" + "//"
## The text files that the path check reads.
const TEXT_EXTENSIONS: PackedStringArray = [".tscn", ".tres", ".gd", ".dialogue", ".godot", ".cfg", ".gdshader"]
## The top folders that the path check does not read.
const SKIPPED_FOLDERS: PackedStringArray = [".godot", "addons", "_unused"]
## A field with a dialogue file -> the field with its title.
const TITLE_FIELDS: Dictionary[String, String] = {
	"dialogue_resource": "dialogue_title",
	"dialogue": "title",
	"closed_dialogue": "closed_title",
}
## The problems from before this tool (decision D79): "file -> path", with no
## "res:" + "//" at the start. The owners of these files must fix them.
const KNOWN_PROBLEMS: PackedStringArray = [
	"art/portraits/portrait_major.tscn -> art/portrait/portrait_major.jpg",
	"art/portraits/portrait_neha.tscn -> art/portrait/portrait_neha.jpg",
	"art/portraits/portrait_pragent.tscn -> art/portrait/portrait_pragent.jpg",
	"art/portraits/portrait_roger.tscn -> art/portrait/portrait_roger.jpg",
	"core/audio_manager.gd -> audio/music/stems/",
	"scenes/ui/sub_uis/journal.tscn -> scenes/ui/sub_uis/evidence_highlight.gdshader",
	"scenes/ui/sub_uis/journal.tscn -> scenes/ui/sub_uis/ui_dimmer.gdshader",
]

## The problems that the checks found. One text for each problem.
var problems: PackedStringArray = PackedStringArray()
## The items of KNOWN_PROBLEMS that are still there.
var old_problems: PackedStringArray = PackedStringArray()

var _events: Dictionary = {}
var _sounds: Dictionary = {}
var _moods: Dictionary = {}
var _axes: Dictionary = {}
var _evidence: Dictionary = {}
var _evidence_npcs: Dictionary = {}
var _portraits: Dictionary = {}
# speaker name -> the number of its lines, for the speakers with no portrait.
var _speakers: Dictionary[String, int] = {}
var _rules: Dictionary[String, RegEx] = {}


func _ready() -> void:
	if get_tree().current_scene != self:
		return  # A test made this node: it calls the functions itself.
	load_names()
	var count: int = run()
	print("PROJECT CHECK: %d problems (%d old problems, see KNOWN_PROBLEMS)" % [count, old_problems.size()])
	get_tree().quit(1 if count > 0 else 0)


# --- Public API ---------------------------------------------------------------

## Read the correct names from the data files and the managers. Call it one
## time, before the checks.
func load_names() -> void:
	_events = _read_keys(EVENTS_PATH)
	_evidence = _read_keys(EVIDENCE_PATH)
	var evidence_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(EVIDENCE_PATH))
	if evidence_data is Dictionary:
		for evidence_id: Variant in (evidence_data as Dictionary):
			var item: Variant = (evidence_data as Dictionary)[evidence_id]
			if item is Dictionary and (item as Dictionary).get("npc_thoughts") is Dictionary:
				for npc_id: Variant in ((item as Dictionary)["npc_thoughts"] as Dictionary):
					_evidence_npcs[str(npc_id)] = true
	for sound: StringName in AudioManager.SFX_PATHS:
		_sounds[String(sound)] = true
	for mood: String in StoryCondition.MOOD_NAMES:
		_moods[mood] = true
	for axis: String in EmotionManager.AXES:
		_axes[axis] = true
	_read_portraits()
	_rules = {
		"event": RegEx.create_from_string("EventManager\\.(?:set_event|check_event)\\(\\s*\"([^\"]*)\""),
		"sound": RegEx.create_from_string("AudioManager\\.(?:play_sfx|stop_sfx)\\(\\s*\"([^\"]*)\""),
		"axis": RegEx.create_from_string("EmotionManager\\.shift\\(\\s*\"([^\"]*)\""),
		"mood": RegEx.create_from_string("get_mood\\(\\)\\s*(?:==|!=)\\s*\"([^\"]*)\""),
		"mood_list": RegEx.create_from_string("get_mood\\(\\)\\s*in\\s*\\[([^\\]]*)\\]"),
		"quoted": RegEx.create_from_string("\"([^\"]*)\""),
		"evidence": RegEx.create_from_string("EvidenceManager\\.(?:discover_evidence|check_evidence_found|has_new_found_thought)\\(\\s*\"([^\"]*)\""),
		"evidence_npc": RegEx.create_from_string("EvidenceManager\\.(?:discuss_evidence|check_evidence_npc)\\(\\s*\"([^\"]*)\"\\s*,\\s*\"([^\"]*)\""),
		"call": RegEx.create_from_string("\\b(\\w+Manager)\\.(\\w+)\\("),
		"speaker": RegEx.create_from_string("^\\s*([A-Z][\\w ]{0,20}):\\s"),
		"path": RegEx.create_from_string("\"(" + RES + "[^\"\\n]+)\""),
	}


## All the checks on the real project. Returns the number of problems.
func run() -> int:
	var dialogue_files: PackedStringArray = _find_files(DIALOGUE_FOLDER, PackedStringArray([".dialogue"]))
	for path: String in dialogue_files:
		check_dialogue_text(path.trim_prefix(RES), FileAccess.get_file_as_string(path))

	var scenes: int = 0
	for path: String in _find_files(SCENES_FOLDER, PackedStringArray([".tscn"])):
		if path.begins_with(SCENES_FOLDER.path_join("test")):
			continue
		var scene := load(path) as PackedScene
		if scene == null:
			_problem("%s: cannot load the scene." % path.trim_prefix(RES))
			continue
		var root: Node = scene.instantiate()
		check_scene_node(path.trim_prefix(RES), root)
		root.free()
		scenes += 1

	var text_files: int = 0
	var dir := DirAccess.open(RES)
	for folder: String in dir.get_directories():
		if SKIPPED_FOLDERS.has(folder):
			continue
		for path: String in _find_files(RES + folder, TEXT_EXTENSIONS):
			check_paths_text(path.trim_prefix(RES), FileAccess.get_file_as_string(path))
			text_files += 1
	check_paths_text("project.godot", FileAccess.get_file_as_string(RES + "project.godot"))
	for known: String in KNOWN_PROBLEMS:
		if not old_problems.has(known):
			print("NOTE: '%s' is fixed. Remove it from KNOWN_PROBLEMS." % known)

	var spot_problems: int = 0
	var spot_check: Node = (load(SPOT_CHECK_SCRIPT) as Script).new()
	spot_problems = spot_check.call(&"run")
	spot_check.free()

	print("Read %d dialogue files, %d scenes and %d text files." % [dialogue_files.size(), scenes, text_files + 1])
	_print_speakers()
	for text: String in old_problems:
		print("OLD PROBLEM: the path in ", text.replace(" -> ", " does not exist: "))
	return problems.size() + spot_problems


## The names in the text of one dialogue file. "path" is only for the message.
func check_dialogue_text(path: String, text: String) -> void:
	var lines: PackedStringArray = text.split("\n")
	for index: int in lines.size():
		var line: String = lines[index]
		if line.strip_edges().begins_with("#"):
			continue
		var where: String = "%s:%d" % [path, index + 1]
		for found: RegExMatch in _rules["event"].search_all(line):
			_need(where, "event", found.get_string(1), _events)
		for found: RegExMatch in _rules["sound"].search_all(line):
			_need(where, "sound", found.get_string(1), _sounds)
		for found: RegExMatch in _rules["axis"].search_all(line):
			_need(where, "emotion", found.get_string(1), _axes)
		for found: RegExMatch in _rules["mood"].search_all(line):
			_need(where, "mood", found.get_string(1), _moods)
		for found: RegExMatch in _rules["mood_list"].search_all(line):
			for item: RegExMatch in _rules["quoted"].search_all(found.get_string(1)):
				_need(where, "mood", item.get_string(1), _moods)
		for found: RegExMatch in _rules["evidence"].search_all(line):
			_need(where, "evidence", found.get_string(1), _evidence)
		for found: RegExMatch in _rules["evidence_npc"].search_all(line):
			_need(where, "NPC", found.get_string(1), _evidence_npcs)
			_need(where, "evidence", found.get_string(2), _evidence)
		for found: RegExMatch in _rules["call"].search_all(line):
			_check_call(where, found.get_string(1), found.get_string(2))
		var speaker: RegExMatch = _rules["speaker"].search(line)
		if speaker != null and not _portraits.has(speaker.get_string(1)):
			_speakers[speaker.get_string(1)] = int(_speakers.get(speaker.get_string(1), 0)) + 1


## The titles that the nodes of one scene use. "root" is the made scene.
func check_scene_node(scene_path: String, root: Node) -> void:
	_check_node_titles(scene_path, root, root)


## The quoted project paths in the text of one file.
func check_paths_text(path: String, text: String) -> void:
	var seen: Dictionary = {}
	for found: RegExMatch in _rules["path"].search_all(text):
		var target: String = found.get_string(1)
		if seen.has(target) or target.contains("%") or target.contains("{") or target.begins_with(RES + ".godot/"):
			continue
		seen[target] = true
		if FileAccess.file_exists(target) or DirAccess.dir_exists_absolute(target) or ResourceLoader.exists(target):
			continue
		var known: String = "%s -> %s" % [path, target.trim_prefix(RES)]
		if KNOWN_PROBLEMS.has(known):
			old_problems.append(known)
		else:
			_problem("%s: the path '%s' does not exist." % [path, target])


# --- The checks ---------------------------------------------------------------

func _need(where: String, kind: String, text: String, names: Dictionary) -> void:
	if not names.has(text):
		_problem("%s: unknown %s '%s'." % [where, kind, text])


# A call of a manager in a dialogue file: the autoload and its function exist.
func _check_call(where: String, manager: String, function: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var node: Node = tree.root.get_node_or_null(manager)
	if node == null:
		_problem("%s: unknown manager '%s'." % [where, manager])
	elif not node.has_method(function):
		_problem("%s: %s has no function '%s'." % [where, manager, function])


func _check_node_titles(scene_path: String, root: Node, node: Node) -> void:
	var who: String = str(root.get_path_to(node)) if node != root else str(node.name)
	for field: String in TITLE_FIELDS:
		var dialogue := node.get(field) as DialogueResource
		if dialogue == null:
			continue
		var title: String = str(node.get(TITLE_FIELDS[field]))
		if not title.is_empty() and not dialogue.get_cues().has(title):
			_problem("%s: %s: the title '%s' is not in %s." % [scene_path, who, title, dialogue.resource_path.get_file()])
	if node is ConditionGate:
		var gate := node as ConditionGate
		if gate.interaction != null and gate.interaction.dialogue_resource != null and not gate.locked_title.is_empty() \
				and not gate.interaction.dialogue_resource.get_cues().has(gate.locked_title):
			_problem("%s: %s: the locked title '%s' is not in %s." % [scene_path, who, gate.locked_title, gate.interaction.dialogue_resource.resource_path.get_file()])
	for child: Node in node.get_children():
		_check_node_titles(scene_path, root, child)


# --- Helpers ------------------------------------------------------------------

# The speaker names that have a portrait: the keys of "portraits" in the
# balloon scene of the project settings.
func _read_portraits() -> void:
	var balloon_path: String = str(ProjectSettings.get_setting("dialogue_manager/runtime/balloon_path", ""))
	var scene := load(balloon_path) as PackedScene if not balloon_path.is_empty() else null
	if scene == null:
		return
	var balloon: Node = scene.instantiate()
	var portraits: Variant = balloon.get("portraits")
	if portraits is Dictionary:
		for speaker: Variant in (portraits as Dictionary):
			_portraits[str(speaker)] = true
	balloon.free()


func _print_speakers() -> void:
	if _speakers.is_empty():
		return
	var parts := PackedStringArray()
	for speaker: String in _speakers:
		parts.append("%s (%d)" % [speaker, _speakers[speaker]])
	print("NOTE: speakers with no portrait, with the number of lines: ", ", ".join(parts))


func _read_keys(path: String) -> Dictionary:
	var keys: Dictionary = {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for key: Variant in (parsed as Dictionary):
			keys[str(key)] = true
	else:
		_problem("%s: it is not a JSON dictionary." % path.trim_prefix(RES))
	return keys


# The files in a folder and its sub-folders that end with one of the extensions.
func _find_files(folder: String, extensions: PackedStringArray) -> PackedStringArray:
	var files := PackedStringArray()
	var dir := DirAccess.open(folder)
	if dir == null:
		_problem("Cannot open the folder %s." % folder)
		return files
	for file_name: String in dir.get_files():
		for extension: String in extensions:
			if file_name.ends_with(extension):
				files.append(folder.path_join(file_name))
				break
	for sub_folder: String in dir.get_directories():
		files.append_array(_find_files(folder.path_join(sub_folder), extensions))
	return files


func _problem(text: String) -> void:
	problems.append(text)
	print("PROBLEM: ", text)
