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
#    Characters (D36): with paint_characters on, it makes a CharacterLayer
#    (art/shaders/character_layer/character_layer.gd) and updates it every
#    frame. The CharacterLayer gives the filter a screen without the
#    characters, a mask of them and their real image, so the background
#    strokes stay still and the characters get their own strokes.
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
#    The characters: CharacterLayer sends dyn_on, dyn_mask_tex, dyn_raw_tex,
#    dyn_count, dyn_rect, dyn_feet, dyn_blob, dyn_blob_b.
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
#    - It only reads the camera and the player. It changes nothing in the world.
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
const CHARACTER_LAYER: Script = preload("res://art/shaders/character_layer/character_layer.gd")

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
## Paint the characters with their own strokes over the background (D36).
@export var paint_characters: bool = true
## The size of the character mask, as a part of the screen size.
@export_range(0.25, 1.0, 0.05) var mask_scale: float = 0.5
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
var _character_layer: Node


func _ready() -> void:
	_current_quality = quality
	_send_quality()
	_set_valid(false) # Screen space until the first camera data (or always).
	if paint_characters:
		_character_layer = CHARACTER_LAYER.new()
		_character_layer.name = "CharacterLayer"
		_character_layer.set("materials", materials)
		_character_layer.set("mask_scale", mask_scale)
		add_child(_character_layer)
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


func _send_camera() -> void:
	if not is_inside_tree():
		return
	if _character_layer != null:
		_character_layer.call("update", get_viewport().get_camera_3d())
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
