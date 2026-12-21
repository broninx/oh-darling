# ==============================================================================
#  DISTORTION ANOMALY  (component, task T10, Distortion level 1)
# ==============================================================================
#  TASK
#    Distortion level 1 of the GDD: "small anomalies, an object out of place".
#    From min_level up, the target goes to the wrong spot (a Marker3D). Under
#    min_level it goes back home. It sends anomaly_changed, so other scripts
#    (Echoes T11, sensitive objects T12, a sound) can react.
#
#  HOW TO USE
#    1. Instance distortion_anomaly.tscn in the level, next to the object.
#    2. Add a Marker3D where the object must NOT be. Turn it as the object
#       must be turned there.
#    3. In the Inspector: Target = the object (its root, with its collision),
#       Wrong Spot = the Marker3D.
#    The home of the object is where it is when the level loads.
#
#
#  SIGNALS IT SENDS
#    - anomaly_changed(active) : when the object moves, and once at start.
#
#  SIGNALS IT LISTENS TO
#    - EmotionManager.distortion_changed
#    - GameManager.state_changed
#
#  PUBLIC API
#    - is_active : true while the object is in the wrong spot (read only).
#
#  RULES
#    - It only reads the Distortion. It never changes game data.
#    - It checks the camera only while a change waits (_process off otherwise).
#    - Limit: the camera check uses two points (home and wrong spot), not the
#      size of the object. Put the Marker3D at the centre of the object.
#
#  MUST NOT
#    - Save anything. After a load it reads the Distortion again.
# ==============================================================================
class_name DistortionAnomaly
extends Node
## Distortion level 1: moves one object to a wrong spot, when the player does not see it.

## Sent when the object moves, and once when the scene loads.
signal anomaly_changed(active: bool)

## The object that goes out of place.
@export var target: Node3D
## Where the object goes: a Marker3D, with the position and the turn.
@export var wrong_spot: Node3D
## The lowest Distortion level of the anomaly.
@export_range(1, 3) var min_level: int = 1

## True while the object is in the wrong spot.
var is_active: bool = false

var _home: Transform3D
var _want: bool = false


func _ready() -> void:
	set_process(false)
	if target == null or wrong_spot == null:
		push_warning("%s: set Target and Wrong Spot in the Inspector." % get_path())
		return
	_home = target.global_transform
	EmotionManager.distortion_changed.connect(_on_distortion_changed)
	GameManager.state_changed.connect(_on_state_changed)
	_want = EmotionManager.get_distortion() >= min_level
	_apply()


func _on_distortion_changed(new_level: int, _old_level: int) -> void:
	_want = new_level >= min_level
	set_process(_want != is_active) # Wait for the moment nobody sees it.


func _on_state_changed(_new_state: GameManager.State, old_state: GameManager.State) -> void:
	if old_state == GameManager.State.DIALOGUE and _want != is_active:
		_apply() # GDD: the swap can happen after a dialogue.


func _process(_delta: float) -> void:
	if _want == is_active:
		set_process(false)
	elif not _is_seen():
		_apply()


func _is_seen() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	return camera.is_position_in_frustum(_home.origin) \
			or camera.is_position_in_frustum(wrong_spot.global_position)


func _apply() -> void:
	is_active = _want
	target.global_transform = wrong_spot.global_transform if is_active else _home
	set_process(false)
	anomaly_changed.emit(is_active)
