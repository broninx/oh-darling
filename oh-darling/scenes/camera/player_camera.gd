# ==============================================================================
#  PLAYER CAMERA  (task T04)
# ==============================================================================
#  TASK
#    Move the isometric camera. The camera is "semi-fixed": each place has a
#    fixed zoom, and the player can change it only a little.
#      1. Zoom: the zoom is a product of layers.
#
#           zoom = preset.zoom x (1 + wheel) x (1 + move_open) x dialogue
#
#         - preset.zoom : the fixed zoom of the place (a CameraPreset file).
#                         A CameraZone gives its preset while the player is in
#                         it. With no zone, the camera uses default_preset.
#         - wheel       : the mouse wheel, from -preset.wheel_in to
#                         +preset.wheel_out. The value stays when the place
#                         changes (it is clamped to the new range).
#         - move_open   : the view opens a little when the player walks
#                         (walk_open) or jogs (jog_open).
#         - dialogue    : dialogue_zoom while the state is DIALOGUE, else 1.
#         Each layer is smooth, with its own speed.
#         With an orthographic camera the zoom changes "size" (the view
#         height), and the camera does not move. With a perspective camera it
#         moves the camera nearer or farther, along its view direction.
#      2. Look: when the mouse goes away from the screen centre, the camera
#         moves a little toward that side (preset.look_distance). It moves on
#         the ground plane.
#      3. Dialogue: in DIALOGUE the look offset goes to zero and the camera
#         zooms in. If the dialogue came from a click on an object, the view
#         centre moves to the middle between the player and that object (at
#         most dialogue_max_offset). The InteractionComponent gives the point
#         with set_dialogue_focus(). Without a point, the centre is the player.
#         The dialogue box covers the right part of the screen
#         (dialogue_box_width). So the camera also moves to its right by half
#         of that width: the centre is then in the middle of the free part.
#
#  HOW TO USE
#    Put this script on the Camera3D, the child of the player. The position
#    and the size set in the Inspector are the view at zoom 1, with no look
#    offset. The script only changes the position and the size. It never
#    turns the camera, so the player movement (which reads the camera
#    direction) does not change.
#    To give a place its own zoom, put a CameraZone in the level
#    (scenes/components/camera_zone/).
#
#  A NEW CAMERA FEATURE
#    Add a layer (one more factor in _game_zoom() and get_target_zoom()), or
#    a field in CameraPreset. Do not change the old layers.
#
#  PUBLIC API
#    - enter_zone(zone) / leave_zone(zone) : a CameraZone calls them through
#                                            the group "player_camera".
#    - get_active_preset() -> CameraPreset
#    - nudge_wheel(direction)              : one wheel step (-1 in, +1 out).
#    - get_target_zoom() -> float          : the zoom that the camera goes to.
#    - set_dialogue_focus(point)           : the world position of the thing
#                                            that the player talks to. It
#                                            works only in DIALOGUE.
#    - get_target_centre_offset() -> Vector3
#    - jump_to_game_view()                 : see MAIN MENU.
#
#  MAIN MENU
#    In MAIN_MENU the camera shows the town from far away (menu_zoom), with
#    no look offset. A large view would reach below the camera, so the
#    camera moves back along its view direction (_pull_back()). With an
#    orthographic camera this does not change the image.
#    A game that starts in the main menu starts at this zoom.
#    When the menu closes (Play), the camera zooms in to the game zoom
#    (menu_smooth).
#    If the game starts in another level (D64), the level loader calls
#    jump_to_game_view() under the paint (group "player_camera"), so the
#    first picture of the game is the normal view.
#
#  RULES
#    - The wheel works only in EXPLORATION (world input rule).
#    - The look offset follows the mouse only in EXPLORATION, and only while
#      the window has the focus. In DIALOGUE and in the main menu it goes to
#      zero. In PAUSED it stays where it is.
#    - move_open works only in EXPLORATION.
#
#  MUST NOT
#    - Turn the camera.
#    - Read a manager in _process() (it reads GameManager.state once per
#      state change). It reads the speed of the player body in _process():
#      the player is not a manager.
# ==============================================================================
class_name PlayerCamera
extends Camera3D
## Semi-fixed isometric camera: a fixed zoom for each place, a small wheel
## range, and a small look offset toward the mouse.

## The camera values when the player is in no CameraZone (the town).
@export var default_preset: CameraPreset = preload("res://data/camera/outside.tres")
## How fast the zoom goes to the fixed zoom of a new place. Higher is faster.
@export_range(0.2, 20.0, 0.1) var preset_smooth: float = 2.0

@export_group("Wheel")
## Change of the wheel value for one wheel step (0.05 = 5% of the fixed zoom).
@export_range(0.01, 0.5, 0.01) var zoom_step: float = 0.05
## How fast the zoom follows the wheel. Higher is faster.
@export_range(1.0, 30.0, 0.5) var zoom_smooth: float = 8.0

@export_group("Look")
## Part of the screen around the centre where the mouse does nothing (0 to 1).
@export_range(0.0, 0.9, 0.01) var look_dead_zone: float = 0.2
## How fast the look offset follows the mouse. Higher is faster.
@export_range(0.5, 20.0, 0.5) var look_smooth: float = 3.0

@export_group("Movement")
## The walk speed of the player (m/s). At this speed the view opens by walk_open.
@export_range(0.1, 10.0, 0.05, "suffix:m/s") var walk_speed: float = 1.35
## The jog speed of the player (m/s). At this speed the view opens by jog_open.
@export_range(0.1, 20.0, 0.05, "suffix:m/s") var jog_speed: float = 4.0
## How much the view opens at walk speed (0.03 = 3%).
@export_range(0.0, 0.5, 0.01) var walk_open: float = 0.03
## How much the view opens at jog speed (0.08 = 8%).
@export_range(0.0, 0.5, 0.01) var jog_open: float = 0.08
## How fast the view opens and closes. Low is slow: a short jog changes little.
@export_range(0.2, 20.0, 0.1) var move_smooth: float = 1.5

@export_group("Dialogue")
## The zoom factor in a dialogue (0.8 = 20% nearer than before the dialogue).
@export_range(0.3, 1.0, 0.01) var dialogue_zoom: float = 0.8
## The largest move of the view centre toward the thing that the player talks to.
@export_range(0.0, 10.0, 0.1, "suffix:m") var dialogue_max_offset: float = 4.0
## The part of the screen width that the dialogue box covers, at the right
## (0.4 = 40%). In a dialogue, the view centre is the middle of the free part
## at the left. Change it if the layout of the dialogue balloon changes
## (scenes/ui/dialogue_ui/dialogue_balloon.tscn: the panel starts at 0.64, its
## soft edge at 0.5).
@export_range(0.0, 0.8, 0.01) var dialogue_box_width: float = 0.4
## How fast the camera goes to and from the dialogue view. Higher is faster.
@export_range(0.2, 20.0, 0.1) var dialogue_smooth: float = 2.5

@export_group("Main menu")
## The zoom in the main menu (the town from far away).
@export_range(1.0, 10.0, 0.1) var menu_zoom: float = 5.0
## How fast the camera zooms in and out of the main menu view. Higher is faster.
@export_range(0.2, 10.0, 0.1) var menu_smooth: float = 1.2

## A large orthographic view reaches below the camera: there the ground is
## behind the camera and is cut off. The camera then moves back along its view
## direction (the image does not change), with this margin in metres.
const PULL_BACK_MARGIN: float = 8.0
## Below this speed (m/s) the player counts as standing still.
const REST_SPEED: float = 0.3

var _base_offset: Vector3
var _base_size: float
var _zoom: float = 1.0  # The zoom that the camera shows now.
var _look: Vector3 = Vector3.ZERO
var _active: bool = false
var _in_menu: bool = false
var _menu_move: bool = false  # The camera moves from the menu view to the game view.

# The layers. Each one is smoothed toward its target.
var _preset_zoom: float = 1.0
var _wheel: float = 0.0
var _target_wheel: float = 0.0
var _move_open: float = 0.0
var _dialogue: float = 1.0

var _in_dialogue: bool = false
var _has_focus: bool = false
var _focus: Vector3 = Vector3.ZERO  # World position of the dialogue partner.
var _centre: Vector3 = Vector3.ZERO  # The move of the view centre, smoothed.
var _box_shift: float = 0.0  # 0..1: how much of the dialogue box shift is on.

var _zones: Array[CameraZone] = []  # The zones that the player is in, in enter order.
var _player: CharacterBody3D


func _ready() -> void:
	add_to_group(&"player_camera")
	if default_preset == null:
		default_preset = CameraPreset.new()
	_base_offset = position
	_base_size = size
	_preset_zoom = get_active_preset().zoom
	GameManager.state_changed.connect(_on_state_changed)
	_active = GameManager.state == GameManager.State.EXPLORATION
	_in_menu = GameManager.state == GameManager.State.MAIN_MENU
	_in_dialogue = GameManager.state == GameManager.State.DIALOGUE
	_zoom = menu_zoom if _in_menu else _game_zoom()


func _on_state_changed(new_state: int, _old_state: int) -> void:
	_active = new_state == GameManager.State.EXPLORATION
	_in_dialogue = new_state == GameManager.State.DIALOGUE
	if not _in_dialogue:
		_has_focus = false
	var in_menu: bool = new_state == GameManager.State.MAIN_MENU
	if in_menu == _in_menu:
		return
	_in_menu = in_menu
	_menu_move = not in_menu


# --- Public API ---------------------------------------------------------------

## The player came into a CameraZone. The zone calls it (group "player_camera").
func enter_zone(zone: CameraZone) -> void:
	if zone != null and not _zones.has(zone):
		_zones.append(zone)
	_clamp_wheel()


## The player left a CameraZone, or the zone left the tree.
func leave_zone(zone: CameraZone) -> void:
	_zones.erase(zone)
	_clamp_wheel()


## The preset that the camera uses now: the zone with the highest
## camera_priority (the newest one wins a tie), or default_preset.
func get_active_preset() -> CameraPreset:
	var best: CameraZone = null
	for i: int in range(_zones.size() - 1, -1, -1):
		var zone: CameraZone = _zones[i]
		if not is_instance_valid(zone):
			_zones.remove_at(i)  # The zone was freed without leave_zone().
			continue
		if zone.preset == null:
			continue
		# From the newest to the oldest: an older zone must be strictly higher.
		if best == null or zone.camera_priority > best.camera_priority:
			best = zone
	return best.preset if best != null else default_preset


## One step of the mouse wheel: -1 zooms in, +1 zooms out. The value stays in
## the wheel range of the active preset.
func nudge_wheel(direction: int) -> void:
	_target_wheel += float(direction) * zoom_step
	_clamp_wheel()


## The zoom that the camera goes to (the layer targets, not smoothed).
## Not valid in the main menu.
func get_target_zoom() -> float:
	var preset: CameraPreset = get_active_preset()
	var wheel: float = clampf(_target_wheel, -preset.wheel_in, preset.wheel_out)
	return preset.zoom * (1.0 + wheel) * (1.0 + _move_target()) * _dialogue_target()


## The world position of the thing that the player talks to. The
## InteractionComponent calls it after it starts a dialogue (group
## "player_camera"). The camera ignores it when the state is not DIALOGUE.
func set_dialogue_focus(point: Vector3) -> void:
	if not _in_dialogue:
		return
	_focus = point
	_has_focus = true


## The move of the view centre that the camera goes to (world axes, y = 0):
## half of the way from the player to the dialogue focus, at most
## dialogue_max_offset. Zero without a focus.
func get_target_centre_offset() -> Vector3:
	if not _in_dialogue or not _has_focus:
		return Vector3.ZERO
	var player: CharacterBody3D = _get_player()
	if player == null:
		return Vector3.ZERO
	var to_focus: Vector3 = _focus - player.global_position
	to_focus.y = 0.0
	return (to_focus * 0.5).limit_length(dialogue_max_offset)


## Goes to the game view at once: the zoom of the place, no look offset, no
## slow zoom out of the menu view. The level loader calls it under the paint
## (D64).
func jump_to_game_view() -> void:
	_menu_move = false
	_clamp_wheel()
	_preset_zoom = get_active_preset().zoom
	_wheel = _target_wheel
	_move_open = 0.0
	_dialogue = _dialogue_target()
	_centre = get_target_centre_offset()
	_box_shift = 1.0 if _in_dialogue else 0.0
	_look = Vector3.ZERO
	_zoom = _game_zoom()


## How much the view opens for a flat player speed (m/s): 0 at rest,
## walk_open at walk_speed, jog_open at jog_speed and above. Linear between.
static func move_open_for_speed(speed: float, walk_speed: float, jog_speed: float,
		walk_open: float, jog_open: float) -> float:
	if speed <= REST_SPEED:
		return 0.0
	if speed <= walk_speed:
		return remap(speed, REST_SPEED, walk_speed, 0.0, walk_open)
	if speed >= jog_speed:
		return jog_open
	return remap(speed, walk_speed, jog_speed, walk_open, jog_open)


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	var wheel := event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
		nudge_wheel(-1)
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		nudge_wheel(1)
	else:
		return
	get_viewport().set_input_as_handled()


# --- Frame --------------------------------------------------------------------

func _process(delta: float) -> void:
	# The layers also run under the menu view, so there is no jump at the end
	# of the zoom out of the menu.
	_preset_zoom = _smooth(_preset_zoom, get_active_preset().zoom, preset_smooth, delta)
	_wheel = _smooth(_wheel, _target_wheel, zoom_smooth, delta)
	_move_open = _smooth(_move_open, _move_target(), move_smooth, delta)
	_dialogue = _smooth(_dialogue, _dialogue_target(), dialogue_smooth, delta)
	_centre = _centre.lerp(get_target_centre_offset(), 1.0 - exp(-dialogue_smooth * delta))
	_box_shift = _smooth(_box_shift, 1.0 if _in_dialogue else 0.0, dialogue_smooth, delta)
	var game_zoom: float = _game_zoom()
	if _in_menu:
		_zoom = _smooth(_zoom, menu_zoom, menu_smooth, delta)
	elif _menu_move:
		# A slow zoom from the menu view to the game view.
		_zoom = _smooth(_zoom, game_zoom, menu_smooth, delta)
		if absf(_zoom - game_zoom) < 0.01:
			_menu_move = false
	else:
		_zoom = game_zoom
	if _in_menu or _in_dialogue:
		_look = _look.lerp(Vector3.ZERO, 1.0 - exp(-look_smooth * delta))
	elif _active and get_window().has_focus():
		_look = _look.lerp(_target_look(), 1.0 - exp(-look_smooth * delta))
	if projection == PROJECTION_ORTHOGONAL:
		# Orthographic: only the view size zooms. The camera stays far away,
		# so it does not go into tall buildings.
		size = _base_size * _zoom
		position = (_base_offset + _look + _centre + transform.basis.z * _pull_back()
				+ transform.basis.x * _box_shift_metres())
	else:
		position = _base_offset * _zoom + _look + _centre


# --- Layers -------------------------------------------------------------------

static func _smooth(from: float, to: float, speed: float, delta: float) -> float:
	return lerpf(from, to, 1.0 - exp(-speed * delta))


# The game zoom now: the product of the smoothed layers.
func _game_zoom() -> float:
	return _preset_zoom * (1.0 + _wheel) * (1.0 + _move_open) * _dialogue


func _dialogue_target() -> float:
	return dialogue_zoom if _in_dialogue else 1.0


# Orthographic: how far the camera moves to its right (metres), so that the
# view centre is in the middle of the screen part that the dialogue box does
# not cover. Half of the box width, in metres of the view that is shown now.
func _box_shift_metres() -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.y <= 0.0:
		return 0.0
	var view_width: float = size * view.x / view.y  # "size" is the view height.
	return _box_shift * dialogue_box_width * 0.5 * view_width


# The player body (group "player"). Null if there is none.
func _get_player() -> CharacterBody3D:
	if not is_instance_valid(_player) and is_inside_tree():
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	return _player if is_instance_valid(_player) else null


# Keeps the wheel value in the range of the active preset.
func _clamp_wheel() -> void:
	var preset: CameraPreset = get_active_preset()
	_target_wheel = clampf(_target_wheel, -preset.wheel_in, preset.wheel_out)


# The opening that the speed of the player asks for now.
func _move_target() -> float:
	if not _active:
		return 0.0
	var player: CharacterBody3D = _get_player()
	if player == null:
		return 0.0
	var speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	return move_open_for_speed(speed, walk_speed, jog_speed, walk_open, jog_open)


# Orthographic: how far the camera must move back so that the bottom of the
# view is still in front of it. The bottom edge of the view is size / 2 below
# the camera on the view plane. Its height above the player is the camera
# height minus that. Moving back along basis.z raises it by basis.z.y per metre.
func _pull_back() -> float:
	var back: Vector3 = transform.basis.z
	var up: Vector3 = transform.basis.y
	if back.y <= 0.01:
		return 0.0
	var bottom_height: float = _base_offset.y - size * 0.5 * up.y
	return maxf(0.0, (PULL_BACK_MARGIN - bottom_height) / back.y)


# The look offset for the mouse position, on the ground plane.
func _target_look() -> Vector3:
	var view_size: Vector2 = get_viewport().get_visible_rect().size
	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return Vector3.ZERO
	# -1..1 from the centre. y is positive at the bottom of the screen.
	var mouse: Vector2 = (get_viewport().get_mouse_position() / view_size) * 2.0 - Vector2.ONE
	mouse = mouse.clamp(-Vector2.ONE, Vector2.ONE)
	var amount: float = clampf((mouse.length() - look_dead_zone) / (1.0 - look_dead_zone), 0.0, 1.0)
	if amount <= 0.0:
		return Vector3.ZERO
	var direction: Vector2 = mouse.normalized() * amount
	# Screen right and screen up, flattened on the ground.
	var right: Vector3 = transform.basis.x
	var up_on_ground: Vector3 = -transform.basis.z
	right.y = 0.0
	up_on_ground.y = 0.0
	var offset: Vector3 = right.normalized() * direction.x + up_on_ground.normalized() * -direction.y
	# The preset gives the distance at the fixed zoom of the place. The wheel
	# and the other layers scale it with the view.
	var layers: float = _zoom / _preset_zoom if _preset_zoom > 0.0 else 1.0
	return offset * get_active_preset().look_distance * layers
