# ==============================================================================
#  GRAPHICS SETTINGS  (prototype)
# ==============================================================================
#  TASK
#    The graphics and audio panel of the Settings screen
#    (scenes/ui/sub_uis/settings.tscn, the UI of T02). The player opens it from
#    the main menu or the pause menu. A change applies at once, so in the pause
#    the player sees the result behind the menu.
#    It also chooses a graphics preset for the computer (calibration, D62).
#    This runs when the game opens, also when the panel is not visible.
#
#  SETTINGS
#    - Preset: Potato, Low, Medium, High. A preset sets the render
#      resolution, the paint bake and the brush quality (see PRESETS).
#      No preset turns the paint bake on: it is experimental (D60). The
#      player can turn it on in the menu. "Maximum" (High without the bake)
#      was removed, because it is now the same as High.
#      "Custom" shows when the three values are not those of a preset.
#    - Window mode: windowed, maximized, full screen.
#    - Display resolution: the size of the window (windowed mode only).
#    - Render resolution: the height of the world image (D61).
#        "Same as display" : the world has the size of the window.
#        A fixed height    : the WorldView (group "world_view") draws the
#                            world smaller and scales it up. The UI is not in
#                            it, so it keeps its size and stays sharp. The
#                            painterly filter costs GPU time for each pixel,
#                            so this is the strongest setting.
#        A scene without a WorldView uses the old way: stretch mode viewport,
#        and the UI is in the small image (it looks larger and soft).
#    - FPS limit: 30, 60, 120, 144, no limit (Engine.max_fps). Default 60
#      (default_fps_limit). It is not part of a preset. V-Sync can also limit
#      the frame rate.
#    - Paint bake (experimental): yes / no, for all moods (the node in the
#      group "paint_bake"). Off in all presets.
#    - Brush quality: Medium, High (the node in the group "painterly_camera").
#      "Medium" is quality LOW of the shader and "High" is quality HIGH. The
#      menu does not use quality MEDIUM of the shader.
#
#  AUDIO
#    The same panel has four volume sliders (Master, Music, Ambience, SFX).
#    Each one is a volume_slider.gd and needs nothing from this script.
#
#  CALIBRATION  (the recommended preset, D62)
#    - When the game opens in the main menu (once in each session), the
#      calibration screen "Setting the recommended graphics preset" covers
#      the game for 2 seconds. The world still renders under it: only the
#      main menu view, the town from far away (D64), in the mood clear. The
#      moods cost about the same (12.0 to 12.7 ms in the menu), but a change
#      of mood fades two moods for a moment, so the calibration keeps one
#      mood.
#    - A game that does not open in the main menu (a debug build, D20) does
#      not calibrate then. It calibrates the first time the main menu shows
#      ("Back to Menu").
#    - It measures the GPU time of the world and the window (the median of
#      each frame, RenderingServer.viewport_get_measured_render_time_gpu),
#      0.8 s with High brushes and 0.8 s with Medium brushes, at the full
#      resolution. GPU time does not count the frame drops of the CPU (loads,
#      the first draw of a material), and the FPS limit does not hide it.
#    - It estimates the GPU time of each preset in the game view (the
#      heavier of the town square and the home): the menu time x
#      menu_to_game_high (or _medium), x the pixel share of the render
#      resolution. The
#      recommended preset is the best one that fits in gpu_budget of a frame
#      at target_fps. No preset fits: Potato.
#    - No GPU time (some browsers block the GPU timers): it uses the median
#      frame time, and a preset fits up to 1.1 frames (V-Sync).
#    - The game starts with start_preset (web_start_preset in a browser).
#      The calibration then applies the recommended preset, if auto_preset
#      is on. A change by the player turns auto_preset off, and the choice of
#      the player stays. "Reset to recommended" applies the recommended
#      preset and turns auto_preset on again.
#    - The menu turns "auto_quality" of the painterly camera off. Only the
#      menu changes the quality.
#
#  WEB BUILD  (only when the game runs in a browser)
#    - Display resolution: off. The browser owns the size of the game.
#    - Window mode: no "Maximized". Full screen is the full screen of the
#      browser.
#    - Paint bake: always "No". The bake reads images back from the GPU and
#      uses a texture array. That is not tested in a browser (D51).
#    - The start preset is web_start_preset.
#
#  HOW TO USE
#    It is in the Settings screen of ui.tscn. It needs no setup. The Settings
#    screen shows and hides it, and has the Back button.
#    "Simulate Web" gives the web rules on a desktop computer (for tests).
#    Use only one instance in a scene: two would both run the calibration.
#    "Calibrate On Start" off: no calibration (the start preset stays).
#
#  RULES
#    - It uses only built-in Window and Engine properties and the public
#      properties of the filter nodes and the WorldView. It finds them through
#      their groups.
#    - It reads GameManager.state only before the calibration (is it the
#      main menu?). It does not read a manager in _process().
#    - The settings are not saved (the prototype does not save, D25).
# ==============================================================================
extends Control
## The graphics and audio panel of the Settings screen, with presets and a calibration.

enum Preset { POTATO, LOW, MEDIUM, HIGH }
enum WindowMode { WINDOWED, MAXIMIZED, FULLSCREEN }

const PRESET_NAMES: Array[String] = ["Potato", "Low", "Medium", "High"]
# render: the image height (0 = the same as the display).
# brush: an index of BRUSH_QUALITIES.
const PRESETS: Array[Dictionary] = [
	{ "render": 720, "bake": false, "brush": 0 },
	{ "render": 900, "bake": false, "brush": 0 },
	{ "render": 0, "bake": false, "brush": 0 },
	{ "render": 0, "bake": false, "brush": 1 },
]
const CUSTOM: int = -1
const WINDOW_MODE_NAMES: Array[String] = ["Windowed", "Maximized", "Full screen"]
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]
# 0 = the same as the display.
const RENDER_HEIGHTS: Array[int] = [0, 1080, 900, 720]
const BRUSH_NAMES: Array[String] = ["Medium", "High"]
# The "quality" values of painterly_camera.gd (LOW and HIGH).
const BRUSH_QUALITIES: Array[int] = [0, 2]
# Engine.max_fps. 0 = no limit (V-Sync can still limit the frame rate).
const FPS_LIMITS: Array[int] = [30, 60, 120, 144, 0]
const FPS_INTERVAL: float = 0.5
const CALIBRATION_SCREEN: PackedScene = preload("res://scenes/ui/graphics_settings/calibration_screen.tscn")
# The calibration, in seconds from its start: wait, measure High brushes,
# change to Medium brushes, wait (the GPU timers are a few frames late),
# measure Medium brushes, end.
const CAL_HIGH_START: float = 0.3
const CAL_SWITCH: float = 1.1
const CAL_MEDIUM_START: float = 1.3
const CAL_END: float = 2.0
# The brush indexes (BRUSH_NAMES).
const BRUSH_MEDIUM: int = 0
const BRUSH_HIGH: int = 1

## The first preset on a desktop computer.
@export var start_preset: Preset = Preset.HIGH
## The first preset in a browser.
@export var web_start_preset: Preset = Preset.MEDIUM
## Apply the recommended preset of the calibration. A change by the player
## turns it off.
@export var auto_preset: bool = true
## Measure the computer when the game opens (the calibration screen).
@export var calibrate_on_start: bool = true
## The frame rate that the recommended preset must keep.
@export_range(30, 144) var target_fps: int = 60
## The part of a frame that the GPU can use for the world (the rest is for
## the UI, the CPU and safety).
@export_range(0.5, 1.0, 0.05) var gpu_budget: float = 0.9
## GPU time of the game view / GPU time of the main menu view (the town from
## far away), with High brushes. Measured on 2026-12-06 after the day-night
## light (GTX 1070 Ti, 1080p, clear, 07:00, the title cycle stopped): home
## 9.2 ms, town square 9.1 ms, menu 7.7 ms. Measure again when the look of
## the menu or of the game changes a lot.
@export_range(0.2, 2.0, 0.01) var menu_to_game_high: float = 1.2
## The same with Medium brushes: home 4.8 ms, town square 4.5 ms, menu 4.1 ms.
@export_range(0.2, 2.0, 0.01) var menu_to_game_medium: float = 1.16
## The first FPS limit (Engine.max_fps). 0 = no limit. Use a value of FPS_LIMITS.
@export var default_fps_limit: int = 60
## Use the rules of the web build on a desktop computer (for tests).
@export var simulate_web: bool = false

# Static: these stay when the main scene loads again (return to the main
# menu, D58). The first panel reads the project size and mode of the window.
# Later panels must not read them again: the render resolution changes them.
static var _base_size: Vector2i = Vector2i.ZERO
static var _base_mode: Window.ContentScaleMode
# The values of the last panel (empty before the first one is freed).
static var _kept: Dictionary = { }
# The calibration runs once in each session.
static var _calibrated: bool = false

var _is_web: bool = false
# The values that the game uses now.
var _preset: int = CUSTOM
var _render_height: int = 0
var _bake: bool = false
var _brush: int = 0
var _fps_limit: int = 60
var _recommended: int = Preset.HIGH
# Calibration.
var _calibrating: bool = false
var _cal_time: float = 0.0
var _cal_switched: bool = false
var _cal_screen: Node
var _cal_gpu: Array[Array] = [[], []]  # [Medium, High] GPU times (ms)
var _cal_frame: Array[Array] = [[], []]  # [Medium, High] frame times (ms)
var _cal_before: Dictionary = { }
# The label.
var _fps_time: float = 0.0
var _fps_frames: int = 0

@onready var _preset_option: OptionButton = %PresetOption
@onready var _mode_option: OptionButton = %ModeOption
@onready var _display_option: OptionButton = %DisplayOption
@onready var _render_option: OptionButton = %RenderOption
@onready var _bake_option: OptionButton = %BakeOption
@onready var _brush_option: OptionButton = %QualityOption
@onready var _fps_option: OptionButton = %FpsOption
@onready var _info_label: Label = %InfoLabel
@onready var _reset_button: Button = %ResetButton


func _ready() -> void:
	add_to_group(&"graphics_settings")
	_is_web = simulate_web or OS.has_feature("web")
	var window: Window = get_window()
	if _base_size == Vector2i.ZERO:
		_base_size = window.content_scale_size
		_base_mode = window.content_scale_mode
	_fill_options()
	_preset_option.item_selected.connect(_on_preset_selected)
	_mode_option.item_selected.connect(_on_mode_selected)
	_display_option.item_selected.connect(_on_display_selected)
	_render_option.item_selected.connect(_on_render_selected)
	_bake_option.item_selected.connect(_on_bake_selected)
	_brush_option.item_selected.connect(_on_brush_selected)
	_fps_option.item_selected.connect(_on_fps_selected)
	_reset_button.pressed.connect(_on_reset_pressed)
	visibility_changed.connect(_on_visibility_changed)
	_recommended = web_start_preset if _is_web else start_preset
	# The filter nodes can be later in the tree, so wait for them.
	_start.call_deferred()


func _start() -> void:
	var camera: Node = get_tree().get_first_node_in_group(&"painterly_camera")
	if camera != null:
		camera.set(&"auto_quality", false)
	_apply_fps(_kept.get("fps", default_fps_limit) as int)
	if _kept.is_empty():
		_apply_preset(_recommended)
	else:
		# The main scene was loaded again: keep the choices of the player.
		auto_preset = _kept["auto_preset"]
		_recommended = _kept["recommended"]
		_apply_render(_kept["render"])
		_apply_bake(_kept["bake"])
		_apply_brush(_kept["brush"])
		_find_preset()
	# Only the main menu view is measured (the town from far away, D64).
	if calibrate_on_start and not _calibrated and GameManager.state == GameManager.State.MAIN_MENU:
		_start_calibration()


func _exit_tree() -> void:
	_kept = {
		"auto_preset": auto_preset,
		"recommended": _recommended,
		"render": _render_height,
		"bake": _bake,
		"brush": _brush,
		"fps": _fps_limit,
	}


func _process(delta: float) -> void:
	if _calibrating:
		_step_calibration(delta)
	if not is_visible_in_tree():
		return
	_fps_time += delta
	_fps_frames += 1
	if _fps_time >= FPS_INTERVAL:
		_show_info(_fps_frames / _fps_time)
		_fps_time = 0.0
		_fps_frames = 0


func _fill_options() -> void:
	_preset_option.clear()
	for preset_name: String in PRESET_NAMES:
		_preset_option.add_item(preset_name)
	_preset_option.add_item("Custom")
	_preset_option.set_item_disabled(PRESET_NAMES.size(), true)
	_mode_option.clear()
	for mode_name: String in WINDOW_MODE_NAMES:
		_mode_option.add_item(mode_name)
	_display_option.clear()
	for size: Vector2i in WINDOW_SIZES:
		_display_option.add_item("%d x %d" % [size.x, size.y])
	_render_option.clear()
	for height: int in RENDER_HEIGHTS:
		if height == 0:
			_render_option.add_item("Same as display")
		else:
			_render_option.add_item("%dp" % height)
	_bake_option.clear()
	_bake_option.add_item("Yes")
	_bake_option.add_item("No")
	_brush_option.clear()
	for brush_name: String in BRUSH_NAMES:
		_brush_option.add_item(brush_name)
	_fps_option.clear()
	for limit: int in FPS_LIMITS:
		_fps_option.add_item("No limit" if limit == 0 else "%d" % limit)
	if _is_web:
		_mode_option.set_item_disabled(WindowMode.MAXIMIZED, true)
		_display_option.disabled = true
		_display_option.tooltip_text = "The browser sets the size of the game."
		_bake_option.disabled = true
		_bake_option.tooltip_text = "The paint bake is off in the browser."


# --- Show and hide ---------------------------------------------------------------

# The Settings screen opened (this signal also comes when a parent shows).
func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		return
	_show_values()
	_fps_time = 0.0
	_fps_frames = 0
	_preset_option.grab_focus()


# Puts the values that the game uses now in the controls.
func _show_values() -> void:
	var window: Window = get_window()
	var mode: int = WindowMode.WINDOWED
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		mode = WindowMode.FULLSCREEN
	elif window.mode == Window.MODE_MAXIMIZED:
		mode = WindowMode.MAXIMIZED
	_mode_option.select(mode)
	_display_option.select(WINDOW_SIZES.find(window.size))
	_display_option.disabled = _is_web or mode != WindowMode.WINDOWED
	_preset_option.select(PRESET_NAMES.size() if _preset == CUSTOM else _preset)
	_render_option.select(maxi(RENDER_HEIGHTS.find(_render_height), 0))
	_bake_option.select(0 if _bake else 1)
	_brush_option.select(_brush)
	_fps_option.select(FPS_LIMITS.find(_fps_limit))


func _show_info(fps: float) -> void:
	# Stretch mode viewport: the visible rectangle is the image. Other modes:
	# the image has the size of the window.
	var window: Window = get_window()
	var image_size: Vector2i = window.size
	var world_view: Node = get_tree().get_first_node_in_group(&"world_view")
	if world_view != null:
		image_size = world_view.call(&"get_image_size")
	elif window.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:
		image_size = Vector2i(get_viewport().get_visible_rect().size)
	_info_label.text = "%d FPS  -  image %d x %d\nAuto preset: %s  -  recommended: %s" % [
		roundi(fps), image_size.x, image_size.y,
		"on" if auto_preset else "off", PRESET_NAMES[_recommended]]


# --- The player changes a value ------------------------------------------------------

func _on_preset_selected(index: int) -> void:
	if index >= PRESET_NAMES.size():
		return
	auto_preset = false
	_apply_preset(index)
	_show_values()


func _on_mode_selected(index: int) -> void:
	var window: Window = get_window()
	match index:
		WindowMode.FULLSCREEN:
			window.mode = Window.MODE_FULLSCREEN
		WindowMode.MAXIMIZED:
			window.mode = Window.MODE_MAXIMIZED
		_:
			window.mode = Window.MODE_WINDOWED
	_display_option.disabled = _is_web or index != WindowMode.WINDOWED


func _on_display_selected(index: int) -> void:
	var window: Window = get_window()
	if _is_web or window.mode != Window.MODE_WINDOWED:
		return
	window.size = WINDOW_SIZES[index]
	window.move_to_center()


func _on_render_selected(index: int) -> void:
	auto_preset = false
	_apply_render(RENDER_HEIGHTS[index])
	_find_preset()
	_show_values()


func _on_bake_selected(index: int) -> void:
	auto_preset = false
	_apply_bake(index == 0)
	_find_preset()
	_show_values()


func _on_brush_selected(index: int) -> void:
	auto_preset = false
	_apply_brush(index)
	_find_preset()
	_show_values()


# The FPS limit is not part of a preset, so it does not turn auto_preset off.
func _on_fps_selected(index: int) -> void:
	_apply_fps(FPS_LIMITS[index])
	_show_values()


func _on_reset_pressed() -> void:
	auto_preset = true
	_apply_preset(_recommended)
	_show_values()


# --- Apply -----------------------------------------------------------------------

func _apply_preset(index: int) -> void:
	var values: Dictionary = PRESETS[index]
	_apply_render(values["render"] as int)
	_apply_bake(values["bake"] as bool)
	_apply_brush(values["brush"] as int)
	_find_preset()


# Finds the preset that has the values of the game now.
func _find_preset() -> void:
	_preset = CUSTOM
	for index: int in PRESETS.size():
		var values: Dictionary = PRESETS[index]
		# In a browser the bake is always off, so the bake value is not compared.
		var same_bake: bool = _is_web or (values["bake"] as bool) == _bake
		if (values["render"] as int) == _render_height and same_bake and (values["brush"] as int) == _brush:
			_preset = index
			return


func _apply_render(height: int) -> void:
	_render_height = height
	var window: Window = get_window()
	var world_view: Node = get_tree().get_first_node_in_group(&"world_view")
	if world_view != null:
		# Only the world gets smaller. The UI keeps the size of the window.
		window.content_scale_mode = _base_mode
		window.content_scale_size = _base_size
		world_view.set(&"render_height", height)
		return
	# Old way, for a scene without a WorldView: the window stretches an image
	# of this height, and the UI is in the same image (see the banner).
	if height == 0:
		window.content_scale_mode = _base_mode
		window.content_scale_size = _base_size
		return
	var aspect: float = float(_base_size.x) / float(_base_size.y)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = Vector2i(roundi(height * aspect), height)


func _apply_fps(limit: int) -> void:
	if not limit in FPS_LIMITS:
		limit = 60
	_fps_limit = limit
	Engine.max_fps = limit


func _apply_bake(on: bool) -> void:
	_bake = on and not _is_web
	var bake: Node = get_tree().get_first_node_in_group(&"paint_bake")
	if bake != null:
		bake.set(&"enabled", _bake)


func _apply_brush(index: int) -> void:
	_brush = index
	var camera: Node = get_tree().get_first_node_in_group(&"painterly_camera")
	if camera != null:
		camera.set(&"quality", BRUSH_QUALITIES[index])


# --- Calibration (D62) -------------------------------------------------------------

func _start_calibration() -> void:
	_calibrating = true
	_cal_time = 0.0
	_cal_switched = false
	for list: Array in _cal_gpu + _cal_frame:
		list.clear()
	_cal_before = { "render": _render_height, "brush": _brush }
	_cal_screen = CALIBRATION_SCREEN.instantiate()
	get_tree().root.add_child(_cal_screen)
	# One mood for the whole measurement: a change of mood fades two moods.
	get_tree().call_group(&"mood_preview", &"preview_mood", "clear")
	_apply_render(0)
	_apply_brush(BRUSH_HIGH)
	Engine.max_fps = 0
	for rid: RID in _measured_viewports():
		RenderingServer.viewport_set_measure_render_time(rid, true)


func _step_calibration(delta: float) -> void:
	_cal_time += delta
	if _cal_time >= CAL_END:
		_finish_calibration()
		return
	if _cal_time >= CAL_SWITCH and not _cal_switched:
		_cal_switched = true
		_apply_brush(BRUSH_MEDIUM)
	var brush: int = -1
	if _cal_time >= CAL_HIGH_START and _cal_time < CAL_SWITCH:
		brush = BRUSH_HIGH
	elif _cal_time >= CAL_MEDIUM_START:
		brush = BRUSH_MEDIUM
	if brush < 0:
		return
	var gpu: float = 0.0
	for rid: RID in _measured_viewports():
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	_cal_gpu[brush].append(gpu)
	_cal_frame[brush].append(delta * 1000.0)


func _finish_calibration() -> void:
	_calibrating = false
	_calibrated = true
	for rid: RID in _measured_viewports():
		RenderingServer.viewport_set_measure_render_time(rid, false)
	var medium: float = _median(_cal_gpu[BRUSH_MEDIUM])
	var high: float = _median(_cal_gpu[BRUSH_HIGH])
	var budget: float = 1000.0 / target_fps * gpu_budget
	var source: String = "GPU time"
	if medium <= 0.0 or high <= 0.0:
		# No GPU timers: the frame time. V-Sync holds it at one frame or more.
		medium = _median(_cal_frame[BRUSH_MEDIUM])
		high = _median(_cal_frame[BRUSH_HIGH])
		budget = 1000.0 / target_fps * 1.1
		source = "frame time"
	var image: Vector2i = _world_image_size()
	print("GraphicsSettings: %s of the main menu view at %d x %d: High %.1f ms, Medium %.1f ms." % [
		source, image.x, image.y, high, medium])
	# The time in the game view.
	high *= menu_to_game_high
	medium *= menu_to_game_medium
	_recommended = Preset.POTATO
	for index: int in range(PRESETS.size() - 1, -1, -1):
		if _estimate(index, medium, high, image) <= budget:
			_recommended = index
			break
	print("GraphicsSettings: game view estimate: High %.1f ms, Medium %.1f ms, budget %.1f ms. Recommended preset: %s." % [
		high, medium, budget, PRESET_NAMES[_recommended]])
	_apply_fps(_fps_limit)
	if auto_preset:
		_apply_preset(_recommended)
	else:
		# The player (or a test tool) chose the values: give them back.
		_apply_render(_cal_before["render"] as int)
		_apply_brush(_cal_before["brush"] as int)
		_find_preset()
	if is_instance_valid(_cal_screen):
		_cal_screen.call(&"close")
	if is_visible_in_tree():
		_show_values()


# The estimated GPU time (ms) of a preset in the game view. medium and high
# are the game view times at the full image.
func _estimate(index: int, medium: float, high: float, image: Vector2i) -> float:
	var values: Dictionary = PRESETS[index]
	var ms: float = high if (values["brush"] as int) == BRUSH_HIGH else medium
	var height: int = values["render"] as int
	var pixels: float = 1.0
	if height > 0 and height < image.y:
		pixels = pow(float(height) / float(image.y), 2.0)
	return ms * pixels


# The viewports that draw each frame: the window, and the world (WorldView).
func _measured_viewports() -> Array[RID]:
	var rids: Array[RID] = [get_tree().root.get_viewport_rid()]
	var world_view: Node = get_tree().get_first_node_in_group(&"world_view")
	if world_view != null:
		var rid: RID = world_view.call(&"get_world_rid")
		if rid.is_valid():
			rids.append(rid)
	return rids


func _world_image_size() -> Vector2i:
	var world_view: Node = get_tree().get_first_node_in_group(&"world_view")
	if world_view != null:
		return world_view.call(&"get_image_size")
	return get_window().size


func _median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array = values.duplicate()
	sorted.sort()
	return sorted[floori(sorted.size() / 2.0)]
