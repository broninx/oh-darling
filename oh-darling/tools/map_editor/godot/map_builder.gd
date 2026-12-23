@tool
extends RefCounted
## Makes the Godot scenes of the town and of all interiors from the files of the map editor.
##
## Input:  data/maps/town_map.json, data/maps/town_terrain.json, data/maps/interiors/*.json,
##         art/models/map_assets/**/*.glb (the file name is the asset id)
## Output: scenes/world/town_map/town_map.tscn   (made again on each build: do not edit it)
##         scenes/world/town_map/terrain.scn     (ground mesh and collision)
##         scenes/world/town_map/town_play.tscn  (made only once: map + player + light, for a test)
##
##         scenes/world/interiors/ID.tscn        (one for each interior, made again on each build)
##         scenes/world/interiors/ID_play.tscn   (made only once: interior + player + light, for a test)
##
## The map uses Blender axes (Z up). Godot (x, y, z) = map (x, z, -y).

const CHUNK: int = 32
const MARKER_GROUPS: Dictionary = {"spot": "spots", "door": "doors", "location": "locations", "player_start": "player_start"}

var messages: PackedStringArray = []
var _config: Dictionary = {}
var _names: Dictionary = {}
var _models: Dictionary = {}
var _files: Dictionary = {}
var _interactables: Dictionary = {}


func build(tool_folder: String) -> bool:
	_config = {"map": "data/maps/town", "assets": "art/models/map_assets", "godot_output": "scenes/world/town_map", "interiors": "data/maps/interiors", "godot_interiors": "scenes/world/interiors", "interaction_component": "res://scenes/components/interactables/interaction_component.tscn"}
	_config.merge(_read_json(tool_folder.path_join("config.json")), true)
	_find_models("res://" + str(_config["assets"]), false)
	var base: String = "res://" + str(_config["map"])
	_interactables = _read_json(base.get_base_dir().path_join("interactables.json")).get("assets", {})
	var map: Dictionary = _read_json(base + "_map.json")
	var ground: Dictionary = _read_json(base + "_terrain.json")
	if map.is_empty() or ground.is_empty():
		_say("The map files are missing: %s_map.json, %s_terrain.json" % [base, base])
		return false
	var out: String = "res://" + str(_config["godot_output"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if not _save_scene(_make_terrain(ground), out.path_join("terrain.scn")):
		return false
	if not _save_scene(_make_map(map, ground, out), out.path_join("town_map.tscn")):
		return false
	_make_play_scene(map, out.path_join("town_map.tscn"), out.path_join("town_play.tscn"), false)
	_say("The map is ready: %s/town_map.tscn (%d objects)." % [out, (map["objects"] as Array).size()])
	return _build_interiors()


## One scene for each file in data/maps/interiors/.
func _build_interiors() -> bool:
	var folder: String = "res://" + str(_config["interiors"])
	var out: String = "res://" + str(_config["godot_interiors"])
	if not DirAccess.dir_exists_absolute(folder):
		return true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var good: bool = true
	var count: int = 0
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() != "json":
			continue
		var id: String = file.get_basename()
		var map: Dictionary = _read_json(folder.path_join(file))
		if not map.has("objects"):
			_say("The interior file is damaged: %s" % file)
			good = false
			continue
		var path: String = out.path_join(id + ".tscn")
		if not _save_scene(_make_interior(id, map), path):
			good = false
			continue
		count += 1
		if not (map["objects"] as Array).is_empty():
			_make_play_scene(map, path, out.path_join(id + "_play.tscn"), true)
	_say("%d interiors are ready in %s." % [count, out])
	return good


func _make_interior(id: String, map: Dictionary) -> Node3D:
	_names.clear()
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	root.set_meta("made_by", "tools/map_editor. Do not edit this scene: the next build replaces it.")
	root.set_meta("place_id", id)
	root.set_meta("label", str(map.get("label", id)))
	root.add_to_group("interiors", true)
	var size: Dictionary = map.get("floor", {})
	var body := StaticBody3D.new()  # Invisible. The player cannot fall if a room has no floor collision.
	body.name = "SafeFloor"
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = Vector3(float(size.get("width", 14)), 0.5, float(size.get("depth", 14)))
	shape.shape = box
	shape.position.y = -0.25
	_attach(body, root, root)
	_attach(shape, body, root)
	_add_objects(map, root)
	for mesh: Node in root.find_children("*_exterior", "", true, false):  # Outer walls and roof: hidden inside.
		if mesh is Node3D:
			var top: Node = mesh
			while top.owner != root:
				top = top.owner
			root.set_editable_instance(top, true)
			(mesh as Node3D).visible = false
			mesh.add_to_group("interior_exterior", true)
	return root


## The first subfolder is the category. A file in a subfolder wins over a file with the same name in the main folder.
func _find_models(folder: String, inner: bool) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with("."):
			_find_models(folder.path_join(sub), true)
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() == "glb":
			var id: String = _to_id(file.get_basename())
			if not _files.has(id):
				_files[id] = folder.path_join(file)


func _to_id(text: String) -> String:
	var id: String = ""
	for c: String in text.to_lower():
		id += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "_"
	while id.contains("__"):
		id = id.replace("__", "_")
	return id.trim_prefix("_").trim_suffix("_")


func _make_map(map: Dictionary, ground: Dictionary, out: String) -> Node3D:
	var root := Node3D.new()
	root.name = "TownMap"
	root.set_meta("made_by", "tools/map_editor. Do not edit this scene: the next build replaces it.")
	var terrain: Node = (ResourceLoader.load(out.path_join("terrain.scn"), "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_attach(terrain, root, root)
	if map.get("water", {}).get("enabled", false):
		_attach(_make_water(map["water"], ground), root, root)
	var streets: String = "res://" + str(_config["assets"]).get_base_dir().path_join("map_generated/town_streets.glb")
	if ResourceLoader.exists(streets):
		var model: Node = (load(streets) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		model.name = "Streets"
		_attach(model, root, root)
		root.set_editable_instance(model, true)
		var paint := StandardMaterial3D.new()  # The import does not use the colours of the points.
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 1.0
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.material_override = paint
	_add_objects(map, root)
	return root


func _add_objects(map: Dictionary, root: Node3D) -> void:
	var folders: Dictionary = {}
	for key: String in ["Assets", "Blocks", "Markers"]:
		var folder := Node3D.new()
		folder.name = key
		_attach(folder, root, root)
		folders[key] = folder
	for entry: Dictionary in map["objects"]:
		var node: Node3D = null
		var parent: String = "Assets"
		match str(entry.get("kind", "")):
			"asset":
				node = _make_asset(entry, root)
			"block":
				node = _make_block(entry)
				parent = "Blocks"
			"marker":
				if str(entry.get("marker", "")) == "street":  # A point of a street. The model has the streets.
					continue
				node = _make_marker(entry)
				parent = "Markers"
		if node == null:
			continue
		node.name = _unique_name(str(entry.get("name", "object")))
		node.transform = _to_godot(entry)
		node.visible = not entry.get("hidden", false)
		node.set_meta("map_id", str(entry["id"]))
		(folders[parent] as Node3D).add_child(node)
		node.owner = root
		_own_new_children(node, root)
		if str(entry.get("kind", "")) == "asset":
			_play_loops(node, root)
			if _interactables.has(str(entry.get("asset", ""))):
				_make_interactable(node, root, _interactables[str(entry["asset"])])


## An animation that the import set to loop (its name ends with "-loop") starts with the scene.
func _play_loops(node: Node3D, root: Node) -> void:
	for player: AnimationPlayer in node.find_children("*", "AnimationPlayer", true, false):
		for anim: StringName in player.get_animation_list():
			if player.get_animation(anim).loop_mode != Animation.LOOP_NONE:
				root.set_editable_instance(node, true)
				player.autoplay = anim
				break


## Adds the InteractionComponent of the game: outline, click walk, signal "interacted".
## To give an object a dialogue, set "Dialogue Resource" on its component in a scene that contains the map.
func _make_interactable(node: Node3D, root: Node, rule: Dictionary) -> void:
	var path: String = str(_config["interaction_component"])
	if not ResourceLoader.exists(path):
		_say("Interactable objects need %s. It is not in this project." % path)
		_interactables = {}
		return
	var target: MeshInstance3D = null
	var others: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or not mesh.visible:
			continue
		if target == null or mesh.get_aabb().get_volume() > target.get_aabb().get_volume():
			if target != null:
				others.append(target)
			target = mesh
		else:
			others.append(mesh)
	if target == null:
		return
	var component: Node = (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	component.name = "InteractionComponent"
	node.add_child(component)
	component.owner = root
	component.set("target_mesh", target)
	component.set("extra_meshes", others)
	component.set("interaction_range", float(rule.get("range", 6.0)))
	component.set_meta("does", str(rule.get("does", "")))
	component.add_to_group("map_interactables", true)


func _make_asset(entry: Dictionary, _root: Node3D) -> Node3D:
	var id: String = str(entry.get("asset", ""))
	var path: String = str(_files.get(id, ""))
	if not _models.has(id):
		_models[id] = load(path) if path != "" and ResourceLoader.exists(path) else null
		if _models[id] == null:
			_say("The asset \"%s\" is missing. A pink box shows its place." % id)
	var scene: PackedScene = _models[id]
	if scene == null:
		return _make_block({"size": [1, 1, 1], "color": "#ff00aa"})
	var node := scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	if node.find_children("*", "CollisionObject3D", true, false).is_empty():
		_add_box_collision(node)
	return node


func _make_block(entry: Dictionary) -> Node3D:
	var size_in: Array = entry.get("size", [1, 1, 1])
	var size := Vector3(float(size_in[0]), float(size_in[2]), float(size_in[1]))
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	match str(entry.get("shape", "box")):
		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			mesh.mesh = cylinder
			mesh.scale = size
			shape.shape = _hull(cylinder, size)
		"roof":
			var prism := PrismMesh.new()
			prism.size = Vector3(size.z, size.y, size.x)
			mesh.mesh = prism
			mesh.rotation.y = PI / 2.0
			shape.shape = prism.create_convex_shape()
			shape.rotation.y = PI / 2.0
		_:
			var box := BoxMesh.new()
			box.size = size
			mesh.mesh = box
			var box_shape := BoxShape3D.new()
			box_shape.size = size
			shape.shape = box_shape
	mesh.position.y = size.y / 2.0
	shape.position.y = size.y / 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(str(entry.get("color", "#9aa7b0")))
	material.roughness = 1.0
	mesh.material_override = material
	body.add_child(mesh)
	body.add_child(shape)
	return body


func _hull(mesh: Mesh, size: Vector3) -> ConvexPolygonShape3D:
	var points := PackedVector3Array()
	for p: Vector3 in mesh.create_convex_shape().points:
		points.append(p * size)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	return shape


func _make_marker(entry: Dictionary) -> Node3D:
	var marker := Marker3D.new()
	var kind: String = str(entry.get("marker", "spot"))
	marker.add_to_group(str(MARKER_GROUPS.get(kind, "spots")), true)
	marker.set_meta("spot_id", str(entry.get("name", "")))
	var to: String = str(entry.get("to", ""))
	if to != "":  # A door to a different place.
		marker.set_meta("target_place", to)
		if entry.has("at"):  # The name of the door where the player arrives.
			marker.set_meta("target_door", str(entry["at"]))
		marker.set_meta("target_scene", "res://%s/town_map.tscn" % _config["godot_output"] if to == "town" else "res://%s/%s.tscn" % [_config["godot_interiors"], to])
	return marker


func _add_box_collision(node: Node3D) -> void:
	var box := AABB()
	var first: bool = true
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mesh
		while n != node and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var part: AABB = t * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	if first:
		return
	var body := StaticBody3D.new()
	body.name = "BoxCollision"
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var b := BoxShape3D.new()
	b.size = box.size.max(Vector3.ONE * 0.02)
	shape.shape = b
	shape.position = box.get_center()
	body.add_child(shape)
	node.add_child(body)
	body.set_meta("map_editor_new", true)


func _make_water(water: Dictionary, ground: Dictionary) -> Node3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(ground["points"][0]) - 1.0, float(ground["points"][1]) - 1.0) * float(ground["cell"])
	mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#5d8796b8")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.25
	mesh.material_override = material
	mesh.position.y = float(water.get("level", 0.0))
	return mesh


# --------------------------------------------------------------- ground

func _make_terrain(data: Dictionary) -> StaticBody3D:
	var nx: int = int(data["points"][0])
	var ny: int = int(data["points"][1])
	var cell: float = float(data["cell"])
	var heights: PackedFloat32Array = Marshalls.base64_to_raw(str(data["heights_f32_base64"])).to_float32_array()
	var kinds: PackedByteArray = Marshalls.base64_to_raw(str(data["ground_u8_base64"]))
	var colors: Array[Color] = []
	for g: Dictionary in data["ground_types"]:
		colors.append(Color(str(g["color"])))
	var root := StaticBody3D.new()
	root.name = "Terrain"
	root.add_to_group("terrain", true)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	var surface: Material = material
	if data.has("base"):
		surface = _make_original_ground(data["base"])
	var faces := PackedVector3Array()
	for cy: int in range(0, ny - 1, CHUNK):
		for cx: int in range(0, nx - 1, CHUNK):
			var mesh: ArrayMesh = _make_chunk(cx, cy, nx, ny, cell, heights, kinds, colors)
			mesh.surface_set_material(0, surface)
			var part := MeshInstance3D.new()
			part.name = "Ground_%d_%d" % [int(cx / float(CHUNK)), int(cy / float(CHUNK))]
			part.mesh = mesh
			root.add_child(part)
			part.owner = root
			faces.append_array(mesh.get_faces())
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = shape
	root.add_child(collision)
	collision.owner = root
	return root


## The picture of the original ground. The vertex alpha is 0 where it shows, and 1 where the user painted.
func _make_original_ground(base: Dictionary) -> ShaderMaterial:
	var bytes: PackedByteArray = Marshalls.base64_to_raw(str(base["image_base64"]))
	var image := Image.new()
	if str(base["image_base64"]).begins_with("UklG"):
		image.load_webp_from_buffer(bytes)
	else:
		image.load_png_from_buffer(bytes)
	image.generate_mipmaps()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
uniform sampler2D original : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 size;
varying vec2 place;
void vertex() { place = VERTEX.xz / size + 0.5; }
void fragment() {
	vec3 painted = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { painted = mix(pow((painted + 0.055) / 1.055, vec3(2.4)), painted / 12.92, lessThan(painted, vec3(0.04045))); }
	ALBEDO = mix(texture(original, place).rgb, painted, COLOR.a);
	ROUGHNESS = 1.0;
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("original", ImageTexture.create_from_image(image))
	material.set_shader_parameter("size", Vector2(float(base["width"]), float(base["depth"])))
	return material


func _make_chunk(cx: int, cy: int, nx: int, ny: int, cell: float, h: PackedFloat32Array, kinds: PackedByteArray, colors: Array[Color]) -> ArrayMesh:
	var w: int = mini(CHUNK, nx - 1 - cx) + 1
	var d: int = mini(CHUNK, ny - 1 - cy) + 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tints := PackedColorArray()
	var index := PackedInt32Array()
	for j: int in range(cy, cy + d):
		for i: int in range(cx, cx + w):
			var k: int = j * nx + i
			points.append(Vector3(i * cell - (nx - 1) * cell / 2.0, h[k], (ny - 1) * cell / 2.0 - j * cell))
			var dx: float = h[k - 1 if i > 0 else k] - h[k + 1 if i < nx - 1 else k]
			var dy: float = h[k - nx if j > 0 else k] - h[k + nx if j < ny - 1 else k]
			normals.append(Vector3(dx, 2.0 * cell, -dy).normalized())
			if kinds[k] == 255:  # The original ground picture shows here.
				tints.append(Color(1, 1, 1, 0))
			else:
				tints.append(colors[mini(kinds[k], colors.size() - 1)])
	for j: int in d - 1:
		for i: int in w - 1:
			var a: int = j * w + i
			index.append_array([a, a + w + 1, a + 1, a, a + w, a + w + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --------------------------------------------------------------- test scene

func _make_play_scene(map: Dictionary, scene_path: String, path: String, room: bool) -> void:
	var player_path: String = "res://scenes/characters/player/player.tscn"
	if ResourceLoader.exists(path) or not ResourceLoader.exists(player_path):
		return
	var root := Node3D.new()
	root.name = path.get_file().get_basename().to_pascal_case()
	_attach((ResourceLoader.load(scene_path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE), root, root)
	var player := (load(player_path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	player.position = Vector3(0, 0.5 if room else 30.0, 0)
	for entry: Dictionary in map["objects"]:
		var start: bool = entry.get("marker", "") == "player_start"
		if start or (room and entry.get("marker", "") == "door"):
			player.position = _to_godot(entry).origin + Vector3.UP * 0.2
			if start:
				break
	_attach(player, root, root)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -39, 0)
	sun.light_color = Color("#fff1d8")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	_attach(sun, root, root)
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#7c8d98")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#c9d3da")
	environment.ambient_light_energy = 0.6 if room else 0.35
	world.environment = environment
	_attach(world, root, root)
	if _save_scene(root, path):
		_say("A test scene is ready: %s. Open it and press F6 to walk there." % path)


# --------------------------------------------------------------- helpers

func _to_godot(entry: Dictionary) -> Transform3D:
	var p: Array = entry.get("position", [0, 0, 0])
	var r: Array = entry.get("rotation", [0, 0, 0])
	var s: Array = entry.get("scale", [1, 1, 1])
	var turn := Basis(Vector3.BACK, deg_to_rad(float(r[2]))) * Basis(Vector3.UP, deg_to_rad(float(r[1]))) * Basis(Vector3.RIGHT, deg_to_rad(float(r[0])))
	var size := Basis.from_scale(Vector3(float(s[0]), float(s[1]), float(s[2])))
	var axes := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	return Transform3D(axes * turn * size * axes.inverse(), Vector3(float(p[0]), float(p[2]), -float(p[1])))


func _attach(node: Node, parent: Node, owner: Node) -> void:
	parent.add_child(node)
	node.owner = owner


## Only new nodes get an owner. The nodes inside a .glb stay in the .glb.
func _own_new_children(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		if node.scene_file_path.is_empty() or child.has_meta("map_editor_new"):
			child.remove_meta("map_editor_new")
			child.owner = root
			for grandchild: Node in child.get_children():
				grandchild.owner = root


func _unique_name(text: String) -> String:
	var base: String = text.validate_node_name().replace(" ", "_")
	if base.is_empty():
		base = "object"
	var name: String = base
	var i: int = 2
	while _names.has(name):
		name = "%s_%d" % [base, i]
		i += 1
	_names[name] = true
	return name


func _save_scene(root: Node, path: String) -> bool:
	var id: int = ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else ResourceUID.INVALID_ID
	var scene := PackedScene.new()
	var error: Error = scene.pack(root)
	if error == OK:
		error = ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
	if error == OK:  # The same UID on each build: other scenes keep their link to the map.
		ResourceSaver.set_uid(path, id if id != ResourceUID.INVALID_ID else ResourceUID.create_id())
	root.free()
	if error != OK:
		_say("Godot could not save %s: %s" % [path, error_string(error)])
	return error == OK


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}


func _say(text: String) -> void:
	messages.append(text)
	print("MAP: ", text)
