# ==============================================================================
#  MOVE MARKER
# ==============================================================================
#  TASK
#    Show a splash of paint on the ground at the target of a click walk: a
#    gold drop, and strokes that shoot outward from it again and again. It has
#    the painted look of the game (rough edges that change, like the paint
#    filter).
#
#  HOW TO USE
#    player.tscn has one instance, named "MoveMarker". player.gd calls it.
#    The marker does not move with its parent ("top_level" is on).
#
#  PUBLIC API
#    - show_at(point)  : put the marker on a world point. The drop grows, and
#                        the strokes start their loop. Each call gives a new
#                        shape.
#    - hide_marker()   : all fades out. A second call does nothing.
#
#  HOW IT WORKS
#    It is a flat MeshInstance3D (a PlaneMesh of 1 x 1 m, scaled by "size"), a
#    little above the ground. The shader move_marker.gdshader draws the splash
#    without a texture. This script only animates four shader values:
#      - "progress"     : the drop grows, once.
#      - "ray_progress" : the strokes paint themselves outward.   } the loop
#      - "fly"          : the strokes fly off outward and fade.   }
#      - "opacity"      : all fades out at the end.
#    The stroke loop: paint ("paint_time"), stay ("hold_time"), fly off
#    ("fly_time"), then again.
#    The look (colours, sizes, rough edges, boil) is in the material: select
#    the node and open "Material Override" in the Inspector.
#    It has no physics body, so it takes no mouse click. It is in the 3D world,
#    so walls hide it and the paint filter paints over it.
#    Why a shader: no built-in node makes rough edges that change, or a stroke
#    that paints itself.
#
#  MUST NOT
#    - Decide when the walk starts or ends. The player decides it.
#    - Use get_parent().
# ==============================================================================
class_name MoveMarker
extends MeshInstance3D
## A splash of paint on the ground at the target of a click walk.

## The width of the marker on the ground (the strokes end a little before the border).
@export_range(0.1, 3.0, 0.05, "suffix:m") var size: float = 0.6
## The marker is this much above the clicked point, so the ground does not hide it.
@export_range(0.0, 0.5, 0.005, "suffix:m") var lift: float = 0.03

@export_group("Stroke loop")
## The strokes paint themselves outward in this time. The drop grows in the same time.
@export_range(0.01, 2.0, 0.01, "suffix:s") var paint_time: float = 0.22
## The strokes stay on the ground for this time.
@export_range(0.0, 3.0, 0.01, "suffix:s") var hold_time: float = 0.4
## The strokes fly off outward and fade in this time. Then the loop starts again.
@export_range(0.01, 2.0, 0.01, "suffix:s") var fly_time: float = 0.3

@export_group("End")
## The whole marker fades out in this time.
@export_range(0.0, 2.0, 0.01, "suffix:s") var fade_time: float = 0.2

const PROGRESS: StringName = &"progress"
const RAY_PROGRESS: StringName = &"ray_progress"
const FLY: StringName = &"fly"
const OPACITY: StringName = &"opacity"
const SEED: StringName = &"seed"
const ANGLE: StringName = &"angle"

var _material: ShaderMaterial
# The drop (once) and the fade at the end.
var _tween: Tween
# The stroke loop.
var _loop: Tween
var _hiding: bool = false


func _ready() -> void:
	top_level = true
	visible = false
	scale = Vector3(size, 1.0, size)
	_material = material_override as ShaderMaterial
	if _material == null:
		push_warning("MoveMarker: 'Material Override' must be a ShaderMaterial with move_marker.gdshader.")


## Puts the marker on a world point (on the ground) and starts the animation.
func show_at(point: Vector3) -> void:
	_stop_tweens()
	_hiding = false
	global_position = point + Vector3.UP * lift
	visible = true
	if _material == null:
		return
	# A new shape for each click.
	_material.set_shader_parameter(SEED, randf_range(0.0, 100.0))
	_material.set_shader_parameter(ANGLE, randf_range(0.0, TAU))
	_material.set_shader_parameter(OPACITY, 1.0)
	_material.set_shader_parameter(PROGRESS, 0.0)
	_reset_strokes()
	_tween = create_tween()
	_tween.tween_method(_set_value.bind(PROGRESS), 0.0, 1.0, paint_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The stroke loop: paint, stay, fly off, again.
	_loop = create_tween().set_loops()
	_loop.tween_method(_set_value.bind(RAY_PROGRESS), 0.0, 1.0, paint_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_loop.tween_interval(maxf(hold_time, 0.001))
	_loop.tween_method(_set_value.bind(FLY), 0.0, 1.0, fly_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_loop.tween_callback(_reset_strokes)


## The marker fades out. Does nothing if it is hidden or if it fades already.
func hide_marker() -> void:
	if not visible or _hiding:
		return
	if fade_time <= 0.0 or _material == null:
		_stop_tweens()
		visible = false
		return
	_hiding = true
	# The stroke loop goes on during the fade, so the marker does not freeze.
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_value.bind(OPACITY), 1.0, 0.0, fade_time)
	_tween.tween_callback(_on_fade_finished)


func _on_fade_finished() -> void:
	_stop_tweens()
	_hiding = false
	visible = false


func _reset_strokes() -> void:
	_material.set_shader_parameter(RAY_PROGRESS, 0.0)
	_material.set_shader_parameter(FLY, 0.0)


# tween_method gives the value first. The parameter name is bound after it.
func _set_value(value: float, parameter: StringName) -> void:
	_material.set_shader_parameter(parameter, value)


func _stop_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _loop != null and _loop.is_valid():
		_loop.kill()
	_tween = null
	_loop = null
