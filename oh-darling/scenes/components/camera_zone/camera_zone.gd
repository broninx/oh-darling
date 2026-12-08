# ==============================================================================
#  CAMERA ZONE  (component, task T04)
# ==============================================================================
#  TASK
#    Tell the camera which CameraPreset to use while the player is in a place
#    (a room, a floor). The camera then goes smoothly to the zoom of the place.
#
#  HOW TO USE
#    1. Add camera_zone.tscn to a level scene.
#    2. Give the instance a CollisionShape3D child that fills the place. Make
#       it a little larger than the room, so the player at a door is inside.
#    3. Set "preset" to a file in data/camera/.
#    If two zones overlap, the zone with the higher "camera_priority" wins. With the
#    same priority, the zone that the player entered last wins.
#
#  WHAT IT DOES
#    - Player comes in:  enter_zone(self) on the group "player_camera".
#    - Player goes out, or the zone leaves the tree (a door loads another
#      level):           leave_zone(self) on the group "player_camera".
#    - It finds the player with the group "player".
#    - It does not take mouse clicks (input_ray_pickable is off, D29).
#
#  MUST NOT
#    - Change game data or the game state. It only tells the camera.
#    - Move or turn the camera. Only PlayerCamera does that.
#    - Use get_parent().
# ==============================================================================
class_name CameraZone
extends Area3D
## Gives the camera a CameraPreset while the player is in the zone.

## The camera values of this place.
@export var preset: CameraPreset
## A zone with a higher number wins over the zones that overlap it.
@export var camera_priority: int = 0

var _inside: bool = false


func _ready() -> void:
	input_ray_pickable = false
	if preset == null:
		push_warning("CameraZone '%s': set 'preset' in the Inspector." % name)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	# The level is removed (a door to another level).
	if _inside:
		_inside = false
		get_tree().call_group(&"player_camera", &"leave_zone", self)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not _inside:
		_inside = true
		get_tree().call_group(&"player_camera", &"enter_zone", self)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and _inside:
		_inside = false
		get_tree().call_group(&"player_camera", &"leave_zone", self)
