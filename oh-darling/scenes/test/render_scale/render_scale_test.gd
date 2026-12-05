# ==============================================================================
#  RENDER SCALE TEST  (test tool: the world at a lower resolution)
# ==============================================================================
#  TASK
#    Show town v3 in a WorldView (world_view.gd): the world is drawn at a
#    height of 1080, 900 or 720 pixels and scaled up to the window. The UI
#    (this label, the debug panel, the dialogue balloon) stays at the full
#    resolution. Auto quality chooses the height by the frame rate.
#
#  HOW TO USE
#    Open render_scale_test.tscn and press F6 (Run Current Scene).
#      1 / 2 / 3 : height 1080 / 900 / 720 (auto quality goes off)
#      A         : auto quality on
#      B         : start the benchmark (it prints lines with "RS")
#      F9        : paint bake on / off (from paint_bake.gd)
#    Command line, after "--":
#      --bench    start the benchmark at once, then quit
#      --autotest run auto quality for 20 seconds, print the result, then quit
#      --live     turn the paint bake off (the slow case)
#      --shots=<folder>  save one image for each height in the benchmark
#
#  RULES
#    - It is a test tool. No game scene uses it.
#    - It makes its nodes in code. It changes nothing in town_v3.
# ==============================================================================
extends Node
## Shows town v3 in a WorldView with auto quality (test tool).

const TOWN: PackedScene = preload("res://scenes/test/town_v3/town_v3.tscn")
const MEASURE_TIME: float = 4.0

var _view: WorldView
var _label: Label
var _bake: Node
var _busy: bool = false
var _shots_folder: String = ""


func _ready() -> void:
	_view = WorldView.new()
	_view.world_scene = TOWN
	add_child(_view)
	_bake = _view.get_world_viewport().find_child("PaintBake", true, false)

	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24.0, 1000.0)
	_label.add_theme_font_size_override("font_size", 28)
	layer.add_child(_label)

	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--shots="):
			_shots_folder = arg.trim_prefix("--shots=")
	if "--live" in args and _bake != null:
		_bake.set("enabled", false)
	if "--bench" in args or "--autotest" in args:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	if "--bench" in args:
		_run_bench.call_deferred(true)
	elif "--autotest" in args:
		_run_auto_test.call_deferred()


func _process(_delta: float) -> void:
	var world: Vector2i = _view.get_world_viewport().size
	_label.text = "World %d x %d   window %d x %d   %d FPS   auto quality %s   (1 / 2 / 3: height, A: auto, B: benchmark)" % [
			world.x, world.y, get_window().size.x, get_window().size.y,
			Engine.get_frames_per_second(), "on" if _view.auto_quality else "off"]


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _busy:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			_view.auto_quality = false
			_view.set_level(key.physical_keycode - KEY_1)
		KEY_A:
			_view.auto_quality = true
		KEY_B:
			_run_bench(false)


# --- Tests ----------------------------------------------------------------------

func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_usec() + int(seconds * 1.0e6)
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame


func _hide_debug_panel() -> void:
	var debug_panel: Node = get_node_or_null("/root/DebugPanel")
	if debug_panel != null:
		debug_panel.set("visible", false)


# Auto quality for 20 seconds. Prints the height at the end.
func _run_auto_test() -> void:
	_busy = true
	_hide_debug_panel()
	print("RS auto test: window %s, mood %s, bake %s" % [
			str(get_window().size), EmotionManager.get_mood(), str(_bake.get("enabled"))])
	await _wait(20.0)
	print("RS auto test result: world height %d, %d FPS" % [_view.get_height(), Engine.get_frames_per_second()])
	get_tree().quit()


func _measure(label: String) -> void:
	await _wait(1.0)
	var frames: Array[float] = []
	var last: int = Time.get_ticks_usec()
	var end: int = last + int(MEASURE_TIME * 1.0e6)
	while last < end:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
	frames.sort()
	var count: int = frames.size()
	var sum: float = 0.0
	for frame: float in frames:
		sum += frame
	var world: Vector2i = _view.get_world_viewport().size
	@warning_ignore("integer_division")
	print("RS %-22s world %4d x %4d  mean %6.2f  median %6.2f  p99 %6.2f  max %6.2f  frames %d" % [
			label, world.x, world.y, sum / count, frames[count / 2],
			frames[mini(count - 1, int(count * 0.99))], frames[count - 1], count])


func _run_bench(quit_after: bool) -> void:
	if _busy or _bake == null:
		return
	_busy = true
	_view.auto_quality = false
	_hide_debug_panel()
	await _wait(3.0)
	print("RS start: window %s, mood %s" % [str(get_window().size), EmotionManager.get_mood()])
	for level: int in _view.heights.size():
		_view.set_level(level)
		_bake.set("enabled", true)
		await _wait(6.0)  # The bake fills its cache.
		await _measure("height %d, bake on" % _view.get_height())
		if _shots_folder != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/world_%d.png" % [_shots_folder, _view.get_height()])
		_bake.set("enabled", false)
		await _measure("height %d, bake off" % _view.get_height())
	_bake.set("enabled", true)
	print("RS done")
	_busy = false
	if quit_after:
		get_tree().quit()
