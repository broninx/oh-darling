# ==============================================================================
#  WORLD VIEW  (test: the world at a lower resolution, with auto quality)
# ==============================================================================
#  TASK
#    Draw the world (3D, painted backdrop, painterly filter, FXAA) in a
#    SubViewport, and scale the image up to the window. The UI is not in it,
#    so the UI stays sharp.
#    Auto quality chooses the height of the world: 1080, 900 or 720 pixels
#    ("heights"). The goal is a stable frame rate above "target_fps".
#
#  WHY IT WORKS
#    Almost all the frame time is GPU work for each pixel. So the frame time
#    goes down with the number of pixels of the world.
#
#  AUTO QUALITY (quick rules)
#    - It measures the median frame time for 1 second (after a warm-up of
#      3 seconds). The median ignores single slow frames (a tile bake).
#    - Too slow (below target_fps x down_margin): it goes down at once. It
#      estimates the frame rate of each lower height from the pixel count,
#      and takes the first height that is fast enough. So one step is enough.
#    - Fast for 8 seconds, and the estimate for the next height up is above
#      target_fps x up_margin: it goes up one height.
#    - A frame longer than 0.25 s is not counted (the browser tab was hidden,
#      or the game loaded something).
#    - A height that is larger than the window is the window height.
#
#  SIGNALS
#    - height_changed(height): the height of the world changed (pixels).
#
#  HOW TO USE
#    Add a WorldView node to a scene and set "World Scene" to the level.
#    Put the UI outside it (a CanvasLayer in the same scene, or an autoload).
#    Manual mode: turn "Auto Quality" off and call set_level().
#
#  RULES
#    - It does not use get_parent(). It makes its SubViewport as a child.
#    - It changes nothing in the world scene.
# ==============================================================================
class_name WorldView
extends SubViewportContainer
## Draws a world scene in a SubViewport and chooses its resolution by the frame rate.

signal height_changed(height: int)

const WARMUP_TIME: float = 3.0
const MEASURE_TIME: float = 1.0
# The wait after a change of the height (the paint bake fills its cache again).
const SETTLE_TIME: float = 1.5
const UP_WAIT_TIME: float = 8.0
const MAX_FRAME_TIME: float = 0.25

## The scene of the world (a level).
@export var world_scene: PackedScene
## Choose the height of the world by the frame rate.
@export var auto_quality: bool = true
## The heights of the world in pixels, from the best to the fastest.
@export var heights: PackedInt32Array = PackedInt32Array([1080, 900, 720])
## The frame rate that the game must keep.
@export_range(20, 60) var target_fps: int = 30
## Below target_fps x this, the height goes down.
@export_range(1.0, 1.5, 0.05) var down_margin: float = 1.1
## The height goes up only if the estimate for the next height is above target_fps x this.
@export_range(1.0, 2.0, 0.05) var up_margin: float = 1.4

var _viewport: SubViewport
var _level: int = 0
var _frames: Array[float] = []
var _time: float = 0.0
var _warmup: float = WARMUP_TIME
var _good_time: float = 0.0
var _last_usec: int = 0


func _ready() -> void:
	stretch = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_viewport = SubViewport.new()
	_viewport.name = "World"
	_viewport.physics_object_picking = true
	_viewport.audio_listener_enable_3d = true
	_viewport.msaa_3d = get_viewport().msaa_3d
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	if world_scene != null:
		_viewport.add_child(world_scene.instantiate())
	get_tree().root.size_changed.connect(_apply)
	_apply()
	_last_usec = Time.get_ticks_usec()


## The SubViewport of the world.
func get_world_viewport() -> SubViewport:
	return _viewport


## The index of the height in "heights" (0 = the best).
func get_level() -> int:
	return _level


## The height of the world now, in pixels.
func get_height() -> int:
	return _viewport.size.y


## Sets the height by hand (an index of "heights").
func set_level(level: int) -> void:
	level = clampi(level, 0, heights.size() - 1)
	if level == _level:
		return
	_level = level
	_apply()
	_reset_measure(SETTLE_TIME)
	_good_time = 0.0


# The size of the world for a level: the window, scaled down to the height.
func _world_size(level: int) -> Vector2i:
	var window: Vector2 = Vector2(get_window().size)
	var factor: float = minf(1.0, heights[level] / maxf(window.y, 1.0))
	return Vector2i((window * factor).round()).maxi(16)


func _pixels(level: int) -> float:
	var world: Vector2i = _world_size(level)
	return float(world.x * world.y)


# The SubViewport gets the size of the level. The container is scaled up,
# so the image fills the window.
func _apply() -> void:
	if heights.is_empty():
		return
	var world: Vector2i = _world_size(_level)
	var changed: bool = world.y != _viewport.size.y
	_viewport.size = world
	size = Vector2(world)
	scale = get_viewport().get_visible_rect().size / Vector2(world)
	if changed:
		height_changed.emit(world.y)


func _reset_measure(wait: float) -> void:
	_frames.clear()
	_time = 0.0
	_warmup = maxf(_warmup, wait)


# --- Auto quality -----------------------------------------------------------------

func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var frame: float = (now - _last_usec) / 1.0e6
	_last_usec = now
	if not auto_quality or heights.size() < 2:
		return
	if frame > MAX_FRAME_TIME:
		# The tab was hidden, or the game loaded something.
		_reset_measure(0.5)
		return
	if _warmup > 0.0:
		_warmup -= frame
		return
	_frames.append(frame)
	_time += frame
	if _time < MEASURE_TIME:
		return
	_frames.sort()
	@warning_ignore("integer_division")
	var fps: float = 1.0 / maxf(_frames[_frames.size() / 2], 1.0e-4)
	var measured: float = _time
	_reset_measure(0.0)

	var low: float = target_fps * down_margin
	if fps < low:
		_good_time = 0.0
		# The first lower height that is fast enough (estimate), or the last.
		var next: int = _level
		for level: int in range(_level + 1, heights.size()):
			if _pixels(level) >= _pixels(next):
				continue  # The same size (a small window).
			next = level
			if fps * _pixels(_level) / _pixels(level) >= low:
				break
		if next != _level:
			_change(next, fps)
	elif _level > 0 and fps * _pixels(_level) / _pixels(_level - 1) >= target_fps * up_margin:
		_good_time += measured
		if _good_time >= UP_WAIT_TIME:
			_good_time = 0.0
			_change(_level - 1, fps)
	else:
		_good_time = 0.0


func _change(level: int, fps: float) -> void:
	_level = level
	_apply()
	_reset_measure(SETTLE_TIME)
	print("WorldView: %.0f FPS, the world height is now %d." % [fps, _viewport.size.y])
