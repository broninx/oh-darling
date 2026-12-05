extends CharacterBody3D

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

var _step_timer: float = FIRST_STEP_DELAY

@onready var camera_3d: Camera3D = $Camera3D
# The model slot. It turns the model and plays idle and walk. The body itself
# never turns, because the camera is its child.
@onready var _model: CharacterModel = $Model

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
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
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
