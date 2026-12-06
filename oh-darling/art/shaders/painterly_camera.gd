# ==============================================================================
#  PAINTERLY CAMERA  (task T05)
# ==============================================================================
#  TASK
#    Send the view plane of the camera to the painterly materials every
#    frame: view_origin (the screen centre, in metres along the camera right
#    and up axes), view_height (metres) and ref_view_height
#    (stroke_view_height). The strokes move with the image when the camera
#    pans, and grow and shrink with it when it zooms.
#    Far views (above far_view_height, the main menu): the strokes stop
#    getting smaller and grow to far_stroke_scale (D58). ref_view_height
#    then changes with the zoom.
#      - Orthographic camera: exact, from the camera position and size.
#      - Perspective camera: the pan of the ground point at the screen centre,
#        added up frame by frame (tall things drift a little).
#    It also sets the quality of the filter.
#    Main menu look (D58): in MAIN_MENU, the values of "Menu Look"
#    (art/shaders/moods/menu_painterly.tres: large, smeared strokes) replace
#    the stroke values of every mood. The colours stay those of the mood. The
#    change takes "Menu Blend Time" in both directions. The game values come
#    back when the node leaves the tree, and the paint bake starts again.
#    In the menu the strokes of each mood boil at their own speed ("Menu Boil
#    Fps", D61): slow in fog, fast in storm. boil_fps does not blend: it
#    switches at the middle of the change.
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
# Menu look: these parameters switch at the middle of the blend. A blend of
# boil_fps would change the stroke pattern many times in each frame
# (floor(TIME * boil_fps) in the shader), so the strokes would flicker.
const SWITCH_PARAMS: Array[StringName] = [&"boil_fps"]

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
## Far views (the main menu, D58): above this view height the strokes stop
## getting smaller on the screen. Use the view height of the farthest game zoom
## (13.6 m x 1.4), so the game zoom does not change.
@export_range(1.0, 200.0, 0.1, "suffix:m") var far_view_height: float = 19.2
## In a far view the strokes grow to this many times their size at
## far_view_height. 1.4 gives the stroke size of the default game view.
## The growth is complete at 3x far_view_height.
@export_range(1.0, 4.0, 0.05) var far_stroke_scale: float = 1.4
## The look of the main menu (D58). In MAIN_MENU, each parameter in this
## material replaces the value of every mood material. Put only stroke values
## in it, not colours, so each mood keeps its own colours.
@export var menu_look: ShaderMaterial
## The time of the change to and from the menu look.
@export_range(0.0, 5.0, 0.1, "suffix:s") var menu_blend_time: float = 1.5
## The boil of each mood in the main menu: how many times per second its
## strokes change. One value for each material in "Materials", in the same
## order. A value here replaces boil_fps of the menu look for that mood.
@export var menu_boil_fps: PackedFloat32Array = PackedFloat32Array()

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
# Menu look: the menu values and the game values of each material (one
# Dictionary for each material), and the blend (0 = game, 1 = menu).
var _menu_values: Array[Dictionary] = []
var _game_values: Array[Dictionary] = []
var _menu_weight: float = 0.0
var _menu_target: float = 0.0


func _ready() -> void:
	add_to_group(&"painterly_camera")
	_current_quality = quality
	_send_quality()
	RenderingServer.frame_pre_draw.connect(_send_view)
	_read_menu_look()
	GameManager.state_changed.connect(_on_state_changed)
	if GameManager.state == GameManager.State.MAIN_MENU:
		_menu_target = 1.0
		_menu_weight = 1.0
		_apply_menu_look()


func _on_state_changed(new_state: int, _old_state: int) -> void:
	_menu_target = 1.0 if new_state == GameManager.State.MAIN_MENU else 0.0


func _process(delta: float) -> void:
	_blend_menu_look(delta)
	_measure_quality(delta)


# Auto quality: measures the frame rate over MEASURE_TIME seconds.
func _measure_quality(delta: float) -> void:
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
	# The materials are shared resources. They stay in memory after a scene
	# reload (Back to Menu), so give them their game values again.
	_menu_weight = 0.0
	_apply_menu_look()


# --- Menu look -----------------------------------------------------------------

# Reads the parameters that menu_look sets (and the boil of each mood in
# menu_boil_fps), and the game value of each one in each mood material.
func _read_menu_look() -> void:
	_menu_values.clear()
	_game_values.clear()
	if menu_look == null or menu_look.shader == null:
		return
	var shared: Dictionary = { }
	for uniform: Dictionary in menu_look.shader.get_shader_uniform_list():
		var param: StringName = uniform["name"]
		var value: Variant = menu_look.get_shader_parameter(param)
		if value != null:
			shared[param] = value
	for i: int in materials.size():
		var material: ShaderMaterial = materials[i]
		var menu: Dictionary = shared.duplicate()
		if i < menu_boil_fps.size():
			menu[&"boil_fps"] = menu_boil_fps[i]
		var game: Dictionary = { }
		if material != null:
			for param: StringName in menu:
				game[param] = material.get_shader_parameter(param)
		_menu_values.append(menu)
		_game_values.append(game)


func _blend_menu_look(delta: float) -> void:
	if _menu_values.is_empty() or is_equal_approx(_menu_weight, _menu_target):
		return
	var step: float = delta / maxf(menu_blend_time, 0.001)
	_menu_weight = move_toward(_menu_weight, _menu_target, step)
	_apply_menu_look()
	if _menu_weight == 0.0:
		# The bake keeps a copy of the material. Give it the game values.
		get_tree().call_group(&"paint_bake", &"restart")


# Sets each menu parameter of each material to a mix of its game value and its
# menu value. Numbers, colours and vectors blend. Other values, and the values
# in SWITCH_PARAMS, switch at half.
func _apply_menu_look() -> void:
	var t: float = smoothstep(0.0, 1.0, _menu_weight)
	for i: int in mini(materials.size(), _game_values.size()):
		var material: ShaderMaterial = materials[i]
		if material == null:
			continue
		for param: StringName in _menu_values[i]:
			var game: Variant = _game_values[i][param]
			var menu: Variant = _menu_values[i][param]
			if game == null:
				game = RenderingServer.shader_get_parameter_default(material.shader.get_rid(), param)
			if param in SWITCH_PARAMS:
				material.set_shader_parameter(param, menu if t >= 0.5 else game)
			else:
				material.set_shader_parameter(param, _mix(game, menu, t))


func _mix(a: Variant, b: Variant, t: float) -> Variant:
	if t <= 0.0:
		return a
	if t >= 1.0:
		return b
	if typeof(a) == TYPE_FLOAT and typeof(b) == TYPE_FLOAT:
		return lerpf(a, b, t)
	if typeof(a) == typeof(b) and typeof(a) in [TYPE_COLOR, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4]:
		return a.lerp(b, t)
	return b if t >= 0.5 else a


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
	var ref_height: float = _stroke_reference(height)
	for material: ShaderMaterial in materials:
		if material != null:
			material.set_shader_parameter("view_origin", origin)
			material.set_shader_parameter("view_height", height)
			material.set_shader_parameter("ref_view_height", ref_height)


# The view height where the strokes have brush_size on the screen. Normal views:
# stroke_view_height, so the strokes zoom with the image. Far views: it grows
# with the view, so the strokes keep a size on the screen (see the exports).
# The value is continuous, so a zoom has no jump.
func _stroke_reference(height: float) -> float:
	if height <= far_view_height:
		return stroke_view_height
	var grow: float = smoothstep(0.0, 1.0, (height - far_view_height) / (2.0 * far_view_height))
	return stroke_view_height * height / far_view_height * lerpf(1.0, far_stroke_scale, grow)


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
