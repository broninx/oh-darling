# ==============================================================================
#  LEVEL NAVIGATION  (component)
# ==============================================================================
#  TASK
#    Make the navigation mesh of the level that is loaded now, so the player
#    can find a path around walls and furniture (the click walk, player.gd).
#    The mesh is made at runtime from the static collision of the level. No
#    level scene has a NavigationRegion3D, and no level scene must change.
#    The mesh is always up to date with the models.
#
#  HOW IT WORKS
#    1. The LevelLoader sends "level_changed". This node reads the collision
#       shapes of the level (static bodies only).
#    2. Godot bakes the mesh on a thread (the town takes about 4 seconds).
#       The game does not stop. Until the mesh is ready, is_ready() is false
#       and the player walks in a straight line.
#    3. The mesh of each level is kept, so the second visit is instant.
#    It uses the NavigationServer3D directly (one region), so it is a plain
#    Node with no position. Put it anywhere in the scene.
#
#  HOW TO USE
#    One node in the scene (now a child of player.tscn). It finds the
#    LevelLoader in the group "level_loader". Others find it in the group
#    "level_navigation".
#    A scene without a LevelLoader (a test scene) calls bake(root) itself.
#
#  PUBLIC API
#    - bake(root, key)             : make the mesh from the static bodies under root
#    - is_ready() -> bool          : the mesh is in the navigation map
#    - find_path(from, to)         : the points of the path (empty if not ready)
#    - can_reach(from, to, margin) : the path ends at "to" (within margin)
#    - signal baked                : a bake ended (is_ready() says if it gave a mesh)
#
#  LIMITS
#    - Only static bodies are in the mesh. An NPC with no collision is not an
#      obstacle (the player stops before it, see approach_distance in player.gd).
#    - A thing that appears later (a ConditionGate shows a body) is not in the
#      mesh until the level loads again.
#
#  MUST NOT
#    - Move the player. It only gives paths.
#    - Use get_parent().
# ==============================================================================
class_name LevelNavigation
extends Node
## Makes the navigation mesh of the loaded level at runtime and gives paths.

## A bake ended. Ask is_ready() if the level has a mesh.
signal baked

@export_group("Mesh")
## The size of one cell of the mesh. Smaller: more exact, slower bake.
## With 0.1 m the player passes all the doors of the day-1 levels.
@export_range(0.05, 0.5, 0.05, "suffix:m") var cell_size: float = 0.1
## The path stays this far from walls. The player capsule has radius 0.35 m.
@export_range(0.1, 1.0, 0.05, "suffix:m") var agent_radius: float = 0.3
## Places lower than this are not walkable.
@export_range(0.5, 3.0, 0.05, "suffix:m") var agent_height: float = 1.7
## The highest step that is still a path.
@export_range(0.0, 1.0, 0.05, "suffix:m") var agent_max_climb: float = 0.3

var _map: RID
var _region: RID
var _meshes: Dictionary[String, NavigationMesh] = {}
var _ready_for_paths: bool = false
var _bake_id: int = 0
# A point of the new mesh. The map has the mesh when this point is on the map.
var _probe: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"level_navigation")
	set_physics_process(false)  # On only while we wait for the map.
	_map = get_viewport().find_world_3d().navigation_map
	# The map must use the cell size of the mesh.
	NavigationServer3D.map_set_cell_size(_map, cell_size)
	NavigationServer3D.map_set_cell_height(_map, cell_size)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_enabled(_region, false)
	# Deferred: the LevelLoader may get ready after this node.
	_connect_to_loader.call_deferred()


func _exit_tree() -> void:
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
		_region = RID()


# --- Public API ---------------------------------------------------------------

## True when the mesh of the loaded level is in the navigation map.
func is_ready() -> bool:
	return _ready_for_paths


## Makes the mesh from the static bodies under [param root]. [param key] names
## the level (its scene path): a mesh with the same key is used again.
func bake(root: Node, key: String = "") -> void:
	_bake_id += 1
	_ready_for_paths = false
	set_physics_process(false)
	NavigationServer3D.region_set_enabled(_region, false)
	if root == null or not root.is_inside_tree():
		baked.emit()
		return
	if not key.is_empty() and _meshes.has(key):
		_use_mesh(_meshes[key])
		return
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.cell_size = cell_size
	mesh.cell_height = cell_size
	mesh.agent_radius = agent_radius
	mesh.agent_height = agent_height
	mesh.agent_max_climb = agent_max_climb
	# Reading the scene must be on the main thread. The bake goes on a thread.
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, root)
	NavigationServer3D.bake_from_source_geometry_data_async(
			mesh, source, _on_bake_done.bind(_bake_id, key, mesh))


## The points of the path from [param from] to [param to]. If "to" cannot be
## reached, the path ends at the nearest point that can. Empty if not ready.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if not _ready_for_paths:
		return PackedVector3Array()
	return NavigationServer3D.map_get_path(_map, from, to, true)


## True if a path from [param from] ends within [param margin] of [param to].
func can_reach(from: Vector3, to: Vector3, margin: float) -> bool:
	var path: PackedVector3Array = find_path(from, to)
	return not path.is_empty() and path[path.size() - 1].distance_to(to) <= margin


# --- Internal -----------------------------------------------------------------

func _connect_to_loader() -> void:
	var loader: Node = get_tree().get_first_node_in_group(&"level_loader")
	if loader == null or not loader.has_signal(&"level_changed"):
		return
	loader.connect(&"level_changed", _on_level_changed.bind(loader))
	# The first level may be loaded already.
	_bake_level_of(loader)


func _on_level_changed(_scene_path: String, loader: Node) -> void:
	_bake_level_of(loader)


func _bake_level_of(loader: Node) -> void:
	var level: Node = loader.call(&"get_current_level") as Node
	if level != null:
		bake(level, str(loader.call(&"get_current_path")))


# The bake thread calls this. We go back to the main thread first.
func _on_bake_done(id: int, key: String, mesh: NavigationMesh) -> void:
	_apply_bake.call_deferred(id, key, mesh)


func _apply_bake(id: int, key: String, mesh: NavigationMesh) -> void:
	if not key.is_empty():
		_meshes[key] = mesh
	if id != _bake_id:
		return  # The level changed again during the bake.
	_use_mesh(mesh)


func _use_mesh(mesh: NavigationMesh) -> void:
	var vertices: PackedVector3Array = mesh.get_vertices()
	if vertices.is_empty():
		baked.emit()  # No walkable place. is_ready() stays false.
		return
	_probe = vertices[0]
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	NavigationServer3D.region_set_enabled(_region, true)
	# The map takes the mesh a few frames later. We wait in _physics_process.
	set_physics_process(true)


# Runs only after a bake, until the map has the new mesh.
func _physics_process(_delta: float) -> void:
	# A query before the first map update is an error in Godot.
	if NavigationServer3D.map_get_iteration_id(_map) == 0:
		return
	var on_map: Vector3 = NavigationServer3D.map_get_closest_point(_map, _probe)
	if on_map.distance_to(_probe) > cell_size * 2.0:
		return
	set_physics_process(false)
	_ready_for_paths = true
	baked.emit()
