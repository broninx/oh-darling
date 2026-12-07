# ==============================================================================
#  LEVEL LOADER
# ==============================================================================
#  TASK
#    Holds the one level that is loaded now (the town, or one interior) as its
#    only child. A door asks for a new level, and the loader removes the old
#    level, adds the new one and moves the player to the spawn point.
#    Only one level is in the tree, so only its lights and meshes cost frames.
#
#  HOW TO USE IT
#    Add a LevelLoader node to the main scene, next to the player. Set
#    "Start Level". The player, the sun, the WorldEnvironment and the filters
#    stay in the main scene. They are not part of a level.
#    A door with "Destination Scene" calls change_level() through the group
#    "level_loader". A door without it calls move_player().
#
#  SIGNALS
#    level_changed(scene_path)   after the new level is in the tree.
#
#  START POINT
#    When the game starts, the player goes to the Marker3D in the group
#    "player_spawn" of the start level (home_interior.tscn: PlayerSpawn).
#    Move that marker in the editor to change the place.
#
#  MAIN MENU  (D64)
#    In MAIN_MENU the loader holds "Menu Level" (the town) and puts the
#    player on "Menu Position" (the square). The camera shows the town from
#    far away around that point (PlayerCamera, D58). The graphics
#    calibration measures this view (D62).
#    When the game leaves MAIN_MENU (Play), the paint covers the screen, the
#    start level loads, the player goes to the start point, and the camera
#    jumps to the game view (group "player_camera", jump_to_game_view()).
#    A game that does not start in MAIN_MENU (a debug build, D20) loads the
#    start level at once.
#    "Menu Level" empty: the main menu shows the start level, as before.
#
#  TRANSITION
#    If the main scene has a LevelTransition node (group "level_transition"),
#    a change to another level first waits for the paint to cover the screen.
#    A door inside a level (move_player) does the same.
#    Without that node, the change is instant.
#    Under the paint, the loader asks the paint bake (group "paint_bake") to
#    make the picture of the new place (bake_screen).
#
#  CLICK THROUGH
#    Only the InteractionComponent areas take mouse clicks. Every other
#    physics body (walls, columns, furniture, the player) gets
#    input_ray_pickable = false when it enters the tree, so the click ray
#    passes through it. A door behind a column can still be clicked.
#
#  RULES
#    - It does not use get_parent(). It finds the player in the group "player".
#    - It only moves the player. It does not change the game state. It reads
#      GameManager.state once in _ready() and then listens to state_changed.
#    - It loads the levels that the doors of the current level lead to in the
#      background, so a door does not stop the game while it loads.
# ==============================================================================
extends Node3D

signal level_changed(scene_path: String)

## The level that is loaded when the game starts.
@export_file("*.tscn") var start_level: String = ""
## The level of the main menu (the town, seen from far away). Empty: the main
## menu shows the start level.
@export_file("*.tscn") var menu_level: String = ""
## Where the player stands in the menu level. The menu view is around it.
@export var menu_position: Vector3 = Vector3.ZERO

var _current: Node = null
var _current_path: String = ""
var _scenes: Dictionary[String, PackedScene] = {}
var _requested: Dictionary[String, bool] = {}
var _in_transition: bool = false


func _ready() -> void:
	add_to_group("level_loader")
	get_tree().node_added.connect(_make_click_through)
	for node: Node in get_tree().root.find_children("*", "CollisionObject3D", true, false):
		_make_click_through(node)
	GameManager.state_changed.connect(_on_state_changed)
	if GameManager.state == GameManager.State.MAIN_MENU and not menu_level.is_empty():
		_set_level(menu_level)
		_place_player.call_deferred(menu_position)
	elif not start_level.is_empty():
		_set_level(start_level)
		_move_player_to_start.call_deferred()


# Only interactables take the click ray. See CLICK THROUGH in the banner.
func _make_click_through(node: Node) -> void:
	if node is CollisionObject3D and not node is InteractionComponent:
		(node as CollisionObject3D).input_ray_pickable = false


# Puts the player on the start point of the first level. Without a start
# point, the player stays where the main scene has it.
func _move_player_to_start() -> void:
	var spawn: Node3D = _find_start_point()
	if spawn != null:
		_place_player(spawn.global_position)


# The start point: a Marker3D in the group "player_spawn" inside the level
# that is loaded now. Null if there is none.
func _find_start_point() -> Node3D:
	for node: Node in get_tree().get_nodes_in_group(&"player_spawn"):
		var marker := node as Node3D
		if marker != null and _current != null and _current.is_ancestor_of(marker):
			return marker
	return null


# The game left the main menu (Play): go from the menu level to the start
# level, under the paint. See MAIN MENU in the banner.
func _on_state_changed(new_state: GameManager.State, old_state: GameManager.State) -> void:
	if old_state != GameManager.State.MAIN_MENU or new_state == GameManager.State.MAIN_MENU:
		return
	if menu_level.is_empty() or start_level.is_empty():
		return
	var transition := get_tree().get_first_node_in_group("level_transition") as LevelTransition
	if transition != null:
		_in_transition = true
		await transition.cover()
	if start_level == _current_path or _set_level(start_level):
		_move_player_to_start()
	# The first picture of the game is the normal view, not the far menu view.
	get_tree().call_group(&"player_camera", &"jump_to_game_view")
	if transition == null:
		return
	var bake := get_tree().get_first_node_in_group("paint_bake")
	if transition.enabled and bake != null:
		await bake.call("bake_screen")
	_in_transition = false
	transition.reveal()


## The path of the level that is loaded now.
func get_current_path() -> String:
	return _current_path


## The level node that is loaded now (null if there is none).
func get_current_level() -> Node:
	return _current


## Loads the level at scene_path (if it is not loaded) and moves the player
## to spawn. The change happens at the end of the frame, not during the click.
## With a LevelTransition in the scene, a change to another level waits for
## the paint to cover the screen. A second call during that time is ignored.
func change_level(scene_path: String, spawn: Vector3) -> void:
	if _in_transition:
		return
	var transition := get_tree().get_first_node_in_group("level_transition") as LevelTransition
	if transition == null or scene_path == _current_path:
		_change.call_deferred(scene_path, spawn)
		return
	_change_under_paint(transition, scene_path, spawn)


## Moves the player to spawn in the level that is loaded now (a door to
## another floor, stairs). With a LevelTransition in the scene, the move waits
## for the paint to cover the screen, like a change of level. A second call
## during that time is ignored.
func move_player(spawn: Vector3) -> void:
	if _in_transition:
		return
	var transition := get_tree().get_first_node_in_group("level_transition") as LevelTransition
	if transition == null:
		_change.call_deferred(_current_path, spawn)
		return
	_change_under_paint(transition, _current_path, spawn)


func _change_under_paint(transition: LevelTransition, scene_path: String, spawn: Vector3) -> void:
	_in_transition = true
	await transition.cover()
	_change(scene_path, spawn)
	# The paint bake makes the picture of the new place under the paint. So
	# the player does not see the tiles come one by one.
	var bake := get_tree().get_first_node_in_group("paint_bake")
	if transition.enabled and bake != null:
		await bake.call("bake_screen")
	_in_transition = false
	transition.reveal()


func _change(scene_path: String, spawn: Vector3) -> void:
	if scene_path != _current_path:
		if not _set_level(scene_path):
			return
	_place_player(spawn)


func _place_player(spawn: Vector3) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	player.global_position = spawn
	var body := player as CharacterBody3D
	if body != null:
		body.velocity = Vector3.ZERO


func _set_level(scene_path: String) -> bool:
	var scene := _get_scene(scene_path)
	if scene == null:
		push_error("LevelLoader: cannot load the level %s" % scene_path)
		return false
	if _current != null:
		remove_child(_current)
		_current.queue_free()
	_current = scene.instantiate()
	_current_path = scene_path
	add_child(_current)
	_preload_door_levels()
	level_changed.emit(scene_path)
	return true


func _get_scene(scene_path: String) -> PackedScene:
	if _scenes.has(scene_path):
		return _scenes[scene_path]
	var scene: PackedScene = null
	if _requested.has(scene_path):
		scene = ResourceLoader.load_threaded_get(scene_path) as PackedScene
		_requested.erase(scene_path)
	else:
		scene = load(scene_path) as PackedScene
	if scene != null:
		_scenes[scene_path] = scene
	return scene


# Starts a background load of every level that a door of this level leads to.
# The loaded scenes stay in _scenes, so the next visit is instant too.
func _preload_door_levels() -> void:
	for door: Node in get_tree().get_nodes_in_group("doors"):
		var path: String = str(door.get("destination_scene"))
		if path.is_empty() or _scenes.has(path) or _requested.has(path):
			continue
		if ResourceLoader.load_threaded_request(path) == OK:
			_requested[path] = true
