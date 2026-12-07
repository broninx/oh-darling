# ==============================================================================
#  CAMERA PRESET  (Resource, task T04)
# ==============================================================================
#  TASK
#    Hold the camera values of one kind of place (outside, a large room, a
#    small room). It is data only.
#
#  HOW TO USE
#    Make a .tres file in data/camera/. Give it to a CameraZone (preset) or to
#    the PlayerCamera (default_preset). Tune the values in the Inspector.
#
#  WHO READS IT
#    - PlayerCamera (scenes/camera/player_camera.gd)
#
#  A NEW CAMERA FEATURE
#    Add a field here with a default that changes nothing. Then read it in
#    PlayerCamera. The old preset files stay valid.
# ==============================================================================
class_name CameraPreset
extends Resource
## The camera values of one kind of place.

## The fixed zoom of the place (1 = the default view of the camera scene).
## Smaller is nearer.
@export_range(0.2, 3.0, 0.01) var zoom: float = 1.0
## How far the mouse wheel can zoom in from the fixed zoom (0.15 = 15%).
@export_range(0.0, 0.5, 0.01) var wheel_in: float = 0.15
## How far the mouse wheel can zoom out from the fixed zoom (0.15 = 15%).
@export_range(0.0, 0.5, 0.01) var wheel_out: float = 0.15
## The largest look offset toward the mouse (metres, at the fixed zoom).
@export_range(0.0, 10.0, 0.1, "suffix:m") var look_distance: float = 3.5
