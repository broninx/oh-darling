# ==============================================================================
#  WALK FATIGUE  (component)
# ==============================================================================
#  TASK
#    Lower one hidden axis while the player walks. Every "meters" walked,
#    the axis goes down by "amount".
#    Example: energy -0.05 every meter.
#
#  HOW TO USE IT
#    1. In player.tscn, add a child node "WalkFatigue" (or instance
#       walk_fatigue.tscn) directly under the player.
#    2. Choose the axis, the amount and the meters.
#    player.gd does not change.
#
#  HOW IT MEASURES
#    It reads the position of its parent (the player) every physics frame and
#    adds the distance on the ground (X and Z, not the height, so falling or
#    stairs do not count). It counts only in EXPLORATION.
#    A jump longer than "max_step" in one frame is a teleport (a door, a new
#    scene) and does not count.
#
#  MUST NOT
#    - Change an axis in another way than EmotionManager.shift().
#    - Move the player or read the input. It only watches.
# ==============================================================================
@tool
class_name WalkFatigue
extends Node
## Lowers one hidden axis for every meter the player walks.

## The hidden axis to lower (see EmotionManager.AXES).
@export_enum("energy", "self_perception", "paranoia", "dereism") var axis: String = "energy"

## How much the axis goes down every "meters" walked.
@export_range(0.0, 1.0, 0.005) var amount: float = 0.05

## How many meters give one "amount".
@export_range(0.1, 100.0, 0.1, "or_greater") var meters: float = 1.0

## A move longer than this in one frame is a teleport and does not count.
@export var max_step: float = 2.0

var _body: Node3D
var _last: Vector3
var _walked: float = 0.0  # Meters since the last push.


func _ready() -> void:
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	_body = get_parent() as Node3D
	if _body == null:
		push_error("WalkFatigue: the parent must be the player (a Node3D).")
		set_physics_process(false)
		return
	_last = _body.global_position


func _get_configuration_warnings() -> PackedStringArray:
	if not get_parent() is Node3D:
		return PackedStringArray(["Put WalkFatigue directly under the player."])
	return PackedStringArray()


# The parent moves first (tree order), so here the new position is ready.
func _physics_process(_delta: float) -> void:
	var now: Vector3 = _body.global_position
	var step: float = Vector2(now.x - _last.x, now.z - _last.z).length()
	_last = now
	if GameManager.state != GameManager.State.EXPLORATION:
		return
	if step > max_step:
		return
	_walked += step
	while _walked >= meters:
		_walked -= meters
		EmotionManager.shift(axis, -amount)
