# ==============================================================================
#  PAINTERLY CAMERA  (task T05)
# ==============================================================================
#  TASK
#    Send the view plane of the camera to the painterly materials every
#    frame: view_origin (the screen centre, in metres along the camera right
#    and up axes), view_height (metres) and ref_view_height
#    (stroke_view_height). The strokes move with the image when the camera
#    pans, and grow and shrink with it when it zooms.
#      - Orthographic camera: exact, from the camera position and size.
#      - Perspective camera: the pan of the ground point at the screen centre,
#        added up frame by frame (tall things drift a little).
#    It also sets the quality of the filter.
#    The old mode "strokes on the ground" (anchor_to_world) was removed on
#    2026-12-04 (D39 in documents/decisions.md). It is in the Git history
#    (commit ca888cd).
#
#  HOW TO USE
#    It is the node "PainterlyCamera" in mood_filter.tscn. "Materials" has
#    the painterly ShaderMaterials of all 5 moods
#    (art/shaders/moods/<mood>_painterly.tres). If you add a mood that uses
#    painterly.gdshader, add its material to the list.
#
#  DATA IT SENDS (shader uniforms)
#    view_origin, view_height, ref_view_height,
#    quality (0 = low, 1 = medium, 2 = high).
#
#  QUALITY
#    "Quality" is the highest quality. With "Auto Quality" on, the quality
#    goes down one step when the game runs below "Min Fps" for 2 seconds
#    (after 3 seconds of warm-up). It never goes up again (no flicker
#    between two qualities). The change is printed in the Output.
#    Default: low (fast enough for the prototype, see D39).
#      low:    1 layer of large strokes, and small strokes near detail.
#      medium: + a second layer of large strokes, ragged edges, a longer smear.
#      high:   + each stroke finds its own direction.
#
#  RULES
#    - It only reads the camera and the player. It changes nothing in the world.
#    - It sends the data in RenderingServer.frame_pre_draw, after all the
#      _process() calls, so the camera has already moved. (In _process() the
#      strokes can be one frame late and shake.)
#    - It does not use get_parent(). It finds the camera in the viewport and
#      the player in the group "player".
# ==============================================================================
extends Node
## Sends the view plane of the active camera and the quality to the painterly shader.

enum Quality { LOW, MEDIUM, HIGH }

const WARMUP_TIME: float = 3.0
const MEASURE_TIME: float = 2.0
# Perspective camera only: a jump larger than this part of the screen height
# is a cut (a door teleport), not a pan. The pattern does not follow it.
const MAX_PAN_STEP: float = 0.25

## The ShaderMaterials that use painterly.gdshader.
@export var materials: Array[ShaderMaterial] = []
## The highest quality of the painterly filter.
@export var quality: Quality = Quality.LOW:
	set(value):
		quality = value
		_current_quality = value
		_send_quality()
## Lower the quality when the game is slow.
@export var auto_quality: bool = true
## Below this frame rate, auto quality goes down one step.
@export_range(20, 144) var min_fps: int = 50
## The view height (metres) where the strokes have brush_size
## on screen. Use the camera view height at the default zoom (the "size" of an
## orthographic camera). Zoom in and the strokes grow, zoom out and they shrink.
@export_range(1.0, 100.0, 0.1, "suffix:m") var stroke_view_height: float = 13.6

var _player: Node3D
var _current_quality: Quality = Quality.LOW
var _warmup: float = WARMUP_TIME
var _time: float = 0.0
var _frames: int = 0
# Perspective camera: the view origin added up from the pans,
# and the ground point that was at the screen centre in the last frame.
var _origin: Vector2 = Vector2.ZERO
var _last_ground: Vector3
var _has_last_ground: bool = false


func _ready() -> void:
	add_to_group(&"painterly_camera")
	_current_quality = quality
	_send_quality()
	RenderingServer.frame_pre_draw.connect(_send_view)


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
	if RenderingServer.frame_pre_draw.is_connected(_send_view):
		RenderingServer.frame_pre_draw.disconnect(_send_view)


# Sends the view plane of the camera (see the banner).
func _send_view() -> void:
	if not is_inside_tree():
		return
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


# The ground plane goes through the feet of the player.
func _plane_height() -> float:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return 0.0
	return _player.get_global_transform_interpolated().origin.y
