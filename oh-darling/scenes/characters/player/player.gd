extends CharacterBody3D
# PLAYER  (task T03)
#   The MC moves in two ways, in EXPLORATION only:
#     1. Keys: WASD, relative to the camera. Shift jogs.
#     2. Click walk: a left click on the ground makes the MC walk to that
#        point, around walls and furniture. A left click on an object or a
#        person that is too far makes the MC walk near it, and then the
#        interaction starts by itself.
#        A double click does the same, but the MC jogs. Its second click
#        does not change the target. A single click, the end of the queue or
#        a WASD key goes back to the walk.
#   The click walk is a queue of actions (PlayerAction): MOVE, then INTERACT.
#   The MC does them in order. A new click replaces the queue. A WASD key, or
#   a state that is not EXPLORATION, empties it.
#   The path comes from LevelNavigation (group "level_navigation"). Without a
#   navigation mesh the MC walks in a straight line.
#   A click on the ground shows the MoveMarker (the child "MoveMarker") on the
#   clicked point. The marker hides when the queue is empty or replaced.
#
#   PUBLIC API (click walk)
#     - walk_to(point)          : walk to a world point
#     - approach(interaction)   : walk near an InteractionComponent, then use it.
#                                 The InteractionComponent calls it on a click.
#     - cancel_actions()        : empty the queue
#     - has_actions() -> bool

# Constants
# The speeds are the real speeds of the MC animations in locomotion_mc.tres,
# for the 1.74 m MC model (mc.glb, MPFB, scale 1). So the feet do not slide.
# If you change one, change the matching point in locomotion_mc.tres too.
# Walk (Man_Walk): one cycle in 1.25 s (the file has 1.30 s).
const SPEED = 1.35
# Jog (Man_Jog, hold the "jog" action, Shift): one cycle in 1.35 s (the file
# has 0.90 s). Man_Jog is the UAL Jog_Fwd, retargeted to the MC rig.
const JOG_SPEED = 4.0
# Footsteps: one sound for each foot, so two in each animation cycle.
const STEP_TIME_WALK: float = 1.25 / 2.0
const STEP_TIME_JOG: float = 1.35 / 2.0
# Slower than this (m/s) is standing, for example against a wall.
const STEP_MIN_SPEED: float = 0.3
# The first step after a stop comes a little later than the start.
const FIRST_STEP_DELAY: float = 0.15

# Click walk.
# A MOVE to a clicked ground point ends this near the point.
const ARRIVE_DISTANCE: float = 0.1
# A point of the path is reached at this distance.
const WAYPOINT_DISTANCE: float = 0.15
# A walk that makes no progress for this long ends (a wall, an NPC in the way).
const STUCK_TIME: float = 0.5
const STUCK_SPEED: float = 0.2
# The click ray: its length, and how many surfaces it may pass.
const CLICK_RAY_LENGTH: float = 500.0
const CLICK_RAY_MAX_HITS: int = 8
# A surface is ground if its normal points up this much.
const WALKABLE_NORMAL_Y: float = 0.7
# A clicked point is reachable if the path ends this near to it.
const REACH_MARGIN: float = 0.6

## The MC walks this near to a clicked object or person before the
## interaction starts (flat distance to its centre). If the object's own
## range is smaller, that range is used. If a wall or a counter stops the MC
## before, the interaction still starts when the object's range allows it.
@export_range(0.5, 5.0, 0.1, "suffix:m") var approach_distance: float = 1.5

var _step_timer: float = FIRST_STEP_DELAY

# The action queue of the click walk. The first item is in progress.
var _actions: Array[PlayerAction] = []
# The path of the MOVE in progress, and the next point of it.
var _path: PackedVector3Array = PackedVector3Array()
var _path_index: int = 0
var _has_path: bool = false
var _stuck_time: float = 0.0
# A left click on the world waits here for the next physics frame.
var _click_pending: bool = false
var _click_position: Vector2 = Vector2.ZERO
# A double click asked for a jog. True until the click walk ends or changes.
var _run_requested: bool = false
var _navigation: LevelNavigation

@onready var camera_3d: Camera3D = $Camera3D
# The model slot. It turns the model and plays idle and walk. The body itself
# never turns, because the camera is its child.
@onready var _model: CharacterModel = $Model
# The icon on the ground at the target of a click walk. Null in a scene
# without the node.
@onready var _move_marker: MoveMarker = get_node_or_null(^"MoveMarker") as MoveMarker

func _ready() -> void:
	GameManager.state_changed.connect(_on_state_changed)
	set_input_enabled(GameManager.state == GameManager.State.EXPLORATION)


func _on_state_changed(new_state: int, _old_state: int) -> void:
	set_input_enabled(new_state == GameManager.State.EXPLORATION)


func set_input_enabled(enabled: bool) -> void:
	set_process_unhandled_input(enabled)  # No more click or key events.
	if not enabled:
		_stop()  # Cancel the walk that is in progress.


func _stop() -> void:
	velocity = Vector3.ZERO
	cancel_actions()


# A left click on the world. The UI and the dialogue balloon take their own
# clicks first, so they never come here. We do not mark the event as handled:
# the InteractionComponent under the mouse must still get it.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	# Godot sends a double click as a normal click, then a click with
	# double_click = true. So the MC starts to walk at once, then jogs.
	# The second click only asks for the jog. It does not choose a new target:
	# the camera follows the MC, so the world moved under the mouse after the
	# first click, and the same object may not be there now.
	if click.double_click and (_click_pending or has_actions()):
		_run_requested = true
		return
	# The ray needs the physics space. We cast it in the next physics frame.
	_click_position = click.position
	_click_pending = true
	_run_requested = click.double_click


# --- Click walk: public API -----------------------------------------------------

## Walk to a world point. Replaces the actions that are in the queue.
func walk_to(point: Vector3) -> void:
	_set_actions([PlayerAction.move(point, ARRIVE_DISTANCE)])


## Walk near an object or a person, then use it. The InteractionComponent
## calls this on a click. Replaces the actions that are in the queue.
func approach(interaction: InteractionComponent) -> void:
	# The same click also came to _unhandled_input. The object wins.
	_click_pending = false
	if interaction == null or GameManager.state != GameManager.State.EXPLORATION:
		return
	var stop: float = approach_distance
	if interaction.interaction_range > 0.0:
		stop = minf(stop, interaction.interaction_range)
	_set_actions([
		PlayerAction.move(interaction.get_interaction_position(), stop),
		PlayerAction.interact(interaction),
	])


## Empties the action queue. The MC stops the click walk.
func cancel_actions() -> void:
	_actions.clear()
	_click_pending = false
	_run_requested = false
	_reset_move()
	_hide_move_marker()


func has_actions() -> bool:
	return not _actions.is_empty()


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Camera basis, flattened to XZ so the ise tilt doesn't affect speed
	var cam_basis := camera_3d.global_transform.basis
	var cam_forward := -cam_basis.z
	var cam_right := cam_basis.x
	cam_forward.y = 0.0
	cam_right.y = 0.0
	cam_forward = cam_forward.normalized()
	cam_right = cam_right.normalized()

	if GameManager.state != GameManager.State.EXPLORATION:
		_stop()
		_model.play_idle()
		_step_timer = FIRST_STEP_DELAY
		return
	# Get the input direction and handle the movement/deceleration.
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	var direction := (cam_right * input_dir.x + cam_forward * -input_dir.y).normalized()

	
	var speed: float = JOG_SPEED if Input.is_action_pressed("jog") else SPEED
	if _click_pending:
		_click_pending = false
		_walk_to_click(_click_position)
	if direction:
		cancel_actions()  # The keys win over the click walk.
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	elif not _actions.is_empty():
		var walk: Vector3 = _run_actions(JOG_SPEED if _run_requested else speed, delta)
		velocity.x = walk.x
		velocity.z = walk.z
	else:
		_run_requested = false  # The click walk ended. The next one walks.
		_hide_move_marker()
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()
	# The real velocity: against a wall the player stands, it does not walk in place.
	_model.set_motion(get_real_velocity(), delta)
	_update_footsteps(delta)


# Plays a footstep at the step rate of the walk or jog animation.
func _update_footsteps(delta: float) -> void:
	var real := get_real_velocity()
	var ground_speed: float = Vector2(real.x, real.z).length()
	if not is_on_floor() or ground_speed < STEP_MIN_SPEED:
		_step_timer = FIRST_STEP_DELAY
		return
	_step_timer -= delta
	if _step_timer > 0.0:
		return
	AudioManager.play_sfx(&"footstep")
	var jogging: bool = ground_speed > (SPEED + JOG_SPEED) * 0.5
	_step_timer += STEP_TIME_JOG if jogging else STEP_TIME_WALK


# --- Click walk: internal -------------------------------------------------------

func _set_actions(actions: Array[PlayerAction]) -> void:
	_actions = actions
	_reset_move()
	# Only a ground click shows the marker again (_walk_to_click).
	_hide_move_marker()


func _hide_move_marker() -> void:
	if _move_marker != null:
		_move_marker.hide_marker()


func _reset_move() -> void:
	_path = PackedVector3Array()
	_path_index = 0
	_has_path = false
	_stuck_time = 0.0


# Does the actions of the queue in order. Returns the walk velocity for this
# frame (flat). Zero when nothing is left, or when an interaction started.
func _run_actions(speed: float, delta: float) -> Vector3:
	while not _actions.is_empty():
		var action: PlayerAction = _actions[0]
		if action.kind == PlayerAction.Kind.MOVE:
			var walk: Vector3 = _move_velocity(action, speed, delta)
			if walk != Vector3.ZERO:
				return walk
			_reset_move()  # Arrived (or cannot go on). Do the next action.
		elif is_instance_valid(action.interaction):
			# All the rules of the object apply (state, blocks, range). If the
			# MC could not come in range, nothing happens.
			action.interaction.try_interact()
		# The interaction may have emptied the queue (a dialogue started).
		if not _actions.is_empty() and _actions[0] == action:
			_actions.pop_front()
	return Vector3.ZERO


# The velocity of one frame of a MOVE action. Zero: the move is finished.
func _move_velocity(action: PlayerAction, speed: float, delta: float) -> Vector3:
	var here: Vector3 = global_position
	if _flat_distance(here, action.target) <= action.stop_distance:
		return Vector3.ZERO
	if not _has_path:
		_make_path(action.target)
	while _path_index < _path.size() and _flat_distance(here, _path[_path_index]) <= WAYPOINT_DISTANCE:
		_path_index += 1
	if _path_index >= _path.size():
		return Vector3.ZERO  # The end of the path.
	var real: Vector3 = get_real_velocity()
	if Vector2(real.x, real.z).length() < STUCK_SPEED:
		_stuck_time += delta
		if _stuck_time > STUCK_TIME:
			return Vector3.ZERO  # Something is in the way.
	else:
		_stuck_time = 0.0
	var to_point: Vector3 = _path[_path_index] - here
	to_point.y = 0.0
	var distance: float = to_point.length()
	# Not faster than the distance that is left, so the MC does not overshoot.
	return to_point / distance * minf(speed, distance / delta)


# The path to the target. Without a navigation mesh: a straight line.
func _make_path(target: Vector3) -> void:
	_path = PackedVector3Array()
	var navigation: LevelNavigation = _get_navigation()
	if navigation != null:
		_path = navigation.find_path(global_position, target)
	if _path.is_empty():
		_path = PackedVector3Array([target])
	_path_index = 0
	_has_path = true


# Starts a walk to the ground point under the mouse (a screen position).
func _walk_to_click(screen_position: Vector2) -> void:
	var point: Vector3 = _ground_point(screen_position)
	if point.is_finite():
		walk_to(point)
		if _move_marker != null:
			_move_marker.show_at(point)


# The ground point under a screen position. Vector3.INF if there is none.
# The ray passes walls and roofs. It takes the first ground that the MC can
# reach. If the MC can reach none, it takes the first ground (the path then
# ends at the nearest place the MC can reach).
func _ground_point(screen_position: Vector2) -> Vector3:
	var from: Vector3 = camera_3d.project_ray_origin(screen_position)
	var ray: Vector3 = camera_3d.project_ray_normal(screen_position)
	var to: Vector3 = from + ray * CLICK_RAY_LENGTH
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var navigation: LevelNavigation = _get_navigation()
	var first: Vector3 = Vector3.INF
	for i: int in CLICK_RAY_MAX_HITS:
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			break
		var point: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		# Go on from a little after this surface. The floor and the walls of a
		# building are one body, so we cannot exclude the body.
		from = point + ray * 0.02
		if normal.y < WALKABLE_NORMAL_Y:
			continue
		if not first.is_finite():
			first = point
		if navigation == null or not navigation.is_ready():
			return point
		if navigation.can_reach(global_position, point, REACH_MARGIN):
			return point
	return first


func _get_navigation() -> LevelNavigation:
	if not is_instance_valid(_navigation):
		_navigation = get_tree().get_first_node_in_group(&"level_navigation") as LevelNavigation
	return _navigation


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
