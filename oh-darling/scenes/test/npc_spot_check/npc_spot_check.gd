# ==============================================================================
#  NPC SPOT CHECK  (test tool, task T07)
# ==============================================================================
#  TASK
#    Check that the NPC data and the levels agree. Run it after you add or
#    rename an NpcSpot, or after you add a row to an NPC schedule.
#
#  HOW TO RUN IT
#    From the project folder:
#      godot --headless --path . res://scenes/test/npc_spot_check/npc_spot_check.tscn
#    Or open this scene in the editor and press "Run Current Scene" (F6).
#    The last line is "SPOT CHECK: 0 problems" if all is correct. The exit
#    code is 1 if there is a problem.
#
#  WHAT IT CHECKS
#    - Each spot id of a row is on an NpcSpot of a level.
#    - No spot id is in two levels, or two times in one level.
#    - No NpcSpot has an empty id.
#    - Each event name of a row is in data/events.json.
#    - Each row has a dialogue, and each NPC has an id and a scene.
#    - The title of each row is in its dialogue file.
#
#  WHAT IT READS
#    - All the NpcData files (.tres) in DATA_FOLDER and its sub-folders.
#    - All the level scenes (.tscn) in LEVELS_FOLDER.
#
#  RULES
#    - It changes nothing. It is not part of the game.
# ==============================================================================
extends Node
## Checks that each spot id of the NPC data is in exactly one level.

const DATA_FOLDER: String = "res://data/npcs"
const LEVELS_FOLDER: String = "res://scenes/world/levels"

var _problems: int = 0


func _ready() -> void:
	var count: int = run()
	print("SPOT CHECK: %d problems" % count)
	get_tree().quit(1 if count > 0 else 0)


## All the checks. Returns the number of problems. The project check
## (project_check.gd) calls it too.
func run() -> int:
	# spot id -> the levels (file names) that have it, one item for each spot.
	var places: Dictionary[String, PackedStringArray] = {}
	for path: String in _find_files(LEVELS_FOLDER, ".tscn", false):
		_read_level(path, places)
	for spot_id: String in places:
		if places[spot_id].size() > 1:
			_problem("The spot id '%s' is on %d spots: %s." % [spot_id, places[spot_id].size(), ", ".join(places[spot_id])])

	var count: int = 0
	for path: String in _find_files(DATA_FOLDER, ".tres", true):
		var data := load(path) as NpcData
		if data == null:
			continue
		count += 1
		_read_npc(data, path, places)

	print("Read %d NPC data files and %d spot ids." % [count, places.size()])
	return _problems


func _read_level(path: String, places: Dictionary[String, PackedStringArray]) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		_problem("Cannot load the level %s." % path)
		return
	var level: Node = scene.instantiate()
	for spot: NpcSpot in _find_spots(level):
		if spot.spot_id.is_empty():
			_problem("The spot '%s' in %s has no id." % [spot.name, path.get_file()])
			continue
		if not places.has(spot.spot_id):
			places[spot.spot_id] = PackedStringArray()
		places[spot.spot_id].append(path.get_file())
	level.free()


func _read_npc(data: NpcData, path: String, places: Dictionary[String, PackedStringArray]) -> void:
	var who: String = data.id if not data.id.is_empty() else path.get_file()
	if data.id.is_empty():
		_problem("%s has no id." % path.get_file())
	if data.scene == null:
		_problem("NPC %s has no scene." % who)
	for row: NpcAppearance in data.get_appearances():
		if row.spot_id.is_empty():
			_problem("NPC %s: a row has no spot id." % who)
		elif not places.has(row.spot_id):
			_problem("NPC %s: the spot id '%s' is in no level." % [who, row.spot_id])
		if row.dialogue == null:
			_problem("NPC %s: the row at '%s' has no dialogue." % [who, row.spot_id])
		elif not row.title.is_empty() and not row.dialogue.get_cues().has(row.title):
			_problem("NPC %s: the row at '%s' has the title '%s', which is not in its dialogue file." % [who, row.spot_id, row.title])
		if row.condition != null:
			for event_id: String in row.condition.get_unknown_events():
				_problem("NPC %s: the row at '%s' has the unknown event '%s'." % [who, row.spot_id, event_id])


func _find_spots(node: Node) -> Array[NpcSpot]:
	var spots: Array[NpcSpot] = []
	if node is NpcSpot:
		spots.append(node as NpcSpot)
	for child: Node in node.get_children():
		spots.append_array(_find_spots(child))
	return spots


# The files in a folder that end with "extension", in the order of the names.
func _find_files(folder: String, extension: String, with_sub_folders: bool) -> PackedStringArray:
	var files := PackedStringArray()
	var dir := DirAccess.open(folder)
	if dir == null:
		_problem("Cannot open the folder %s." % folder)
		return files
	for file_name: String in dir.get_files():
		if file_name.ends_with(extension):
			files.append(folder.path_join(file_name))
	if with_sub_folders:
		for sub_folder: String in dir.get_directories():
			files.append_array(_find_files(folder.path_join(sub_folder), extension, true))
	return files


func _problem(text: String) -> void:
	_problems += 1
	print("PROBLEM: ", text)
