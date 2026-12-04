# ==============================================================================
#  PAINTERLY CAMERA  (task T05)
# ==============================================================================
#  TASK
#    Choose where the brush strokes live (anchor_to_world):
#      false (default): on the SCREEN. The strokes are a 2D painting over the
#        3D image, always the same size on screen. The camera data is not
#        sent (cam_valid = false).
#      true: on the GROUND. It gives the camera data to the painterly
#        materials every frame, so the strokes move with the world when the
#        camera moves or zooms (see the banner of painterly.gdshader).
#        Walls and other tall things drift a little in this mode.
#    In screen mode it sends the view plane of the camera: view_origin (the
#    screen centre, in metres along the camera right and up axes),
#    view_height (metres) and ref_view_height (stroke_view_height). The
#    strokes move with the image when the camera pans, and grow and shrink
#    with it when it zooms.
#      - Orthographic camera: exact, from the camera position and size.
#      - Perspective camera: the pan of the ground point at the screen centre,
#        added up frame by frame (tall things drift a little).
#    It also sets the quality of the filter (both modes).
#    Characters (D37): the active camera stops seeing render layer 20 (the
#    characters and their blob shadows, see CharacterModel). A second camera
#    that copies the active one renders ONLY layer 20 into a transparent
#    SubViewport, and the shader gets it (dyn_char_tex), with a screen
#    rectangle for each node in the group "dynamic_paint" (dyn_rect,
#    dyn_feet). So the filter paints the background without the characters,
#    then draws the characters over it.
#
#  HOW TO USE
#    It is the node "PainterlyCamera" in mood_filter.tscn. "Materials" has
#    the painterly ShaderMaterials of all 5 moods
#    (art/shaders/moods/<mood>_painterly.tres). If you add a mood that uses
#    painterly.gdshader, add its material to the list.
#
#  DATA IT SENDS (shader uniforms)
#    cam_valid, cam_origin, cam_right, cam_up, cam_back, cam_tan_half_fov,
#    plane_height (the height of the player, or 0 without a player),
#    quality (0 = low, 1 = medium, 2 = high),
#    dyn_on, dyn_char_tex, dyn_count, dyn_rect, dyn_feet (the characters).
#
#  QUALITY
#    "Quality" is the highest quality. With "Auto Quality" on, the quality
#    goes down one step when the game runs below "Min Fps" for 2 seconds
#    (after 3 seconds of warm-up). It never goes up again (no flicker
#    between two qualities). The change is printed in the Output.
#      high:   2 layers of large strokes, small strokes, long octave fade.
#      medium: the same, with a shorter smear and a short octave fade.
#      low:    1 layer of large strokes, no small strokes, no octave fade.
#
#  RULES
#    - It only reads the camera and the player. Two changes, with
#      paint_characters on: it removes layer 20 from the cull mask of the
#      active camera (it gives it back when it leaves the tree), and it adds
#      layer 20 to every light, probe, GI, decal and fog volume (a camera
#      only uses the lights on the layers that it sees).
#    - It sends the data in RenderingServer.frame_pre_draw, after all the
#      _process() calls, so the camera has already moved. (In _process() the
#      strokes can be one frame late and shake.)
#    - It does not use get_parent(). It finds the camera in the viewport and
#      the player in the group "player".
#    - Without a perspective camera that looks down, it sends
#      cam_valid = false, and the shader uses screen space.
# ==============================================================================
extends Node
## Sends the active camera to the painterly shader, so the strokes stay on the world.

enum Quality { LOW, MEDIUM, HIGH }

const WARMUP_TIME: float = 3.0
const MEASURE_TIME: float = 2.0
# Perspective camera only: a jump larger than this part of the screen height
# is a cut (a door teleport), not a pan. The pattern does not follow it.
const MAX_PAN_STEP: float = 0.25
# Characters (D36): the group, the render layer of the mask, and the
# shader array size.
const PAINT_GROUP: StringName = &"dynamic_paint"
const PAINT_LAYER: int = 20
const MAX_CHARACTERS: int = 8

## The ShaderMaterials that use painterly.gdshader.
@export var materials: Array[ShaderMaterial] = []
## The highest quality of the painterly filter.
@export var quality: Quality = Quality.HIGH:
	set(value):
		quality = value
		_current_quality = value
		_send_quality()
## Lower the quality when the game is slow.
@export var auto_quality: bool = true
## Below this frame rate, auto quality goes down one step.
@export_range(20, 144) var min_fps: int = 50
## false: the strokes are fixed on the screen (a 2D painting over the 3D
## image). true: the strokes are fixed on the ground and move with the world.
## Screen mode: the view height (metres) where the strokes have brush_size
## on screen. Use the camera view height at the default zoom (the "size" of an
## orthographic camera). Zoom in and the strokes grow, zoom out and they shrink.
@export_range(1.0, 100.0, 0.1, "suffix:m") var stroke_view_height: float = 13.6
## Draw the characters over the painted background, with their own strokes (D37).
@export var paint_characters: bool = true
## The size of the character image, as a part of the screen size.
@export_range(0.25, 1.0, 0.05) var character_scale: float = 1.0
@export var anchor_to_world: bool = false:
	set(value):
		anchor_to_world = value
		if not value:
			_set_valid(false)

var _player: Node3D
var _current_quality: Quality = Quality.HIGH
var _warmup: float = WARMUP_TIME
var _time: float = 0.0
var _frames: int = 0
# Screen mode, perspective camera: the view origin added up from the pans,
# and the ground point that was at the screen centre in the last frame.
var _origin: Vector2 = Vector2.ZERO
var _last_ground: Vector3
var _has_last_ground: bool = false
var _char_view: SubViewport
var _char_camera: Camera3D
# The camera that does not see layer 20 now (it gets it back in _exit_tree).
var _hidden_from: Camera3D
var _dyn_rect: PackedVector4Array = PackedVector4Array()
var _dyn_feet: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	_current_quality = quality
	_send_quality()
	_set_valid(false) # Screen space until the first camera data (or always).
	_dyn_rect.resize(MAX_CHARACTERS)
	_dyn_feet.resize(MAX_CHARACTERS)
	if paint_characters:
		_make_char_view()
		for node: Node in get_tree().root.find_children("*", "VisualInstance3D", true, false):
			_light_characters(node)
		get_tree().node_added.connect(_light_characters)
	RenderingServer.frame_pre_draw.connect(_send_camera)


# Auto quality: measures the frame rate over MEASURE_TIME seconds.
func _process(delta: float) -> void:
	if not auto_quality or _current_quality == Quality.LOW:
		return
	if _warmup > 0.0:
		_warmup -= delta
		return
	_time += delta
	_frames += 1
	if _time < MEASURE_TIME:
		return
	var fps: float = _frames / _time
	_time = 0.0
	_frames = 0
	if fps < min_fps:
		_current_quality = (_current_quality - 1) as Quality
		_send_quality()
		print("PainterlyCamera: %.0f FPS, painterly quality is now %s." % [fps, Quality.keys()[_current_quality]])


func _send_quality() -> void:
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("quality", int(_current_quality))


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_send_camera):
		RenderingServer.frame_pre_draw.disconnect(_send_camera)
	_show_characters_to(null)
	if get_tree().node_added.is_connected(_light_characters):
		get_tree().node_added.disconnect(_light_characters)


func _send_camera() -> void:
	if not is_inside_tree():
		return
	_send_characters()
	if not anchor_to_world:
		_send_view()
		return
	_has_last_ground = false
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_set_valid(false)
		return
	var xform: Transform3D = camera.get_global_transform_interpolated()
	var back: Vector3 = xform.basis.z.normalized()
	if back.y < 0.05:
		_set_valid(false) # The camera does not look down at the ground.
		return
	var tan_half_fov: float = tan(deg_to_rad(camera.fov) * 0.5)
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		# fov is horizontal: change it to vertical.
		var size: Vector2 = get_viewport().get_visible_rect().size
		tan_half_fov /= size.x / maxf(size.y, 1.0)
	for material: ShaderMaterial in materials:
		if material == null:
			continue
		material.set_shader_parameter("cam_valid", true)
		material.set_shader_parameter("cam_origin", xform.origin)
		material.set_shader_parameter("cam_right", xform.basis.x.normalized())
		material.set_shader_parameter("cam_up", xform.basis.y.normalized())
		material.set_shader_parameter("cam_back", back)
		material.set_shader_parameter("cam_tan_half_fov", tan_half_fov)
		material.set_shader_parameter("plane_height", _plane_height())


# Screen mode: send the view plane of the camera (see the banner).
func _send_view() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var size: Vector2 = get_viewport().get_visible_rect().size
	if camera == null or size.y <= 0.0:
		_has_last_ground = false
		return
	var origin: Vector2
	var height: float
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_has_last_ground = false
		var xform: Transform3D = camera.get_global_transform_interpolated()
		origin = Vector2(xform.origin.dot(xform.basis.x.normalized()),
				xform.origin.dot(xform.basis.y.normalized()))
		height = camera.size
		if camera.keep_aspect == Camera3D.KEEP_WIDTH:
			height *= size.y / maxf(size.x, 1.0) # size is the view width.
	else:
		var centre: Vector2 = size * 0.5
		var ground: Variant = _ground_at(camera, centre)
		if ground == null:
			_has_last_ground = false
			return
		var depth: float = camera.global_position.distance_to(ground)
		var tan_half_fov: float = tan(deg_to_rad(camera.fov) * 0.5)
		if camera.keep_aspect == Camera3D.KEEP_WIDTH:
			tan_half_fov /= size.x / maxf(size.y, 1.0)
		height = 2.0 * depth * tan_half_fov
		if _has_last_ground and not camera.is_position_behind(_last_ground):
			# Where last frame's centre point is now = how far the image moved.
			var step: Vector2 = camera.unproject_position(_last_ground) - centre
			if step.length() < MAX_PAN_STEP * size.y:
				_origin -= Vector2(step.x, -step.y) * (height / size.y)
		_last_ground = ground
		_has_last_ground = true
		origin = _origin
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("view_origin", origin)
			material.set_shader_parameter("view_height", height)
			material.set_shader_parameter("ref_view_height", stroke_view_height)


# The character image: a SubViewport in the same World3D, with a camera that
# sees only render layer 20. Lit like the main image, transparent background.
func _make_char_view() -> void:
	var root: Viewport = get_viewport()
	_char_view = SubViewport.new()
	_char_view.name = "CharacterView"
	_char_view.world_3d = root.find_world_3d()
	_char_view.transparent_bg = true
	_char_view.msaa_3d = root.msaa_3d
	_char_view.screen_space_aa = root.screen_space_aa
	_char_view.use_debanding = root.use_debanding
	_char_view.scaling_3d_mode = root.scaling_3d_mode
	_char_view.scaling_3d_scale = root.scaling_3d_scale
	_char_view.texture_mipmap_bias = root.texture_mipmap_bias
	_char_view.anisotropic_filtering_level = root.anisotropic_filtering_level
	_char_view.positional_shadow_atlas_size = root.positional_shadow_atlas_size
	_char_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_char_camera = Camera3D.new()
	_char_camera.cull_mask = 1 << (PAINT_LAYER - 1)
	_char_view.add_child(_char_camera)
	add_child(_char_view)
	_char_camera.current = true
	var texture: ViewportTexture = _char_view.get_texture()
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("dyn_char_tex", texture)
			material.set_shader_parameter("dyn_on", true)


# A camera only uses the lights (and probes, GI, decals, fog volumes) on the
# layers that it sees. So these also go on layer 20, for the character camera.
func _light_characters(node: Node) -> void:
	if node is Light3D or node is ReflectionProbe or node is VoxelGI 			or node is LightmapGI or node is Decal or node is FogVolume:
		(node as VisualInstance3D).set_layer_mask_value(PAINT_LAYER, true)


# Removes layer 20 from the cull mask of camera, and gives it back to the
# camera that had it removed before. null = give it back only.
func _show_characters_to(camera: Camera3D) -> void:
	if camera == _hidden_from:
		return
	if is_instance_valid(_hidden_from):
		_hidden_from.set_cull_mask_value(PAINT_LAYER, true)
	_hidden_from = camera
	if camera != null:
		camera.set_cull_mask_value(PAINT_LAYER, false)


# Copies the active camera to the character camera, and sends the rectangles.
func _send_characters() -> void:
	if _char_view == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var size: Vector2 = get_viewport().get_visible_rect().size
	var count: int = 0
	if camera != null and size.y > 0.0:
		_show_characters_to(camera)
		var window: Window = get_viewport() as Window
		var pixels: Vector2 = Vector2(window.size) if window != null else size
		var char_size: Vector2i = Vector2i((pixels * character_scale).round()).max(Vector2i.ONE)
		if _char_view.size != char_size:
			_char_view.size = char_size
		var xform: Transform3D = camera.get_global_transform_interpolated()
		_char_camera.global_transform = xform
		_char_camera.projection = camera.projection
		_char_camera.size = camera.size
		_char_camera.fov = camera.fov
		_char_camera.keep_aspect = camera.keep_aspect
		_char_camera.near = camera.near
		_char_camera.far = camera.far
		_char_camera.h_offset = camera.h_offset
		_char_camera.v_offset = camera.v_offset
		_char_camera.environment = camera.environment
		_char_camera.attributes = camera.attributes
		var right: Vector3 = xform.basis.x.normalized()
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
			var points: Array[Vector3] = [
				feet + right * radius, feet - right * radius,
				feet + Vector3.UP * height + right * radius, feet + Vector3.UP * height - right * radius,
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
				var uv: Vector2 = camera.unproject_position(point) / size
				lo = lo.min(uv)
				hi = hi.max(uv)
			if behind:
				continue
			_dyn_rect[count] = Vector4(lo.x, lo.y, hi.x, hi.y)
			_dyn_feet[count] = camera.unproject_position(feet) / size
			count += 1
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("dyn_count", count)
			material.set_shader_parameter("dyn_rect", _dyn_rect)
			material.set_shader_parameter("dyn_feet", _dyn_feet)

func _float_or(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		return float(value)
	return fallback


# The point of the ground plane under a screen position, or null.
func _ground_at(camera: Camera3D, screen_pos: Vector2) -> Variant:
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	if dir.y > -0.01:
		return null # The ray does not go down to the ground.
	var height: float = _plane_height()
	return from + dir * ((height - from.y) / dir.y)


func _set_valid(valid: bool) -> void:
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("cam_valid", valid)


# The ground plane goes through the feet of the player.
func _plane_height() -> float:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return 0.0
	return _player.get_global_transform_interpolated().origin.y
