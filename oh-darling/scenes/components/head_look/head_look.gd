# ==============================================================================
#  HEAD LOOK  (component)
# ==============================================================================
#  TASK
#    Make a character look at the mouse cursor.
#      1. The head turns to the cursor, left and right, up to head_limit.
#      2. If the cursor is farther to the side and the character stands, the
#         whole model turns to the cursor. The head stays on the cursor.
#         - The turn starts only when the cursor is calm (slower than
#           cursor_calm_speed) for body_turn_delay. A cursor that moves fast
#           starts no turn.
#         - The turn starts slowly and stops slowly (body_turn_time).
#         - A cursor that moves fast during a turn does not change it. The
#           model ends the turn to the last calm cursor place. A good turn
#           is more important than an exact one.
#         - The model steps while it turns (CharacterModel.turn()).
#      3. If the character walks, the model follows the walk direction
#         (CharacterModel does that). The head looks at the cursor up to
#         head_limit. If the cursor is behind (walk_give_up_angle), the head
#         looks forward.
#      4. The head looks forward when the cursor is on the character, and
#         when the game is not in EXPLORATION (a dialogue, the pause...).
#
#  HOW IT WORKS
#    It uses the built-in LookAtModifier3D of Godot. When the game starts, it
#    finds the Skeleton3D of the model and adds the modifier and a target
#    point to it. Then it only moves the target point. The modifier turns the
#    head bone on top of the animation that plays.
#    The animations need no head-turn clip.
#
#  HOW TO USE
#    - Add head_look.tscn to a character scene. Set "model" to the
#      CharacterModel node in the Inspector.
#    - The model must have a Skeleton3D with the bone "bone_name".
#
#  WHAT IT READS
#    - GameManager.state (it asks, it keeps no copy)
#    - The mouse position and the active camera of its viewport
#
#  MUST NOT
#    - Move the character.
#    - Use get_parent(). It knows only the model that the export gives it.
#    - Turn the model while it walks. Only CharacterModel does that.
# ==============================================================================
class_name HeadLook
extends Node3D
## Turns the head of a character to the mouse cursor, and the body when the head cannot reach.

## The model slot of the character.
@export var model: CharacterModel
## The head bone of the skeleton.
@export var bone_name: StringName = &"head"

@export_group("Head")
## The largest head turn to each side.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var head_limit: float = deg_to_rad(60.0)
## How fast the head follows. Higher is faster.
@export_range(1.0, 40.0, 0.5) var head_smooth: float = 9.0
## While the character walks: with the cursor farther than this to the side,
## the head looks forward.
@export_range(0.0, 180.0, 1.0, "radians_as_degrees") var walk_give_up_angle: float = deg_to_rad(100.0)
## The head looks forward when the cursor is this near to the character.
@export_range(0.0, 3.0, 0.05, "suffix:m") var near_distance: float = 0.6

@export_group("Body")
## The cursor must be calm and out of reach of the head for this long before
## the body turns.
@export_range(0.0, 2.0, 0.01, "suffix:s") var body_turn_delay: float = 0.3
## The cursor is calm when it goes around the character slower than this
## (degrees in each second).
@export_range(10.0, 720.0, 5.0, "radians_as_degrees") var cursor_calm_speed: float = deg_to_rad(120.0)
## About how long a body turn takes. Higher is slower and softer.
@export_range(0.1, 2.0, 0.05, "suffix:s") var body_turn_time: float = 0.45
## The largest turn speed of the body (degrees in each second).
@export_range(30.0, 720.0, 5.0, "radians_as_degrees") var body_max_turn_speed: float = deg_to_rad(240.0)
## Below this speed (m/s) the character stands.
@export_range(0.0, 1.0, 0.01, "suffix:m/s") var stand_speed: float = 0.2

# The height of the character for the "cursor is on the character" test.
const BODY_HEIGHT: float = 1.8
# How far in front of the head the target point is.
const TARGET_DISTANCE: float = 2.0
# Below this head turn the animation shows more and more (no hard switch).
const BLEND_ANGLE: float = deg_to_rad(8.0)
# A turn is done below this angle and this speed.
const TURN_DONE_ANGLE: float = deg_to_rad(1.0)
const TURN_DONE_SPEED: float = deg_to_rad(5.0)

var _skeleton: Skeleton3D
var _modifier: LookAtModifier3D
var _target: Marker3D
var _head_yaw: float = 0.0  # Relative to the model. 0 = forward.
var _body_turning: bool = false
var _turn_left: float = 0.0  # The angle that the body must still turn.
var _turn_velocity: float = 0.0
var _calm_time: float = 0.0
var _last_cursor: float = 0.0
var _has_last_cursor: bool = false


func _ready() -> void:
	if model == null:
		push_warning("HeadLook '%s': set 'model' in the Inspector." % name)
		set_process(false)
		return
	var found: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or (found[0] as Skeleton3D).find_bone(bone_name) < 0:
		push_warning("HeadLook '%s': the model has no skeleton with the bone '%s'." % [name, bone_name])
		set_process(false)
		return
	_skeleton = found[0]
	_target = Marker3D.new()
	_target.top_level = true
	add_child(_target)
	_modifier = LookAtModifier3D.new()
	_modifier.bone_name = bone_name
	_modifier.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
	_modifier.primary_rotation_axis = Vector3.AXIS_Y
	_modifier.use_secondary_rotation = false  # Left and right only.
	_modifier.influence = 0.0
	_skeleton.add_child(_modifier)
	_modifier.target_node = _modifier.get_path_to(_target)


func _process(delta: float) -> void:
	var wanted: float = _update_look(delta)
	_head_yaw = lerpf(_head_yaw, wanted, 1.0 - exp(-head_smooth * delta))
	# The target point: in front of the head, turned by the head yaw.
	var head: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_rest(_skeleton.find_bone(bone_name)).origin
	var yaw: float = model.global_rotation.y + _head_yaw
	_target.global_position = head + Vector3(sin(yaw), 0.0, cos(yaw)) * TARGET_DISTANCE
	_modifier.influence = clampf(absf(_head_yaw) / BLEND_ANGLE, 0.0, 1.0)


# Turns the body if it must, and returns the head yaw that the character
# wants now.
func _update_look(delta: float) -> float:
	var cursor: Variant = _get_cursor_yaw()
	var wanted: float = 0.0
	var step: float = 0.0
	if cursor == null or GameManager.state != GameManager.State.EXPLORATION:
		_stop_turn()
		_has_last_cursor = false
	else:
		var side: float = wrapf(cursor - model.global_rotation.y, -PI, PI)
		var calm: bool = _is_cursor_calm(cursor, delta)
		if model.get_speed() > stand_speed:
			_stop_turn()
			wanted = clampf(side, -head_limit, head_limit) if absf(side) < walk_give_up_angle else 0.0
		else:
			if _body_turning:
				if calm:
					_turn_left = side  # A calm cursor can move the goal.
			elif calm and absf(side) > head_limit:
				_calm_time += delta
				if _calm_time >= body_turn_delay:
					_body_turning = true
					_turn_left = side
			else:
				_calm_time = 0.0
			if _body_turning:
				step = _turn_step(delta)
			wanted = clampf(side, -head_limit, head_limit)
	model.turn(step, delta)
	return wanted


# One step of the body turn: a slow start and a slow stop (a critically
# damped spring from _turn_left to 0). Returns the angle for this frame.
func _turn_step(delta: float) -> float:
	var omega: float = 2.0 / body_turn_time
	var x: float = omega * delta
	var decay: float = 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var max_change: float = body_max_turn_speed * body_turn_time
	var change: float = clampf(_turn_left, -max_change, max_change)
	var temp: float = (_turn_velocity + omega * change) * delta
	_turn_velocity = (_turn_velocity - omega * temp) * decay
	var left: float = (_turn_left - change) + (change + temp) * decay
	var step: float = _turn_left - left
	_turn_left = left
	if absf(_turn_left) < TURN_DONE_ANGLE and absf(_turn_velocity) < TURN_DONE_SPEED:
		_stop_turn()
	return step


func _stop_turn() -> void:
	_body_turning = false
	_turn_left = 0.0
	_turn_velocity = 0.0
	_calm_time = 0.0


# True if the cursor goes around the character slower than cursor_calm_speed.
func _is_cursor_calm(cursor: float, delta: float) -> bool:
	var calm: bool = false
	if _has_last_cursor and delta > 0.0:
		calm = absf(wrapf(cursor - _last_cursor, -PI, PI)) / delta < cursor_calm_speed
	_last_cursor = cursor
	_has_last_cursor = true
	return calm


# The world yaw from the character to the ground point under the cursor.
# null if there is no camera, or if the cursor is on the character.
func _get_cursor_yaw() -> Variant:
	var viewport: Viewport = get_viewport()
	var camera: Camera3D = viewport.get_camera_3d()
	if camera == null:
		return null
	var mouse: Vector2 = viewport.get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse)
	var direction: Vector3 = camera.project_ray_normal(mouse)
	var feet: Vector3 = model.global_position
	# The cursor is on the character: the ray goes near the body.
	var far: Vector3 = from + direction * 1000.0
	var nearest: PackedVector3Array = Geometry3D.get_closest_points_between_segments(
			from, far, feet, feet + Vector3.UP * BODY_HEIGHT)
	if nearest[0].distance_to(nearest[1]) < near_distance:
		return null
	var hit: Variant = Plane(Vector3.UP, feet.y).intersects_ray(from, direction)
	if hit == null:
		return null
	var to: Vector3 = (hit as Vector3) - feet
	if Vector2(to.x, to.z).length() < 0.01:
		return null
	return atan2(to.x, to.z)
