# ==============================================================================
#  GRAPHICS SETTINGS  (prototype)
# ==============================================================================
#  TASK
#    The graphics and audio panel of the Settings screen
#    (scenes/ui/sub_uis/settings.tscn, the UI of T02). The player opens it from
#    the main menu or the pause menu. A change applies at once, so in the pause
#    the player sees the result behind the menu.
#    It also chooses a graphics preset for the computer (auto preset). This
#    runs all the time, also when the panel is not visible.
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
#    - Render resolution: the height of the image that the game draws.
#        "Same as display" : stretch mode canvas_items (the project default).
#        A fixed height    : stretch mode viewport. The game draws a smaller
#                            image and the window stretches it. The painterly
#                            filter costs GPU time for each pixel, so this is
#                            the strongest setting.
#                            Limit: the UI is in the same image. At a lower
#                            height it is less sharp and it looks larger
#                            (1.5x at 720p). A sharp UI needs the world in a
#                            SubViewport (the WorldView test in
#                            scenes/test/render_scale/).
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
#  AUTO PRESET
#    - The game starts with start_preset. While the player explores, the menu
#      measures the frame rate. Below min_fps, it goes down one preset.
#      It never goes up. The last preset that it chose is the recommended
#      preset of this computer.
#    - A change by the player turns the auto preset off. Then the choice of
#      the player stays.
#    - The button "Reset to recommended" applies the recommended preset and
#      turns the auto preset on again.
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
#    Use only one instance in a scene: two would both run the auto preset.
#
#  RULES
#    - It uses only built-in Window properties and the public properties of
#      the two filter nodes. It finds them through their groups.
#    - It listens to GameManager.state_changed. It does not read a manager in
#      _process().
#    - The settings are not saved (the prototype does not save, D25).
# ==============================================================================
extends Control
## The graphics and audio panel of the Settings screen, with presets and an auto preset.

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
const FPS_INTERVAL: float = 0.5
# Auto preset.
const WARMUP_TIME: float = 4.0
const MEASURE_TIME: float = 2.0
# The wait after a change (the paint bake fills its cache again).
const SETTLE_TIME: float = 3.0
# A longer frame is not counted (a hidden browser tab, a level that loads).
const MAX_FRAME_TIME: float = 0.25

## The first preset on a desktop computer.
@export var start_preset: Preset = Preset.HIGH
## The first preset in a browser.
@export var web_start_preset: Preset = Preset.MEDIUM
## Go down one preset when the game is slower than min_fps.
@export var auto_preset: bool = true
## Below this frame rate, the auto preset goes down one step.
@export_range(20, 144) var min_fps: int = 56
## Use the rules of the web build on a desktop computer (for tests).
@export var simulate_web: bool = false

# Static: these stay when the main scene loads again (return to the main
# menu, D58). The first panel reads the project size and mode of the window.
# Later panels must not read them again: the render resolution changes them.
static var _base_size: Vector2i = Vector2i.ZERO
static var _base_mode: Window.ContentScaleMode
# The values of the last panel (empty before the first one is freed).
static var _kept: Dictionary = { }

var _is_web: bool = false
# The values that the game uses now.
var _preset: int = CUSTOM
var _render_height: int = 0
var _bake: bool = false
var _brush: int = 0
var _recommended: int = Preset.HIGH
# Auto preset.
var _exploring: bool = false
var _settle: float = WARMUP_TIME
var _measure_time: float = 0.0
var _measure_frames: int = 0
# The label.
var _fps_time: float = 0.0
var _fps_frames: int = 0

@onready var _preset_option: OptionButton = %PresetOption
@onready var _mode_option: OptionButton = %ModeOption
@onready var _display_option: OptionButton = %DisplayOption
@onready var _render_option: OptionButton = %RenderOption
@onready var _bake_option: OptionButton = %BakeOption
@onready var _brush_option: OptionButton = %QualityOption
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
	_reset_button.pressed.connect(_on_reset_pressed)
	visibility_changed.connect(_on_visibility_changed)
	GameManager.state_changed.connect(_on_state_changed)
	_recommended = web_start_preset if _is_web else start_preset
	# The filter nodes can be later in the tree, so wait for them.
	_start.call_deferred()


func _start() -> void:
	var camera: Node = get_tree().get_first_node_in_group(&"painterly_camera")
	if camera != null:
		camera.set(&"auto_quality", false)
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
	_on_state_changed(GameManager.state, GameManager.state)


func _exit_tree() -> void:
	_kept = {
		"auto_preset": auto_preset,
		"recommended": _recommended,
		"render": _render_height,
		"bake": _bake,
		"brush": _brush,
	}


func _process(delta: float) -> void:
	if auto_preset and _exploring:
		_measure(delta)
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
	if _is_web:
		_mode_option.set_item_disabled(WindowMode.MAXIMIZED, true)
		_display_option.disabled = true
		_display_option.tooltip_text = "The browser sets the size of the game."
		_bake_option.disabled = true
		_bake_option.tooltip_text = "The paint bake is off in the browser."


# --- Show and hide ---------------------------------------------------------------

func _on_state_changed(new_state: int, _old_state: int) -> void:
	_exploring = new_state == GameManager.State.EXPLORATION
	_measure_time = 0.0
	_measure_frames = 0
	_settle = maxf(_settle, 1.0)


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


func _show_info(fps: float) -> void:
	# Stretch mode viewport: the visible rectangle is the image. Other modes:
	# the image has the size of the window.
	var window: Window = get_window()
	var image_size: Vector2i = window.size
	if window.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:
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


func _on_reset_pressed() -> void:
	auto_preset = true
	_settle = SETTLE_TIME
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
	if height == 0:
		window.content_scale_mode = _base_mode
		window.content_scale_size = _base_size
		return
	# The window stretches an image of this height. The UI is in the same
	# image, so it looks larger at a lower height (see the banner).
	var aspect: float = float(_base_size.x) / float(_base_size.y)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = Vector2i(roundi(height * aspect), height)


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


# --- Auto preset -----------------------------------------------------------------

func _measure(delta: float) -> void:
	if delta > MAX_FRAME_TIME:
		return
	if _settle > 0.0:
		_settle -= delta
		return
	_measure_time += delta
	_measure_frames += 1
	if _measure_time < MEASURE_TIME:
		return
	var fps: float = _measure_frames / _measure_time
	_measure_time = 0.0
	_measure_frames = 0
	if fps >= min_fps:
		return
	# A custom mix counts as the recommended preset.
	var current: int = _recommended if _preset == CUSTOM else _preset
	if current <= Preset.POTATO:
		return
	_recommended = current - 1
	_apply_preset(_recommended)
	_settle = SETTLE_TIME
	print("GraphicsSettings: %.0f FPS, the preset is now %s." % [fps, PRESET_NAMES[_recommended]])
