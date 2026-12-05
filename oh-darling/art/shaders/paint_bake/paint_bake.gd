# ==============================================================================
#  PAINT BAKE  (task T05, test)  -  see D51 in documents/decisions.md
# ==============================================================================
#  TASK
#    Make the painterly filter cheaper. The camera is orthographic and never
#    turns, and the strokes live on the view plane (D34). So the painted
#    image of the static world is always the same picture, only moved and
#    scaled. This node paints that picture once, in square tiles, and the
#    painterly shader shows the tiles in place of the live strokes.
#
#  HOW IT WORKS
#    - The view plane is a grid of square tiles (tile_pixels at the default
#      zoom, about 11 m).
#    - Every few frames it bakes ONE tile near the camera: a hidden
#      SubViewport renders the world there with the game camera angle, and
#      the painterly material of the mood paints it. The result goes into
#      one layer of a texture array (the cache).
#    - The shader gets a window of 8 x 6 tiles around the camera (which cache
#      layer has which tile). A pixel with a tile shows it. A pixel without
#      a tile is painted live, as before.
#    - Things that move or change are painted live: this node sends a screen
#      rectangle for each player, NPC and usable object, and for the shadow
#      of the player.
#    - The void (no geometry). Two cases:
#        The painted backdrop draws its canvas there (PaintedBackdrop, mode
#        BACKDROP): the canvas is a flat picture on the view plane, so
#        the void is baked like all other pixels. This is the cheap case.
#        The canvas shader gets the same window and rectangles as the
#        painterly shader, so it does no stroke maths under a baked tile.
#        No canvas (only sky): the sky moves with the screen, so the void is
#        not baked. A small second SubViewport finds the void.
#
#  WHEN THE CACHE IS EMPTIED
#    - The mood changes (after settle_time, so the weather fade is over).
#    - A dialogue ends (the clock and the ConditionGates change the world
#      only then, D13 and D18).
#    - The game window changes its height.
#    - The LevelLoader changes the level (D42).
#    - The mode of the painted backdrop changes.
#    - An InteriorZone shows or hides the roof and the upper walls of a
#      building (the player goes in or out).
#
#  DOORS
#    After a door, the LevelLoader calls bake_screen() while the paint of the
#    LevelTransition covers the screen. Then the tiles of the new place are
#    ready when the paint goes away, and the long bake frames are not seen.
#    Without that call, a camera cut makes the bake wait a moment (see
#    _watch_cut).
#
#  WHICH MOODS ARE BAKED
#    Only moods whose strokes do not move (boil_fps = 0 and swirl_speed = 0
#    in <mood>_painterly.tres). Today: clear, overcast and fog. The other
#    moods use the live filter.
#
#  HOW TO USE
#    It is the node "PaintBake" in mood_filter.tscn. "Materials" and
#    "Mood Names" have the painterly material and the name of each mood, in
#    the same order.
#    Test keys (debug build only): F9 = bake on / off, F10 = show the baked
#    pixels in green.
#
#  DATA IT SENDS (shader uniforms, group "bake")
#    To the painterly material of the mood: bake_on, bake_tiles,
#    bake_tile_size, bake_window_origin, bake_layers, bake_rect_count,
#    bake_rects, bake_debug.
#    To the canvas material of the painted backdrop: the same, without
#    bake_debug.
#
#  RULES
#    - It only reads the world. It changes nothing in it.
#    - It does not use get_parent(). It finds the camera in the viewport, the
#      characters in the groups "player" and "npcs", and the painted backdrop
#      in the group "painted_backdrop".
#    - It sends the data in RenderingServer.frame_pre_draw, like
#      painterly_camera.gd.
# ==============================================================================
extends Node
## Bakes the painted image of the static world in tiles, and gives them to the painterly shader.

# The window of tiles that the shader knows (see painterly.gdshader).
const WINDOW: Vector2i = Vector2i(8, 6)
const MAX_RECTS: int = 24
# The screen height of the default look. A tile has the pixels per metre of
# a 1080p screen at the default zoom.
const DESIGN_HEIGHT: float = 1080.0
# The void mask is this many times smaller than a tile.
const MASK_DIV: int = 8
# The height of a character, for its live rectangle and its shadow.
const CHARACTER_HEIGHT: float = 1.9
const CHARACTER_RADIUS: float = 0.5
const SHADOW_MAX_LENGTH: float = 8.0
const SHADOW_PARTS: int = 3
# The cameras of the bake have this bit in their cull mask. No object is on
# this layer (the editor has layers 1 to 20, this is bit 21). The canvas
# shader of the backdrop reads it (CAMERA_VISIBLE_LAYERS), so it knows that
# the bake wants the full canvas.
const BAKE_CAMERA_BIT: int = 1 << 20
# The camera moved more than this on the view plane in one frame: a cut (a
# door), not a pan. The bake then waits CUT_WAIT seconds.
const CUT_DISTANCE: float = 4.0
const CUT_WAIT: float = 0.15
# The wait after bake_screen(), before the tiles around the screen.
const AFTER_SCREEN_WAIT: float = 0.6
# The most that one frame takes from a wait.
const MAX_COOLDOWN_STEP: float = 0.05

## Bake on. Off = the live filter everywhere.
@export var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled and is_node_ready():
			_deactivate()
## The ShaderMaterials that use painterly.gdshader, one for each mood.
@export var materials: Array[ShaderMaterial] = []
## The mood name of each material, in the same order.
@export var mood_names: PackedStringArray = PackedStringArray()

@export_group("Tiles")
## The number of tiles in the cache. One tile is about 3 MB of video memory.
@export_range(8, 64) var cache_tiles: int = 24
## The side of a tile (pixels at the default zoom). A multiple of 8.
@export_range(256, 2048, 8, "suffix:px") var tile_pixels: int = 888
## Extra pixels around a tile during the bake, so strokes that cross the
## tile border are complete. A multiple of 8.
@export_range(32, 256, 8, "suffix:px") var margin_pixels: int = 96
## Frames between two bakes. Higher = smaller frame time peaks, slower fill.
@export_range(0, 30) var frames_between_bakes: int = 4
## Bake tiles this far outside the screen (a part of a tile), before the
## camera gets there.
@export_range(0.0, 1.5, 0.05) var ahead: float = 0.5

@export_group("Changes")
## The wait after a mood change before the bake starts again.
@export_range(0.0, 10.0, 0.1, "suffix:s") var settle_time: float = 2.0
## The live rectangle is this much larger than the object. A part of it is
## the soft border (bake_blend in the shader, about 0.4 m at the default zoom).
@export_range(0.0, 2.0, 0.05, "suffix:m") var live_margin: float = 0.75
## Show the baked pixels in green.
@export var debug_colour: bool = false:
	set(value):
		debug_colour = value
		if _active != null:
			_active.set_shader_parameter("bake_debug", 1.0 if debug_colour else 0.0)

var _active: ShaderMaterial  # The material of the current mood, if it is baked.
var _bake_material: ShaderMaterial  # A copy of _active for the bake viewport.
var _viewport: SubViewport
var _camera: Camera3D
var _mask_viewport: SubViewport
var _mask_camera: Camera3D
var _rect: ColorRect
var _tiles: Texture2DArray

var _layer_of: Dictionary[Vector2i, int] = { }  # tile -> cache layer
var _tile_of_layer: Array[Vector2i] = []
var _layer_used: Array[bool] = []
var _last_seen: Array[int] = []  # The frame when the tile of a layer was near the screen.
var _empty: Dictionary[Vector2i, bool] = { }  # Tiles with only void.
var _dirty: Dictionary[Vector2i, bool] = { }  # Tiles with a hole where the player was.
var _pending: Dictionary = { }  # The tile that the viewports render in this frame.

var _frame: int = 0
var _wait: int = 0
var _cooldown: float = 0.0
var _tile_size: float = 0.0  # metres
var _ref_view_height: float = 0.0
var _grid_res_y: int = 0
var _usable: Array[InteractionComponent] = []
var _usable_age: float = 0.0
var _sun: DirectionalLight3D
var _baked_count: int = 0
var _backdrop_mode: int = -1  # The mode of the painted backdrop. -1 = there is none.
var _void_painted: bool = false  # The backdrop draws its canvas in the void.
var _canvas: ShaderMaterial  # The canvas material of the backdrop, if it draws the void.
var _warned_rects: bool = false
var _fast: bool = false  # bake_screen() runs: one tile in each frame.
var _screen_done: bool = false  # The last search found no tile to bake.
var _last_centre: Vector2 = Vector2.ZERO  # The camera on the view plane, last frame.
var _has_centre: bool = false


func _ready() -> void:
	if materials.size() != mood_names.size():
		push_warning("PaintBake: 'materials' and 'mood_names' must have the same size.")
	add_to_group(&"paint_bake")
	# The world does not move in a pause, so the bake can go on. Then the
	# graphics menu shows the result of the bake switch at once.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_viewports()
	EmotionManager.mood_changed.connect(_on_mood_changed)
	GameManager.state_changed.connect(_on_state_changed)
	RenderingServer.frame_pre_draw.connect(_send)
	_connect_level_loader.call_deferred()
	_cooldown = 0.5  # The first frames set up the camera and the weather.


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_send):
		RenderingServer.frame_pre_draw.disconnect(_send)
	_deactivate()


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_F9:
		enabled = not enabled
		print("PaintBake: %s." % ("on" if enabled else "off"))
	elif key.keycode == KEY_F10:
		debug_colour = not debug_colour


## The number of tiles in the cache now, and the number of bakes since the start.
func get_stats() -> Dictionary:
	return { "tiles": _layer_of.size(), "bakes": _baked_count, "active": _active != null }


# --- Main loop -----------------------------------------------------------------

func _process(delta: float) -> void:
	_frame += 1
	if not _pending.is_empty():
		_finish_bake()
	if not enabled:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var usable_camera: bool = camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL
	_watch_cut(camera if usable_camera else null)
	if _cooldown > 0.0:
		# A long frame (a level that loads) does not end the wait at once.
		_cooldown -= minf(delta, MAX_COOLDOWN_STEP)
		return
	if not usable_camera:
		_deactivate()
		return
	if _backdrop_changed():
		# The picture of the void is different now.
		_deactivate()
		_cooldown = 0.2
		return
	if _active == null:
		_activate()
		if _active == null:
			return
	# The stroke grid depends on the screen height (grid_res_y in the shader).
	# The real pixel height of the image. Stretch mode viewport (the render
	# resolution of the graphics menu): the visible rectangle. Other modes: the
	# window height.
	var res_y: int = get_viewport().get_visible_rect().size.y as int
	var window := get_viewport() as Window
	if window != null and window.content_scale_mode != Window.CONTENT_SCALE_MODE_VIEWPORT:
		res_y = window.size.y
	if res_y != _grid_res_y:
		_grid_res_y = res_y
		_bake_material.set_shader_parameter("grid_res_y", float(res_y))
		_clear_cache()
	_usable_age += delta
	if _usable_age > 5.0:
		_find_usable()
	_wait -= 1
	if _fast:
		_wait = 0
	if _wait <= 0:
		_start_bake(camera)


## Bakes the tiles of the screen quickly: one tile in each frame, for
## max_time seconds at most. Use it with await, while something covers the
## screen (the LevelTransition after a door). It ends when the screen is
## baked, or when the mood is not baked.
func bake_screen(max_time: float = 0.6) -> void:
	if not enabled:
		return
	# Some physics frames: the InteriorZone of the new place hides its roof
	# and upper walls first. If it does it later, _on_interior_changed
	# empties the cache and the bake starts again.
	for i: int in 3:
		await get_tree().physics_frame
	_cooldown = 0.0
	_screen_done = false
	_fast = true
	var end: int = Time.get_ticks_msec() + int(max_time * 1000.0)
	await get_tree().process_frame
	while enabled and is_inside_tree() and Time.get_ticks_msec() < end:
		if _active == null or (_screen_done and _pending.is_empty()):
			break
		await get_tree().process_frame
	_fast = false
	# The tiles around the screen wait until the cover has gone away, so
	# their long bake frames do not show in its animation.
	_cooldown = maxf(_cooldown, AFTER_SCREEN_WAIT)


# A camera cut (a door moves the player): the world at the new place can
# change in the next physics frames (an InteriorZone hides a roof). So the
# bake waits a moment. bake_screen() does its own wait.
func _watch_cut(camera: Camera3D) -> void:
	if camera == null:
		_has_centre = false
		return
	var xform: Transform3D = camera.global_transform
	var centre: Vector2 = _anchor(xform.basis.orthonormalized(), xform.origin)
	if _has_centre and not _fast and centre.distance_to(_last_centre) > CUT_DISTANCE:
		_cooldown = maxf(_cooldown, CUT_WAIT)
	_last_centre = centre
	_has_centre = true


func _on_mood_changed(_new_mood: String, _old_mood: String) -> void:
	_deactivate()
	_cooldown = settle_time


func _on_state_changed(new_state: int, old_state: int) -> void:
	# The world changes only during dialogues (D13, D18).
	if old_state == GameManager.State.DIALOGUE and new_state == GameManager.State.EXPLORATION:
		_clear_cache()
		_find_usable()
		_cooldown = maxf(_cooldown, 0.3)


# The LevelLoader is found through its group. It can be missing (a test scene).
func _connect_level_loader() -> void:
	var loader := get_tree().get_first_node_in_group(&"level_loader")
	if loader != null and loader.has_signal(&"level_changed"):
		loader.connect(&"level_changed", _on_level_changed)


func _on_level_changed(_scene_path: String) -> void:
	# The tiles show the old level. Without this, they stay until they are old.
	_clear_cache()
	_find_usable()
	_cooldown = maxf(_cooldown, 0.3)


# An InteriorZone showed or hid the roof and the upper walls of a building.
# The tiles have the old picture (a wall in front of the room).
func _on_interior_changed(_inside: bool) -> void:
	_clear_cache()
	if not _fast:
		_cooldown = maxf(_cooldown, CUT_WAIT)


# Reads the mode of the painted backdrop. True = it is not the same as in the
# last frame.
func _backdrop_changed() -> bool:
	var backdrop := get_tree().get_first_node_in_group(&"painted_backdrop") as PaintedBackdrop
	var mode: int = -1
	_void_painted = false
	_canvas = null
	if backdrop != null:
		mode = backdrop.mode
		_void_painted = backdrop.covers_void()
		if _void_painted:
			_canvas = backdrop.get_canvas_material()
	if mode == _backdrop_mode:
		return false
	_backdrop_mode = mode
	return true


# Turns the bake on for the material of the current mood, if its strokes do
# not move.
func _activate() -> void:
	var index: int = mood_names.find(EmotionManager.get_mood())
	if index < 0 or index >= materials.size() or materials[index] == null:
		return
	var material: ShaderMaterial = materials[index]
	if _number(material, "boil_fps") > 0.0 or _number(material, "swirl_speed") > 0.0:
		return
	_ref_view_height = _number(material, "ref_view_height")
	if _ref_view_height <= 0.0:
		return
	_tile_size = tile_pixels * _ref_view_height / DESIGN_HEIGHT
	_clear_cache()
	_active = material
	_bake_material = material.duplicate() as ShaderMaterial
	_bake_material.set_shader_parameter("bake_on", false)
	_bake_material.set_shader_parameter("grid_res_y", float(_grid_res_y))
	_rect.material = _bake_material
	_find_usable()
	_active.set_shader_parameter("bake_tiles", _tiles)
	_active.set_shader_parameter("bake_tile_size", _tile_size)
	_active.set_shader_parameter("bake_debug", 1.0 if debug_colour else 0.0)
	if _canvas != null:
		_canvas.set_shader_parameter("bake_tiles", _tiles)
		_canvas.set_shader_parameter("bake_tile_size", _tile_size)
	# bake_on is set in _send(), together with the first window.


func _deactivate() -> void:
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("bake_on", false)
	if is_inside_tree():
		var backdrop := get_tree().get_first_node_in_group(&"painted_backdrop") as PaintedBackdrop
		if backdrop != null:
			backdrop.get_canvas_material().set_shader_parameter("bake_on", false)
	_active = null
	_pending = { }
	_clear_cache()


func _clear_cache() -> void:
	_layer_of.clear()
	_empty.clear()
	_dirty.clear()
	_pending = { }
	_screen_done = false
	_layer_used.fill(false)
	_last_seen.fill(0)


func _number(material: ShaderMaterial, parameter: StringName) -> float:
	var value: Variant = material.get_shader_parameter(parameter)
	if value == null:
		return 0.0
	return float(value)


# --- Viewports -----------------------------------------------------------------

func _make_viewports() -> void:
	var side: int = tile_pixels + 2 * margin_pixels
	var root: Viewport = get_viewport()
	_viewport = SubViewport.new()
	_viewport.name = "BakeViewport"
	_viewport.size = Vector2i(side, side)
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.msaa_3d = root.msaa_3d
	_viewport.screen_space_aa = root.screen_space_aa
	_viewport.use_debanding = root.use_debanding
	_viewport.positional_shadow_atlas_size = root.positional_shadow_atlas_size
	_viewport.positional_shadow_atlas_16_bits = root.positional_shadow_atlas_16_bits
	add_child(_viewport)
	_camera = Camera3D.new()
	_viewport.add_child(_camera)
	_camera.current = true
	_rect = ColorRect.new()
	_rect.size = Vector2(side, side)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.add_child(_rect)

	# The void mask: the same view, small, with a transparent background.
	_mask_viewport = SubViewport.new()
	_mask_viewport.name = "MaskViewport"
	@warning_ignore("integer_division")
	_mask_viewport.size = Vector2i(side / MASK_DIV, side / MASK_DIV)
	_mask_viewport.transparent_bg = true
	_mask_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_mask_viewport)
	_mask_camera = Camera3D.new()
	_mask_viewport.add_child(_mask_camera)
	_mask_camera.current = true

	var images: Array[Image] = []
	for i: int in cache_tiles:
		images.append(Image.create_empty(tile_pixels, tile_pixels, false, Image.FORMAT_RGBA8))
	_tiles = Texture2DArray.new()
	_tiles.create_from_images(images)
	_tile_of_layer.resize(cache_tiles)
	_layer_used.resize(cache_tiles)
	_last_seen.resize(cache_tiles)
	_layer_used.fill(false)
	_last_seen.fill(0)


# --- The view plane --------------------------------------------------------------
# "Anchor space" is the view plane of the camera, in metres: x along the camera
# right axis, y along the camera up axis (the same as in painterly.gdshader).

func _anchor(basis: Basis, point: Vector3) -> Vector2:
	return Vector2(point.dot(basis.x), point.dot(basis.y))


# The rectangle on the view plane that the camera sees.
func _view_rect(camera: Camera3D, xform: Transform3D) -> Rect2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var height: float = camera.size
	var width: float = camera.size
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		height = width * size.y / maxf(size.x, 1.0)
	else:
		width = height * size.x / maxf(size.y, 1.0)
	var centre: Vector2 = _anchor(xform.basis, xform.origin)
	return Rect2(centre - Vector2(width, height) * 0.5, Vector2(width, height))


func _tile_rect(tile: Vector2i) -> Rect2:
	return Rect2(Vector2(tile) * _tile_size, Vector2(_tile_size, _tile_size))


# The 8 corners of a box, on the view plane.
func _box_rect(basis: Basis, box: AABB) -> Rect2:
	var rect := Rect2(_anchor(basis, box.get_endpoint(0)), Vector2.ZERO)
	for i: int in range(1, 8):
		rect = rect.expand(_anchor(basis, box.get_endpoint(i)))
	return rect


# --- Things that are painted live ------------------------------------------------

func _find_usable() -> void:
	_usable_age = 0.0
	_usable.clear()
	_collect_usable(get_tree().current_scene)
	_sun = null
	_find_sun(get_tree().current_scene)


func _collect_usable(node: Node) -> void:
	if node == null:
		return
	if node is InteractionComponent:
		_usable.append(node as InteractionComponent)
	elif node is InteriorZone:
		var zone := node as InteriorZone
		if not zone.player_inside_changed.is_connected(_on_interior_changed):
			zone.player_inside_changed.connect(_on_interior_changed)
	for child: Node in node.get_children():
		_collect_usable(child)


func _find_sun(node: Node) -> void:
	if node == null or _sun != null:
		return
	var light := node as DirectionalLight3D
	if light != null and light.shadow_enabled and light.is_visible_in_tree():
		_sun = light
		return
	for child: Node in node.get_children():
		_find_sun(child)


func _character_box(character: Node3D) -> AABB:
	var feet: Vector3 = character.get_global_transform_interpolated().origin
	var r: float = CHARACTER_RADIUS + live_margin
	return AABB(feet - Vector3(r, live_margin, r), Vector3(2.0 * r, CHARACTER_HEIGHT + 2.0 * live_margin, 2.0 * r))


# Boxes along the shadow of a character on the ground (the sun shadow).
func _shadow_boxes(character: Node3D) -> Array[AABB]:
	var boxes: Array[AABB] = []
	if not is_instance_valid(_sun) or not _sun.is_visible_in_tree():
		return boxes
	var to_ground: Vector3 = -_sun.global_transform.basis.z.normalized()  # The way the light goes.
	if to_ground.y > -0.05:
		return boxes
	var flat := Vector3(to_ground.x, 0.0, to_ground.z)
	var length: float = minf(CHARACTER_HEIGHT * flat.length() / -to_ground.y, SHADOW_MAX_LENGTH)
	var step: Vector3 = flat.normalized() * (length / SHADOW_PARTS)
	var feet: Vector3 = character.get_global_transform_interpolated().origin
	var r: float = CHARACTER_RADIUS + live_margin
	for i: int in SHADOW_PARTS:
		var a: Vector3 = feet + step * i
		var box := AABB(a - Vector3(r, 0.2, r), Vector3(2.0 * r, 0.4, 2.0 * r))
		boxes.append(box.expand(a + step + Vector3(r, 0.2, r)).expand(a + step - Vector3(r, 0.2, r)))
	return boxes


# The boxes of the player (body and shadow). They are not in the bake.
func _mover_boxes() -> Array[AABB]:
	var boxes: Array[AABB] = []
	for node: Node in get_tree().get_nodes_in_group("player"):
		var character := node as Node3D
		if character != null and character.is_visible_in_tree():
			boxes.append(_character_box(character))
			boxes.append_array(_shadow_boxes(character))
	return boxes


# All the boxes that the shader paints live.
func _live_boxes() -> Array[AABB]:
	var boxes: Array[AABB] = _mover_boxes()
	for node: Node in get_tree().get_nodes_in_group("npcs"):
		var character := node as Node3D
		if character != null and character.is_visible_in_tree():
			boxes.append(_character_box(character))
	for usable: InteractionComponent in _usable:
		if not is_instance_valid(usable) or not is_instance_valid(usable.target_mesh):
			continue
		var mesh: MeshInstance3D = usable.target_mesh
		if mesh.is_visible_in_tree():
			boxes.append((mesh.global_transform * mesh.get_aabb()).grow(live_margin))
	return boxes


# --- Send the window and the live rectangles to the shader ----------------------

func _send() -> void:
	if _active == null or not is_inside_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var xform: Transform3D = camera.get_global_transform_interpolated()
	var basis: Basis = xform.basis.orthonormalized()
	var view: Rect2 = _view_rect(camera, xform)
	var centre_tile := Vector2i((view.get_center() / _tile_size).floor())
	@warning_ignore("integer_division")
	var origin: Vector2i = centre_tile - WINDOW / 2
	var layers := PackedInt32Array()
	layers.resize(WINDOW.x * WINDOW.y)
	for j: int in WINDOW.y:
		for i: int in WINDOW.x:
			layers[j * WINDOW.x + i] = _layer_of.get(origin + Vector2i(i, j), -1)
	# The live rectangles, in screen uv (y goes down).
	var rects := PackedVector4Array()
	for box: AABB in _live_boxes():
		var r: Rect2 = _box_rect(basis, box)
		if not r.intersects(view):
			continue
		if rects.size() >= MAX_RECTS:
			if not _warned_rects:
				_warned_rects = true
				push_warning("PaintBake: more than %d live rectangles on screen. The rest is not live." % MAX_RECTS)
			break
		var lo: Vector2 = (r.position - view.position) / view.size
		var hi: Vector2 = (r.end - view.position) / view.size
		rects.append(Vector4(lo.x, 1.0 - hi.y, hi.x, 1.0 - lo.y))
	var count: int = rects.size()
	rects.resize(MAX_RECTS)
	for material: ShaderMaterial in [_active, _canvas]:
		if material == null:
			continue
		material.set_shader_parameter("bake_window_origin", origin)
		material.set_shader_parameter("bake_layers", layers)
		material.set_shader_parameter("bake_rects", rects)
		material.set_shader_parameter("bake_rect_count", count)
		material.set_shader_parameter("bake_on", true)


# --- Bake one tile ----------------------------------------------------------------

func _start_bake(camera: Camera3D) -> void:
	var xform: Transform3D = camera.global_transform
	var basis: Basis = xform.basis.orthonormalized()
	# bake_screen(): only the tiles on the screen. The tiles around it come later.
	var view: Rect2 = _view_rect(camera, xform).grow(0.0 if _fast else ahead * _tile_size)
	var first := Vector2i((view.position / _tile_size).floor())
	var last := Vector2i((view.end / _tile_size).floor())
	var movers: Array[Rect2] = []
	for box: AABB in _mover_boxes():
		movers.append(_box_rect(basis, box))
	# The nearest tile that has no bake. Then the nearest tile with a hole
	# that the player has left.
	var centre: Vector2 = view.get_center()
	var best := Vector2i.ZERO
	var best_distance: float = INF
	for j: int in range(first.y, last.y + 1):
		for i: int in range(first.x, last.x + 1):
			var tile := Vector2i(i, j)
			var distance: float = _tile_rect(tile).get_center().distance_squared_to(centre)
			if _layer_of.has(tile):
				_last_seen[_layer_of[tile]] = _frame
				if not _dirty.has(tile) or _touches(_tile_rect(tile).grow(0.5), movers):
					continue
				distance += 1.0e6  # After all the tiles that have no bake.
			elif _empty.has(tile):
				continue
			if distance < best_distance:
				best_distance = distance
				best = tile
	_screen_done = true
	if best_distance == INF:
		return
	var layer: int = _layer_of.get(best, -1)
	if layer < 0:
		layer = _free_layer()
		if layer < 0:
			return  # The cache is too small for the screen. Keep what it has.
	_screen_done = false
	_layer_used[layer] = true
	_tile_of_layer[layer] = best
	_last_seen[layer] = _frame

	# The camera that looks at the centre of the tile. It is at the height of
	# the game camera, so the depth range, the shadows and the fog are the
	# same as in the game when the camera looks there.
	var tile_centre: Vector2 = _tile_rect(best).get_center()
	var depth: float = (xform.origin.y - basis.x.y * tile_centre.x - basis.y.y * tile_centre.y) / basis.z.y
	var position: Vector3 = basis.x * tile_centre.x + basis.y * tile_centre.y + basis.z * depth
	var side: int = tile_pixels + 2 * margin_pixels
	var view_height: float = side * _ref_view_height / DESIGN_HEIGHT
	for bake_camera: Camera3D in [_camera, _mask_camera]:
		bake_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		bake_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		bake_camera.size = view_height
		bake_camera.near = camera.near
		bake_camera.far = camera.far
		bake_camera.cull_mask = camera.cull_mask | BAKE_CAMERA_BIT
		bake_camera.environment = camera.environment
		bake_camera.attributes = camera.attributes
		bake_camera.global_transform = Transform3D(basis, position)
	_bake_material.set_shader_parameter("view_origin", tile_centre)
	_bake_material.set_shader_parameter("view_height", view_height)
	_bake_material.set_shader_parameter("ref_view_height", _ref_view_height)
	_bake_material.set_shader_parameter("quality", _active.get_shader_parameter("quality"))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	# With the canvas of the backdrop there is no void to find.
	if not _void_painted:
		_mask_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_pending = { "tile": best, "layer": layer, "movers": movers, "find_void": not _void_painted }


func _touches(rect: Rect2, others: Array[Rect2]) -> bool:
	for other: Rect2 in others:
		if rect.intersects(other):
			return true
	return false


# A layer that has no tile, or the layer whose tile was away from the screen
# for the longest time. -1 = all the tiles are near the screen now.
func _free_layer() -> int:
	var oldest: int = -1
	for layer: int in cache_tiles:
		if not _layer_used[layer]:
			return layer
		if _last_seen[layer] < _frame and (oldest < 0 or _last_seen[layer] < _last_seen[oldest]):
			oldest = layer
	if oldest >= 0:
		_layer_of.erase(_tile_of_layer[oldest])
		_dirty.erase(_tile_of_layer[oldest])
	return oldest


# The viewports drew the tile in the last frame. Read it and store it.
func _finish_bake() -> void:
	var tile: Vector2i = _pending["tile"]
	var layer: int = _pending["layer"]
	var movers: Array[Rect2] = _pending["movers"]
	var find_void: bool = _pending["find_void"]
	_pending = { }
	_wait = frames_between_bakes
	var inner := Rect2i(margin_pixels, margin_pixels, tile_pixels, tile_pixels)
	var mask: Image = null
	if find_void:
		mask = _mask_viewport.get_texture().get_image()
		if mask == null or mask.is_invisible():
			# Only void: nothing to bake here.
			_release(layer, tile)
			_empty[tile] = true
			return
	var painted: Image = _viewport.get_texture().get_image()
	if painted == null:
		_release(layer, tile)
		return
	painted = painted.get_region(inner)
	# The painterly rectangle covers the viewport, so every pixel has alpha 1
	# (the shader shows a tile pixel only if its alpha is 1).
	if painted.get_format() != Image.FORMAT_RGBA8:
		painted.convert(Image.FORMAT_RGBA8)
	var image: Image = painted
	if mask != null and mask.detect_alpha() != Image.ALPHA_NONE:
		# A part of the tile is void. Keep only the pixels with geometry.
		var keep: Image = _covered(mask)
		if keep == null:
			_release(layer, tile)
			_empty[tile] = true
			return
		image = Image.create_empty(tile_pixels, tile_pixels, false, Image.FORMAT_RGBA8)
		image.blit_rect_mask(painted, keep, Rect2i(0, 0, tile_pixels, tile_pixels), Vector2i.ZERO)
	# The player and its shadow were in the picture: cut them out. The hole
	# is painted live. The tile is baked again when the player has left.
	var rect: Rect2 = _tile_rect(tile)
	var scale: float = tile_pixels / _tile_size
	var has_hole: bool = false
	for mover: Rect2 in movers:
		var cut: Rect2 = mover.grow(0.1).intersection(rect)
		if not cut.has_area():
			continue
		var x0: int = floori((cut.position.x - rect.position.x) * scale)
		var x1: int = ceili((cut.end.x - rect.position.x) * scale)
		var y0: int = floori((rect.end.y - cut.end.y) * scale)  # Image y goes down.
		var y1: int = ceili((rect.end.y - cut.position.y) * scale)
		image.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), Color(0.0, 0.0, 0.0, 0.0))
		has_hole = true
	_tiles.update_layer(image, layer)
	_layer_of[tile] = layer
	if has_hole:
		_dirty[tile] = true
	else:
		_dirty.erase(tile)
	_baked_count += 1


func _release(layer: int, tile: Vector2i) -> void:
	if _layer_of.get(tile, -1) == layer:
		_layer_of.erase(tile)
	_dirty.erase(tile)
	_layer_used[layer] = false


# From the small void mask: an image of the tile size, with alpha 1 where
# the tile has geometry. A pixel next to the void is not kept (the strokes
# there have the colour of the sky). null = nothing to keep.
func _covered(mask: Image) -> Image:
	mask.convert(Image.FORMAT_RGBA8)
	var width: int = mask.get_width()
	var data: PackedByteArray = mask.get_data()
	@warning_ignore("integer_division")
	var m: int = margin_pixels / MASK_DIV
	@warning_ignore("integer_division")
	var n: int = tile_pixels / MASK_DIV
	var out := PackedByteArray()
	out.resize(n * n * 4)
	var any: bool = false
	for y: int in n:
		for x: int in n:
			var covered: bool = true
			for dy: int in range(-1, 2):
				var row: int = (y + m + dy) * width
				for dx: int in range(-1, 2):
					if data[(row + x + m + dx) * 4 + 3] < 128:
						covered = false
						break
				if not covered:
					break
			if covered:
				var index: int = (y * n + x) * 4
				out[index] = 255
				out[index + 1] = 255
				out[index + 2] = 255
				out[index + 3] = 255
				any = true
	if not any:
		return null
	var keep: Image = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, out)
	keep.resize(tile_pixels, tile_pixels, Image.INTERPOLATE_NEAREST)
	return keep
