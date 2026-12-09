# ==============================================================================
#  NPC DIRECTOR  (component, task T07)
# ==============================================================================
#  TASK
#    Put each NPC where its data says. There is ONE node of each NPC, or none.
#    The data of an NPC (NpcData, data/npcs/) is a list of rows: "at this
#    spot, when this rule is true, with this dialogue". The first true row
#    wins. The director finds the spot of that row (an NpcSpot) in the level
#    that is loaded now. If the spot is not in this level, the NPC is in
#    another level, so it has no node.
#
#  HOW TO USE IT
#    One node in the main scene, next to the LevelLoader. Add each NpcData
#    file to "Npcs". The director finds the LevelLoader in the group
#    "level_loader". Others find the director in the group "npc_director".
#
#  WHEN IT CHANGES AN NPC  (GDD: Staging Rule. The player never sees a jump.)
#    1. A level loads: at once, in each game state. Each NPC whose active row
#       has a spot in this level is made at that spot.
#    2. The NPC stays at its spot and only the row changes: the dialogue
#       changes at once.
#    3. The NPC is not in this level and its new row has a spot here (it
#       arrives): only when the camera does not show the spot. The director
#       checks again each second until then.
#    4. The NPC is in this level and its new row has another spot, or no row
#       is true (it leaves or moves): at the next level load. Until then it
#       stays, with the dialogue of the LAST row of its place. So the last
#       row of each place must have a title that works at each hour. (Not
#       the old row: the clock can jump over rows, and then the old title
#       can be a talk of another part of the day.)
#    Cases 2 to 4 are checked only in EXPLORATION. A change during a dialogue
#    waits until the dialogue ends.
#
#  A SECOND BODY THAT THE LEVEL HOLDS  (a "double")
#    A level can hold a body of an NPC itself: the Mayor that a DialogueCue
#    shows at the archive desk (town_hall_interior.tscn). The director does
#    not make it and does not move it. It gives it the same dialogue as the
#    node of the NPC, so the two bodies say the same thing. A double is an
#    Npc in the group "npcs", made from the scene of the NpcData.
#
#  SIGNALS IT LISTENS TO
#    - LevelLoader.level_changed
#    - TimeManager.time_changed
#    - EmotionManager.mood_changed, EmotionManager.distortion_changed
#    - EventManager.event_changed, EventManager.events_reloaded
#    - SaveManager.game_loaded
#    - GameManager.state_changed
#
#  PUBLIC API  (for the debug panel and the tests)
#    - get_npc(npc_id) -> Npc                         : the node, or null if
#                                                       the NPC is not in the
#                                                       loaded level
#    - get_active_appearance(npc_id) -> NpcAppearance : the row that is
#                                                       APPLIED now, or null
#    - refresh()                                      : check now, in each
#                                                       game state
#    - get_warnings() -> PackedStringArray            : problems of the data
#                                                       and of the level
#    - get_debug_lines() -> PackedStringArray         : one line of text for
#                                                       each NPC (debug panel)
#
#  MUST NOT
#    - Change the clock, the mood or the events. It only reads the managers.
#    - Open a dialogue. The InteractionComponent of the NPC does that.
#    - Use get_parent().
#    - Save anything. After a load it computes the places again.
# ==============================================================================
class_name NpcDirector
extends Node
## Puts each NPC at the spot of its first true row, and gives it the dialogue of that row.

const GROUP: StringName = &"npc_director"
## The group of the NPC scenes (the root of each scene in scenes/characters/npcs/).
const NPC_GROUP: StringName = &"npcs"
## An NPC that waits to arrive (the camera shows its spot) is checked this often.
const ARRIVE_CHECK_SECONDS: float = 1.0
## The camera check uses the spot (the feet) and this height above it (the head).
const SPOT_HEIGHT: float = 1.7

## The NPCs of the game. One NpcData file for each NPC.
@export var npcs: Array[NpcData] = []

var _loader: Node
var _level: Node
# The spots of the loaded level, by spot id.
var _spots: Dictionary[String, NpcSpot] = {}
# The NPC nodes of the loaded level, and the row of each, by NPC id.
var _nodes: Dictionary[String, Npc] = {}
var _rows: Dictionary[String, NpcAppearance] = {}
var _level_warnings: PackedStringArray = PackedStringArray()
# The ids of the NPCs whose scene has no Npc script on its root.
var _bad_scenes: Dictionary[String, bool] = {}
var _timer: Timer


func _ready() -> void:
	add_to_group(GROUP)
	_timer = Timer.new()
	_timer.wait_time = ARRIVE_CHECK_SECONDS
	_timer.timeout.connect(_on_world_changed)
	add_child(_timer)

	TimeManager.time_changed.connect(_on_world_changed)
	EmotionManager.mood_changed.connect(_on_world_changed)
	EmotionManager.distortion_changed.connect(_on_world_changed)
	EventManager.event_changed.connect(_on_world_changed)
	EventManager.events_reloaded.connect(_on_world_changed)
	SaveManager.game_loaded.connect(_on_world_changed)
	GameManager.state_changed.connect(_on_world_changed)

	for warning: String in _get_data_warnings():
		push_warning("NpcDirector: " + warning)
	# Deferred: the LevelLoader may get ready after this node.
	_connect_to_loader.call_deferred()


# --- Public API ---------------------------------------------------------------

## The node of the NPC. Null if the NPC is not in the loaded level.
func get_npc(npc_id: String) -> Npc:
	if not _nodes.has(npc_id):
		return null
	var npc: Npc = _nodes[npc_id]
	if not is_instance_valid(npc):
		_nodes.erase(npc_id)
		_rows.erase(npc_id)
		return null
	return npc


## The row that is applied to the NPC now. Null if it is not in the loaded level.
func get_active_appearance(npc_id: String) -> NpcAppearance:
	if get_npc(npc_id) == null:
		return null
	return _rows.get(npc_id)


## Check now, in each game state. The rules of the camera and of "it stays
## until the next level load" still apply.
func refresh() -> void:
	_check_world()


## One line for each NPC, for the debug panel: where it is and which title it
## has. "here": in the loaded level. "next": the row that it gets at the next
## level load. "waits": it arrives when the camera does not show the spot.
## "away": its spot is in another level.
func get_debug_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for data: NpcData in _get_usable():
		var wanted: NpcAppearance = data.get_active_appearance()
		var applied: NpcAppearance = get_active_appearance(data.id)
		var text: String = data.id + ": "
		if applied != null:
			text += "here, " + _row_text(applied)
			if wanted != applied:
				text += " (next: %s)" % _row_text(wanted)
		elif wanted == null:
			text += "no row"
		elif _has_spot(wanted.spot_id):
			text += "waits, " + _row_text(wanted)
		else:
			text += "away, " + _row_text(wanted)
		lines.append(text)
	return lines


## The problems of the data ("Npcs") and of the loaded level. Empty if all is correct.
func get_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = _get_data_warnings()
	for npc_id: String in _bad_scenes:
		warnings.append("NPC %s: the root of its scene is not an Npc (npc.gd)." % npc_id)
	warnings.append_array(_level_warnings)
	return warnings


# --- The level ----------------------------------------------------------------

func _connect_to_loader() -> void:
	_loader = get_tree().get_first_node_in_group(&"level_loader")
	if _loader == null or not _loader.has_signal(&"level_changed"):
		push_warning("NpcDirector: no LevelLoader in the group 'level_loader'. No NPC is placed.")
		_loader = null
		return
	_loader.connect(&"level_changed", _on_level_changed)
	# The first level may be loaded already.
	_build_level()


func _on_level_changed(_scene_path: String) -> void:
	_build_level()


# A new level: the old NPC nodes went away with the old level. Make each NPC
# that has its active row in this level. This applies in each game state.
func _build_level() -> void:
	_nodes.clear()
	_rows.clear()
	_spots.clear()
	_level_warnings.clear()
	_timer.stop()
	_level = _loader.call(&"get_current_level") as Node if _loader != null else null
	if _level == null:
		return
	_read_spots()
	for data: NpcData in _get_usable():
		var row: NpcAppearance = data.get_active_appearance()
		if row != null and _spots.has(row.spot_id):
			_make_npc(data, row)


func _read_spots() -> void:
	for node: Node in get_tree().get_nodes_in_group(NpcSpot.GROUP):
		var spot := node as NpcSpot
		if spot == null or not _level.is_ancestor_of(spot) or spot.spot_id.is_empty():
			continue
		if _spots.has(spot.spot_id):
			_add_level_warning("Level: the spot id '%s' is on two spots." % spot.spot_id)
			continue
		_spots[spot.spot_id] = spot


func _make_npc(data: NpcData, row: NpcAppearance) -> void:
	var node: Node = data.scene.instantiate()
	var npc := node as Npc
	if npc == null:
		node.free()
		_bad_scenes[data.id] = true
		push_warning("NpcDirector: NPC %s: the root of its scene is not an Npc (npc.gd)." % data.id)
		return
	_level.add_child(npc)
	npc.go_to_spot(_spots[row.spot_id])
	_nodes[data.id] = npc
	_set_dialogue(data, npc, row)


# Gives the dialogue of the row to the node of the NPC, and to each other body
# of this NPC that the level holds itself (see "A SECOND BODY" at the top).
func _set_dialogue(data: NpcData, npc: Npc, row: NpcAppearance) -> void:
	npc.set_dialogue(row.dialogue, row.title)
	_rows[data.id] = row
	for node: Node in get_tree().get_nodes_in_group(NPC_GROUP):
		var double := node as Npc
		if double == null or double == npc or not _level.is_ancestor_of(double):
			continue
		if double.scene_file_path == data.scene.resource_path:
			double.set_dialogue(row.dialogue, row.title)


# --- The world changed ----------------------------------------------------------

# One function for all signals and the timer. They have 0 to 2 arguments.
func _on_world_changed(_a: Variant = null, _b: Variant = null) -> void:
	if GameManager.state == GameManager.State.EXPLORATION:
		_check_world()


func _check_world() -> void:
	if _level == null or not is_instance_valid(_level):
		return
	var somebody_waits: bool = false
	for data: NpcData in _get_usable():
		var row: NpcAppearance = data.get_active_appearance()
		var npc: Npc = get_npc(data.id)
		if npc != null:
			# In the level. Only the dialogue can change. A new row with another
			# spot (or no row) waits for the next level load: until then the
			# NPC has the dialogue of the last row of its place.
			var applied: NpcAppearance = _rows[data.id]
			var next: NpcAppearance = row
			if row == null or row.spot_id != applied.spot_id:
				next = data.get_last_appearance_at(applied.spot_id)
			if next != null and next != applied:
				_set_dialogue(data, npc, next)
			continue
		# Not in the level. It arrives only out of the view of the camera.
		if row == null or not _has_spot(row.spot_id):
			continue
		if _is_in_view(_spots[row.spot_id]):
			somebody_waits = true
		else:
			_make_npc(data, row)
	if not somebody_waits:
		_timer.stop()
	elif _timer.is_stopped():
		_timer.start()


func _row_text(row: NpcAppearance) -> String:
	return "no row" if row == null else "%s > %s" % [row.spot_id, row.title]


func _has_spot(spot_id: String) -> bool:
	return _spots.has(spot_id) and is_instance_valid(_spots[spot_id])


# True if the camera shows the place of the spot (the feet or the head of an
# NPC there). Walls do not count: a spot behind a wall is "in view" too.
func _is_in_view(spot: NpcSpot) -> bool:
	var camera := get_tree().get_first_node_in_group(&"player_camera") as Camera3D
	if camera == null:
		camera = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var feet: Vector3 = spot.global_position
	return camera.is_position_in_frustum(feet) \
			or camera.is_position_in_frustum(feet + Vector3.UP * SPOT_HEIGHT)


# --- The data -------------------------------------------------------------------

# The NpcData items that the director can place: an id, a scene with an Npc
# root, and no other item with the same id before it.
func _get_usable() -> Array[NpcData]:
	var usable: Array[NpcData] = []
	var ids: Dictionary[String, bool] = {}
	for data: NpcData in npcs:
		if data == null or data.id.is_empty() or data.scene == null:
			continue
		if ids.has(data.id) or _bad_scenes.has(data.id):
			continue
		ids[data.id] = true
		usable.append(data)
	return usable


func _get_data_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	var ids: Dictionary[String, bool] = {}
	for index: int in npcs.size():
		var data: NpcData = npcs[index]
		if data == null:
			warnings.append("Npcs, item %d: it is empty." % index)
			continue
		if data.id.is_empty():
			warnings.append("Npcs, item %d: it has no id." % index)
			continue
		if ids.has(data.id):
			warnings.append("NPC %s: the id is in the list two times. Only the first is used." % data.id)
			continue
		ids[data.id] = true
		if data.scene == null:
			warnings.append("NPC %s: it has no scene." % data.id)
		for row: NpcAppearance in data.get_appearances():
			if row.spot_id.is_empty():
				warnings.append("NPC %s: a row has no spot id." % data.id)
			if row.dialogue == null:
				warnings.append("NPC %s: the row at '%s' has no dialogue." % [data.id, row.spot_id])
			elif not row.title.is_empty() and not row.dialogue.get_cues().has(row.title):
				warnings.append("NPC %s: the row at '%s' has the title '%s', which is not in its dialogue file." % [data.id, row.spot_id, row.title])
			if row.condition != null:
				for event_id: String in row.condition.get_unknown_events():
					warnings.append("NPC %s: unknown event '%s'." % [data.id, event_id])
	return warnings


func _add_level_warning(text: String) -> void:
	_level_warnings.append(text)
	push_warning("NpcDirector: " + text)
