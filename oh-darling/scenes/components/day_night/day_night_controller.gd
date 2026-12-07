# ==============================================================================
#  DAY NIGHT CONTROLLER  (component)
# ==============================================================================
#  TASK
#    Change the light of the world with the hour of the game clock: the sun,
#    the ambient light and the sky. Turn on the lamps of the night when it
#    gets dark, and turn them off in the morning.
#    The values of each hour are in a DayNightPreset file:
#    res://data/time_of_day/day_night.tres.
#
#  HOW TO USE
#    1. Add day_night_controller.tscn to the main scene (next to the
#       WorldEnvironment).
#    2. Put the sun (DirectionalLight3D) in the group "sun".
#    3. Put each lamp of the night (street lamps, lit windows, candles of the
#       camps) in the group "night_lights". Put a light that is only there in
#       the day (sun through a window) in the group "day_lights".
#    The lamps can be in any level. When a door loads a level, its lamps get
#    the light of the hour at once.
#
#  WHAT IT DOES
#    - It reads the clock. It never changes it (only TimeManager does).
#    - When the clock moves (only in dialogues, D18), the light changes in
#      "transition_time" seconds. The first state comes at once.
#    - A lamp keeps its own energy from the scene. The controller multiplies
#      it by the "night_lights" curve. A lamp at 0 is hidden (it costs nothing).
#    - After a change it empties the paint bake (group "paint_bake"), because
#      the baked tiles have the old light.
#
#  LISTENS TO
#    - TimeManager.time_changed
#    - SceneTree.node_added (lamps of a new level)
#
#  MUST NOT
#    - Change the clock, game data or the game state.
#    - Use get_parent(). It finds the sun, the lamps and the bake by group,
#      and the Environment in the World3D.
#    - Put light values in code. They are in the .tres file.
# ==============================================================================
extends Node3D
## Changes the sun, the ambient light and the lamps with the hour of the game clock.

## The light of each hour.
@export var preset: DayNightPreset = preload("res://data/time_of_day/day_night.tres")

var _environment: Environment
var _sun: DirectionalLight3D
var _state: Dictionary = { }  # The light that is on the screen now.
var _from: Dictionary = { }  # The start of the change.
var _to: Dictionary = { }  # The end of the change.
var _tween: Tween
# The energy of each lamp in its scene. Light3D -> float.
var _night_lamps: Dictionary = { }
var _day_lamps: Dictionary = { }


func _ready() -> void:
	TimeManager.time_changed.connect(_on_time_changed)
	get_tree().node_added.connect(_on_node_added)
	# The WorldEnvironment gives its Environment to the World3D when it enters
	# the tree. Wait one frame, so the order of the nodes does not matter.
	_setup.call_deferred()


func _setup() -> void:
	_environment = get_world_3d().environment
	if _environment == null:
		push_warning("DayNightController: the scene has no WorldEnvironment.")
	_sun = get_tree().get_first_node_in_group(&"sun") as DirectionalLight3D
	if _sun == null:
		push_warning("DayNightController: no DirectionalLight3D in the group \"sun\".")
	for node: Node in get_tree().get_nodes_in_group(&"night_lights"):
		_add_lamp(node)
	for node: Node in get_tree().get_nodes_in_group(&"day_lights"):
		_add_lamp(node)
	if preset == null:
		push_warning("DayNightController: no preset.")
		return
	# First state: we missed the old signals.
	_state = preset.sample(TimeManager.minutes)
	_apply(_state)


func _on_time_changed(_day: int, minutes: int) -> void:
	if preset == null or _state.is_empty():
		return
	var target: Dictionary = preset.sample(minutes)
	if _tween != null and _tween.is_running():
		_tween.kill()
	if preset.transition_time <= 0.0:
		_state = target
		_apply(_state)
		_refresh_bake()
		return
	_from = _state.duplicate()
	_to = target
	_tween = create_tween()
	_tween.tween_method(_blend, 0.0, 1.0, preset.transition_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_refresh_bake)


# A step of the change: a mix of the start and the end.
func _blend(weight: float) -> void:
	for key: String in _to:
		_state[key] = lerp(_from[key], _to[key], weight)
	_apply(_state)


func _apply(state: Dictionary) -> void:
	if is_instance_valid(_sun):
		_sun.light_energy = state.sun_energy
		_sun.light_color = state.sun_color
	if _environment != null:
		_environment.ambient_light_energy = state.ambient_energy
		_environment.ambient_light_color = state.ambient_color
		_environment.background_energy_multiplier = state.sky_energy
	var night: float = state.night
	_apply_lamps(_night_lamps, night)
	_apply_lamps(_day_lamps, 1.0 - night)


func _apply_lamps(lamps: Dictionary, amount: float) -> void:
	for lamp: Variant in lamps.keys():
		if not is_instance_valid(lamp):
			lamps.erase(lamp)  # The lamp was in a level that a door unloaded.
			continue
		_set_lamp(lamp, lamps[lamp], amount)


func _set_lamp(lamp: Light3D, energy: float, amount: float) -> void:
	lamp.light_energy = energy * amount
	lamp.visible = amount > 0.001


# A lamp of a level that a door loads now.
func _on_node_added(node: Node) -> void:
	if node is Light3D and (node.is_in_group(&"night_lights") or node.is_in_group(&"day_lights")):
		_add_lamp(node)


func _add_lamp(node: Node) -> void:
	var lamp := node as Light3D
	if lamp == null:
		return
	var lamps: Dictionary = _night_lamps if lamp.is_in_group(&"night_lights") else _day_lamps
	if lamps.has(lamp):
		return
	lamps[lamp] = lamp.light_energy
	if not _state.is_empty():
		_set_lamp(lamp, lamps[lamp], _state.night if lamps == _night_lamps else 1.0 - _state.night)


# The baked paint tiles have the old light. Paint them again.
func _refresh_bake() -> void:
	get_tree().call_group(&"paint_bake", &"invalidate")
