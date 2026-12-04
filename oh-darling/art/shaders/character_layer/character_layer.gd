# ==============================================================================
#  CHARACTER LAYER  (task T05, D36)
# ==============================================================================
#  TASK
#    Give the painterly filter an image of the world WITHOUT the characters,
#    so the background strokes never move when a character walks by. The
#    characters are then painted over the background with their own strokes
#    (see "CHARACTERS" in painterly.gdshader).
#
#  HOW IT WORKS (one 3D render, as before)
#    1. GameView: the 3D world renders into this SubViewport, not into the
#       root viewport (root disable_3d = true while this node lives). Its
#       camera copies the active camera every frame.
#    2. Mask: a small SubViewport renders only render layer 20 (the
#       characters, see CharacterModel), unshaded,
#       with a transparent background: alpha = character.
#    3. Cache: two SubViewports that take turns (ping-pong). Each frame one
#       of them draws background_cache.gdshader and reads the other one (the
#       last frame). Where there is no character, it is the GameView image.
#       Where there is a character, it keeps the background that it saw
#       there before, moved with the camera. (A single viewport cannot read
#       its own last frame: its screen texture is black.)
#    4. A TextureRect on CanvasLayer -100 shows the cache. So the screen
#       under the mood filter is the background only, and the painterly
#       strokes never see a character. The painterly shader paints the
#       characters from dyn_raw_tex (the GameView image) inside dyn_mask_tex.
#    Godot renders a child viewport before its parent, so the tree is
#    CacheA > CacheB > (GameView, Mask).
#    Extra cost: the mask render (as before), one full screen pass for the
#    cache and one full screen copy.
#
#  HOW TO USE
#    painterly_camera.gd makes this node (paint_characters) and calls
#    update() every frame. Do not add it by hand.
#
#  RULES
#    - Only render layer 20 is in the mask. Do not use layer 20 for other
#      things. Layer 19 is for the blob shadow meshes only: the GameView
#      does not render it, and the painterly filter draws the blobs.
#    - It does not use get_parent().
#    - Without a mood filter the characters are not visible (the screen
#      shows only the background). The mood filter always has one mood.
#    - It gives back the 3D rendering to the root viewport when it leaves
#      the tree.
# ==============================================================================
extends Node
## Splits the 3D image into the background (for the strokes) and the characters.

const PAINT_GROUP: StringName = &"dynamic_paint"
const PAINT_LAYER: int = 20
# The blob shadow meshes (CharacterModel). The GameView does not render them:
# the painterly filter draws them (dyn_blob).
const BLOB_LAYER: int = 19
const MAX_CHARACTERS: int = 8
const CACHE_SHADER: Shader = preload("res://art/shaders/character_layer/background_cache.gdshader")
const OPAQUE_SHADER: Shader = preload("res://art/shaders/character_layer/opaque_draw.gdshader")
# A camera jump larger than this part of the view is a cut: forget the cache.
const MAX_CACHE_SHIFT: float = 0.25

## The painterly materials that get the textures and the rectangles.
var materials: Array[ShaderMaterial] = []
## The size of the mask, as a part of the screen size.
var mask_scale: float = 0.5

var _root: Viewport
var _game_view: SubViewport
var _game_camera: Camera3D
var _mask_view: SubViewport
var _mask_camera: Camera3D
var _caches: Array[SubViewport] = []
var _cache_materials: Array[ShaderMaterial] = []
var _turn: int = 0
var _display: TextureRect
var _has_prev: bool = false
var _prev_origin: Vector2
var _prev_height: float = 1.0
var _dyn_rect: PackedVector4Array = PackedVector4Array()
var _dyn_feet: PackedVector2Array = PackedVector2Array()
var _dyn_blob: PackedVector4Array = PackedVector4Array()
var _dyn_blob_b: PackedVector4Array = PackedVector4Array()


func _ready() -> void:
	_root = get_viewport()
	_dyn_rect.resize(MAX_CHARACTERS)
	_dyn_feet.resize(MAX_CHARACTERS)
	_dyn_blob.resize(MAX_CHARACTERS)
	_dyn_blob_b.resize(MAX_CHARACTERS)
	var world: World3D = _root.find_world_3d()

	# 3. Cache: two viewports, CacheA > CacheB, so B renders before A.
	for index: int in 2:
		var cache: SubViewport = SubViewport.new()
		cache.name = "BackgroundCacheA" if index == 0 else "BackgroundCacheB"
		cache.disable_3d = true
		cache.transparent_bg = true
		cache.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = CACHE_SHADER
		var cache_rect: ColorRect = ColorRect.new()
		cache_rect.material = material
		cache_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		cache.add_child(cache_rect)
		_caches.append(cache)
		_cache_materials.append(material)
	_caches[0].add_child(_caches[1])
	var inner: SubViewport = _caches[1]

	# 1. GameView: the 3D world.
	_game_view = SubViewport.new()
	_game_view.name = "GameView"
	_game_view.world_3d = world
	_game_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_copy_3d_settings(_root, _game_view)
	_game_camera = Camera3D.new()
	_game_view.add_child(_game_camera)
	inner.add_child(_game_view)

	# 2. Mask: only render layer 20, unshaded, transparent background.
	_mask_view = SubViewport.new()
	_mask_view.name = "CharacterMask"
	_mask_view.world_3d = world
	_mask_view.transparent_bg = true
	_mask_view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_mask_view.positional_shadow_atlas_size = 0
	_mask_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_mask_camera = Camera3D.new()
	_mask_camera.cull_mask = 1 << (PAINT_LAYER - 1)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	_mask_camera.environment = environment
	_mask_view.add_child(_mask_camera)
	inner.add_child(_mask_view)
	add_child(_caches[0])
	_game_camera.current = true
	_mask_camera.current = true

	var raw_texture: ViewportTexture = _game_view.get_texture()
	var mask_texture: ViewportTexture = _mask_view.get_texture()
	for index: int in 2:
		_cache_materials[index].set_shader_parameter("raw_tex", raw_texture)
		_cache_materials[index].set_shader_parameter("mask_tex", mask_texture)
		_cache_materials[index].set_shader_parameter("prev_tex", _caches[1 - index].get_texture())

	# 4. The background on the screen, under everything.
	var display_layer: CanvasLayer = CanvasLayer.new()
	display_layer.name = "BackgroundDisplay"
	display_layer.layer = -100
	_display = _make_rect(_caches[0].get_texture())
	var opaque: ShaderMaterial = ShaderMaterial.new()
	opaque.shader = OPAQUE_SHADER
	_display.material = opaque
	display_layer.add_child(_display)
	add_child(display_layer)

	_root.disable_3d = true
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("dyn_mask_tex", mask_texture)
			material.set_shader_parameter("dyn_raw_tex", raw_texture)
			material.set_shader_parameter("dyn_on", true)


func _exit_tree() -> void:
	if is_instance_valid(_root):
		_root.disable_3d = false
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("dyn_on", false)
			material.set_shader_parameter("dyn_count", 0)


## Call it every frame (in RenderingServer.frame_pre_draw), with the camera
## that the player sees.
func update(camera: Camera3D) -> void:
	if camera == null or camera == _game_camera or camera == _mask_camera:
		return
	var view_size: Vector2 = _root.get_visible_rect().size
	if view_size.y <= 0.0:
		return
	var pixels: Vector2i = _render_size()
	if _game_view.size != pixels:
		_game_view.size = pixels
		for cache: SubViewport in _caches:
			cache.size = pixels
		_has_prev = false
	var mask_pixels: Vector2i = Vector2i((Vector2(pixels) * mask_scale).round()).max(Vector2i.ONE)
	if _mask_view.size != mask_pixels:
		_mask_view.size = mask_pixels
	_display.size = view_size

	var xform: Transform3D = camera.get_global_transform_interpolated()
	_copy_camera(camera, _game_camera, xform)
	_game_camera.cull_mask = camera.cull_mask & ~(1 << (BLOB_LAYER - 1))
	_game_camera.environment = camera.environment
	_game_camera.attributes = camera.attributes
	_game_camera.compositor = camera.compositor
	_copy_camera(camera, _mask_camera, xform)
	_send_cache_motion(camera, xform, view_size)
	_send_rects(camera, xform, view_size)


# The real pixel size of the 3D image (the window size, not the stretched size).
func _render_size() -> Vector2i:
	var window: Window = _root as Window
	if window != null:
		return window.size.max(Vector2i.ONE)
	return Vector2i(_root.get_visible_rect().size).max(Vector2i.ONE)


# Where each cache pixel was in the last frame (pan and zoom of the view).
func _send_cache_motion(camera: Camera3D, xform: Transform3D, view_size: Vector2) -> void:
	var right: Vector3 = xform.basis.x.normalized()
	var up: Vector3 = xform.basis.y.normalized()
	var origin: Vector2 = Vector2(xform.origin.dot(right), xform.origin.dot(up))
	var height: float
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		height = camera.size
		if camera.keep_aspect == Camera3D.KEEP_WIDTH:
			height *= view_size.y / maxf(view_size.x, 1.0)
	else:
		# Perspective: the view height at 10 m (an approximation, the cache
		# only fills the pixels behind the characters).
		height = 2.0 * 10.0 * tan(deg_to_rad(camera.fov) * 0.5)
	var aspect: float = view_size.x / maxf(view_size.y, 1.0)
	var scale: float = 1.0
	var shift: Vector2 = Vector2.ZERO
	var reset: bool = not _has_prev
	if _has_prev:
		scale = height / maxf(_prev_height, 0.001)
		shift = Vector2((origin.x - _prev_origin.x) / (_prev_height * aspect),
				-(origin.y - _prev_origin.y) / _prev_height)
		if shift.length() > MAX_CACHE_SHIFT:
			reset = true
	# This frame, cache _turn draws and reads the other one.
	_turn = 1 - _turn
	var material: ShaderMaterial = _cache_materials[_turn]
	material.set_shader_parameter("prev_scale", scale)
	material.set_shader_parameter("prev_shift", shift)
	material.set_shader_parameter("reset", reset)
	_caches[_turn].render_target_update_mode = SubViewport.UPDATE_ONCE
	_caches[1 - _turn].render_target_update_mode = SubViewport.UPDATE_DISABLED
	_display.texture = _caches[_turn].get_texture()
	_prev_origin = origin
	_prev_height = height
	_has_prev = true


# One screen rectangle (UV) and the feet for each character.
func _send_rects(camera: Camera3D, xform: Transform3D, view_size: Vector2) -> void:
	var right: Vector3 = xform.basis.x.normalized()
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(PAINT_GROUP):
		var body: Node3D = node as Node3D
		if body == null or not body.is_visible_in_tree():
			continue
		if count >= MAX_CHARACTERS:
			break
		var radius: float = _float_or(body.get("paint_radius"), 0.5)
		var blob: float = _float_or(body.get("blob_radius"), 0.0)
		var height: float = _float_or(body.get("paint_height"), 1.8)
		var feet: Vector3 = body.get_global_transform_interpolated().origin
		var top: Vector3 = feet + Vector3.UP * height
		var points: Array[Vector3] = [
			feet + right * radius, feet - right * radius, top + right * radius, top - right * radius,
			feet + Vector3(blob, 0.0, blob), feet + Vector3(-blob, 0.0, blob),
			feet + Vector3(blob, 0.0, -blob), feet + Vector3(-blob, 0.0, -blob),
		]
		var lo: Vector2 = Vector2(INF, INF)
		var hi: Vector2 = Vector2(-INF, -INF)
		var behind: bool = false
		for point: Vector3 in points:
			if camera.is_position_behind(point):
				behind = true
				break
			var uv: Vector2 = camera.unproject_position(point) / view_size
			lo = lo.min(uv)
			hi = hi.max(uv)
		if behind:
			continue
		_dyn_rect[count] = Vector4(lo.x, lo.y, hi.x, hi.y)
		var centre: Vector2 = camera.unproject_position(feet) / view_size
		_dyn_feet[count] = centre
		# The blob: a disc on the ground, an ellipse on the screen.
		var axis: Vector3 = Vector3(right.x, 0.0, right.z).normalized() * blob
		var axis_b: Vector3 = Vector3(-axis.z, 0.0, axis.x)
		var a: Vector2 = camera.unproject_position(feet + axis) / view_size - centre
		var b: Vector2 = camera.unproject_position(feet + axis_b) / view_size - centre
		var opacity: float = _float_or(body.get("blob_opacity"), 0.0)
		if not bool(body.get("blob_shadow")):
			opacity = 0.0
		_dyn_blob[count] = Vector4(centre.x, centre.y, a.x, a.y)
		_dyn_blob_b[count] = Vector4(b.x, b.y, opacity, 0.0)
		count += 1
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("dyn_count", count)
			material.set_shader_parameter("dyn_rect", _dyn_rect)
			material.set_shader_parameter("dyn_feet", _dyn_feet)
			material.set_shader_parameter("dyn_blob", _dyn_blob)
			material.set_shader_parameter("dyn_blob_b", _dyn_blob_b)


func _copy_camera(from: Camera3D, to: Camera3D, xform: Transform3D) -> void:
	to.global_transform = xform
	to.projection = from.projection
	to.size = from.size
	to.fov = from.fov
	to.keep_aspect = from.keep_aspect
	to.near = from.near
	to.far = from.far
	to.h_offset = from.h_offset
	to.v_offset = from.v_offset


# The 3D quality settings of the root viewport, for the GameView.
func _copy_3d_settings(from: Viewport, to: Viewport) -> void:
	to.msaa_3d = from.msaa_3d
	to.screen_space_aa = from.screen_space_aa
	to.use_taa = from.use_taa
	to.use_debanding = from.use_debanding
	to.use_occlusion_culling = from.use_occlusion_culling
	to.mesh_lod_threshold = from.mesh_lod_threshold
	to.scaling_3d_mode = from.scaling_3d_mode
	to.scaling_3d_scale = from.scaling_3d_scale
	to.fsr_sharpness = from.fsr_sharpness
	to.texture_mipmap_bias = from.texture_mipmap_bias
	to.anisotropic_filtering_level = from.anisotropic_filtering_level
	to.positional_shadow_atlas_size = from.positional_shadow_atlas_size
	to.positional_shadow_atlas_16_bits = from.positional_shadow_atlas_16_bits
	for quadrant: int in 4:
		to.set_positional_shadow_atlas_quadrant_subdiv(quadrant,
				from.get_positional_shadow_atlas_quadrant_subdiv(quadrant))


func _make_rect(texture: Texture2D) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2.ZERO
	rect.size = _root.get_visible_rect().size
	return rect


func _float_or(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		return float(value)
	return fallback
