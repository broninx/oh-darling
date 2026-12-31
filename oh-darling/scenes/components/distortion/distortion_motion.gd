# ==============================================================================
#  DISTORTION MOTION  (task T10, Distortion levels 2 and 3, no shader)
# ==============================================================================
#  TASK
#    Show the Distortion levels 2 and 3 of the GDD with the engine, not with
#    a screen shader.
#      - Level 2: the room sways and tilts. The image of the world (the
#        WorldView) moves and turns slowly. The camera does not turn
#        (PlayerCamera rule), so the player movement and the clicks stay
#        correct. The image zooms in a little, so the window edges never show.
#      - Level 3: the same sway, stronger (level_3_factor). And each node in
#        the group "distortion_break" comes loose: it goes up a little and
#        turns slowly, like a floating piece.
#      - Levels 0 and 1: nothing. Level 1 is DistortionAnomaly (same folder).
#
#  HOW TO USE
#    It is the child "DistortionMotion" of art/shaders/distortion_filter.tscn,
#    so every scene with the distortion filter has it (scenes/world/main.tscn).
#    To make a prop float at level 3: select its MESH node (not the body with
#    the collision) and add it to the group "distortion_break" (Node panel >
#    Groups). The collision stays where it is, so the player does not get
#    stuck.

#  SIGNALS IT LISTENS TO
#    - EmotionManager.distortion_changed
#
#  RULES
#    - It only reads the Distortion. It never changes game data.
#    - It finds the WorldView in the group "world_view". It does not use
#      get_parent().
#    - The WorldView sets its own scale when the window changes size. This
#      node puts the same scale back (with its zoom) at each frame, and the
#      exact values of the WorldView when the effect ends.
#    - At level 0 and 1 it does not run (_process off), so it costs nothing.
#    - While props float it calls invalidate() in the group "paint_bake" at
#      each frame: in the baked moods (fog) the tiles would show them still.
#      So at level 3 the whole picture is painted live, as in storm.
#    - The paused game pauses the sway too.
#
# ==============================================================================
extends Node
## Distortion levels 2 and 3: the world image sways and tilts, and the props in the group "distortion_break" float.

const BREAK_GROUP: StringName = &"distortion_break"
const PAINT_BAKE_GROUP: StringName = &"paint_bake"
const WORLD_VIEW_GROUP: StringName = &"world_view"

@export_group("Sway (levels 2 and 3)")
## The largest tilt of the image at level 2.
@export_range(0.0, 10.0, 0.1, "suffix:°") var tilt_degrees: float = 1.5
## How far the image moves at level 2, as a part of the window height.
@export_range(0.0, 0.05, 0.001) var sway_offset: float = 0.012
## How many slow swings in one second. Lower is slower.
@export_range(0.01, 2.0, 0.01, "suffix:Hz") var sway_speed: float = 0.12
## Level 3 sways this many times more than level 2.
@export_range(1.0, 4.0, 0.1) var level_3_factor: float = 2.0

@export_group("Floating props (level 3)")
## How high a prop goes.
@export_range(0.0, 2.0, 0.01, "suffix:m") var break_lift: float = 0.25
## How much it goes up and down while it floats.
@export_range(0.0, 0.5, 0.01, "suffix:m") var break_bob: float = 0.06
## The largest turn of a prop.
@export_range(0.0, 45.0, 0.5, "suffix:°") var break_turn: float = 8.0
## How many slow movements in one second. Lower is slower.
@export_range(0.01, 2.0, 0.01, "suffix:Hz") var break_speed: float = 0.15

@export_group("")
## The time of a change of level.
@export_range(0.0, 10.0, 0.1, "suffix:s") var change_time: float = 2.0
## Test only. -1 = follow the game. 0 to 3 = show this level, in any mood.
@export_range(-1, 3) var preview_level: int = -1

## 0 = no sway, 1 = level 2, level_3_factor = level 3.
var _sway: float = 0.0
## 0 = the props are in place, 1 = they float (level 3).
var _break: float = 0.0
var _time: float = 0.0
var _tween: Tween
var _view: Control
## The start transform of each floating prop: {Node3D: Transform3D}.
var _bases: Dictionary = {}


func _ready() -> void:
	set_process(false)
	EmotionManager.distortion_changed.connect(_on_distortion_changed)
	if preview_level >= 0:
		_show_level(preview_level)
	else:
		_show_level(EmotionManager.get_distortion()) # We missed the old signals.


func _exit_tree() -> void:
	_reset_view()
	_reset_props()


func _on_distortion_changed(new_level: int, _old_level: int) -> void:
	if preview_level < 0:
		_show_level(new_level)


func _show_level(level: int) -> void:
	var sway_target: float = 0.0
	if level >= 3:
		sway_target = level_3_factor
	elif level == 2:
		sway_target = 1.0
	var break_target: float = 1.0 if level >= 3 else 0.0
	if is_equal_approx(sway_target, _sway) and is_equal_approx(break_target, _break):
		return
	if _tween != null and _tween.is_running():
		_tween.kill()
	set_process(true)
	_tween = create_tween().set_parallel(true) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "_sway", sway_target, change_time)
	_tween.tween_property(self, "_break", break_target, change_time)


func _process(delta: float) -> void:
	_time += delta
	_apply_sway()
	_apply_break()
	var moving: bool = _tween != null and _tween.is_running()
	if not moving and is_zero_approx(_sway) and is_zero_approx(_break):
		_reset_view()
		_reset_props()
		set_process(false)


func _find_view() -> Control:
	if _view == null or not is_instance_valid(_view):
		_view = get_tree().get_first_node_in_group(WORLD_VIEW_GROUP) as Control
	return _view


# The image turns around the window centre and moves a little.
func _apply_sway() -> void:
	var view: Control = _find_view()
	if view == null or view.size.x < 1.0 or view.size.y < 1.0:
		return
	var screen: Vector2 = view.get_viewport().get_visible_rect().size
	var base_scale: Vector2 = screen / view.size
	var w: float = TAU * sway_speed * _time
	var angle: float = deg_to_rad(tilt_degrees) * _sway * sin(w)
	var offset: Vector2 = Vector2(sin(w * 0.73 + 1.3), 0.5 * sin(w * 0.57 + 0.4)) \
			* sway_offset * _sway * screen.y
	# The smallest zoom that still covers the window after the turn and the move.
	var c: float = absf(cos(angle))
	var s: float = absf(sin(angle))
	var zoom: float = maxf((screen.x * c + screen.y * s) / screen.x,
			(screen.x * s + screen.y * c) / screen.y)
	zoom += 2.0 * maxf(absf(offset.x) / screen.x, absf(offset.y) / screen.y)
	view.pivot_offset = view.size * 0.5
	view.rotation = angle
	view.scale = base_scale * zoom
	# The pivot (the centre of the image) goes to the window centre + offset.
	view.position = screen * 0.5 + offset - view.size * 0.5


# The same values that WorldView._apply() gives.
func _reset_view() -> void:
	var view: Control = _find_view()
	if view == null or view.size.x < 1.0 or view.size.y < 1.0:
		return
	view.rotation = 0.0
	view.pivot_offset = Vector2.ZERO
	view.position = Vector2.ZERO
	view.scale = view.get_viewport().get_visible_rect().size / view.size


func _apply_break() -> void:
	if is_zero_approx(_break) and _bases.is_empty():
		return
	for node: Node in get_tree().get_nodes_in_group(BREAK_GROUP):
		var prop: Node3D = node as Node3D
		if prop != null and not _bases.has(prop):
			_bases[prop] = prop.transform
	for prop: Variant in _bases.keys():
		if not is_instance_valid(prop):
			_bases.erase(prop) # A level was unloaded.
			continue
		var node: Node3D = prop as Node3D
		var base: Transform3D = _bases[node]
		# Each prop has its own phase and axis, from its name and its place.
		var key: int = absi(hash(str(node.get_path())))
		var phase: float = float(key % 1000) / 1000.0 * TAU
		var axis: Vector3 = Vector3(sin(phase * 3.1), 1.0, cos(phase * 1.7)).normalized()
		var w: float = TAU * break_speed * _time + phase
		var lift: float = (break_lift + break_bob * sin(w)) * _break
		var turn: float = deg_to_rad(break_turn) * _break * sin(w * 0.8 + 1.0)
		node.transform = Transform3D(Basis(axis, turn) * base.basis, base.origin + Vector3.UP * lift)
	if not _bases.is_empty():
		get_tree().call_group(PAINT_BAKE_GROUP, &"invalidate") # Moving props: no baked tiles.


func _reset_props() -> void:
	for prop: Variant in _bases.keys():
		if is_instance_valid(prop):
			(prop as Node3D).transform = _bases[prop]
	if not _bases.is_empty():
		get_tree().call_group(PAINT_BAKE_GROUP, &"invalidate") # The props are back in place.
	_bases.clear()
