# ==============================================================================
#  GRAPHICS SETTINGS  (prototype)
# ==============================================================================
#  TASK
#    A small menu that shows while the game is paused. The player changes the
#    graphics settings, and the image behind the menu changes at once.
#
#  SETTINGS
#    - Display resolution: the size of the game window, or full screen.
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
#    - Paint bake: on / off, for all moods (the node in the group
#      "paint_bake").
#    - Brush quality: low, medium, high (the node in the group
#      "painterly_camera"). A choice here turns "auto quality" off.
#
#  HOW TO USE
#    Add graphics_settings.tscn to the main scene. It needs no setup.
#
#  RULES
#    - It uses only built-in Window properties and the public properties of
#      the two filter nodes. It finds them through their groups.
#    - It listens to GameManager.state_changed. It does not read a manager in
#      _process().
#    - The settings are not saved (the prototype does not save, D25).
#    - In a web build the browser owns the window, so "Display resolution"
#      is off there.
# ==============================================================================
extends CanvasLayer
## A graphics menu for the pause state. The changes apply at once.

# 0 = the same as the display.
const RENDER_HEIGHTS: Array[int] = [0, 1080, 900, 720]
# Vector2i.ZERO = full screen.
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i.ZERO,
]
const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High"]
const FPS_INTERVAL: float = 0.5

var _base_size: Vector2i
var _base_mode: Window.ContentScaleMode
var _fps_time: float = 0.0
var _fps_frames: int = 0

@onready var _display_option: OptionButton = %DisplayOption
@onready var _render_option: OptionButton = %RenderOption
@onready var _bake_check: CheckButton = %BakeCheck
@onready var _quality_option: OptionButton = %QualityOption
@onready var _info_label: Label = %InfoLabel
@onready var _resume_button: Button = %ResumeButton


func _ready() -> void:
	visible = false
	var window: Window = get_window()
	_base_size = window.content_scale_size
	_base_mode = window.content_scale_mode
	_fill_options()
	_display_option.item_selected.connect(_on_display_selected)
	_render_option.item_selected.connect(_on_render_selected)
	_bake_check.toggled.connect(_on_bake_toggled)
	_quality_option.item_selected.connect(_on_quality_selected)
	_resume_button.pressed.connect(_on_resume_pressed)
	GameManager.state_changed.connect(_on_state_changed)
	_on_state_changed(GameManager.state, GameManager.state)


func _process(delta: float) -> void:
	if not visible:
		return
	_fps_time += delta
	_fps_frames += 1
	if _fps_time >= FPS_INTERVAL:
		_show_info(_fps_frames / _fps_time)
		_fps_time = 0.0
		_fps_frames = 0


func _fill_options() -> void:
	_display_option.clear()
	for size: Vector2i in WINDOW_SIZES:
		if size == Vector2i.ZERO:
			_display_option.add_item("Full screen")
		else:
			_display_option.add_item("%d x %d" % [size.x, size.y])
	_render_option.clear()
	for height: int in RENDER_HEIGHTS:
		if height == 0:
			_render_option.add_item("Same as display")
		else:
			_render_option.add_item("%dp" % height)
	_quality_option.clear()
	for quality_name: String in QUALITY_NAMES:
		_quality_option.add_item(quality_name)
	if OS.has_feature("web"):
		_display_option.disabled = true
		_display_option.tooltip_text = "The browser sets the size of the game."


# --- Show and hide ---------------------------------------------------------------

func _on_state_changed(new_state: int, _old_state: int) -> void:
	visible = new_state == GameManager.State.PAUSED
	if visible:
		_read_values()
		_fps_time = 0.0
		_fps_frames = 0
		_resume_button.grab_focus()


# Shows the values that the game uses now.
func _read_values() -> void:
	var window: Window = get_window()
	var display_index: int = -1
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		display_index = WINDOW_SIZES.find(Vector2i.ZERO)
	else:
		display_index = WINDOW_SIZES.find(window.size)
	_display_option.select(display_index)
	var render_index: int = 0
	if window.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:
		render_index = maxi(RENDER_HEIGHTS.find(window.content_scale_size.y), 0)
	_render_option.select(render_index)
	var bake: Node = get_tree().get_first_node_in_group(&"paint_bake")
	_bake_check.disabled = bake == null
	if bake != null:
		_bake_check.set_pressed_no_signal(bake.get(&"enabled") as bool)
	var camera: Node = get_tree().get_first_node_in_group(&"painterly_camera")
	_quality_option.disabled = camera == null
	if camera != null:
		_quality_option.select(camera.get(&"quality") as int)


func _show_info(fps: float) -> void:
	# Stretch mode viewport: the visible rectangle is the image. Other modes:
	# the image has the size of the window.
	var window: Window = get_window()
	var image_size: Vector2i = window.size
	if window.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT:
		image_size = Vector2i(get_viewport().get_visible_rect().size)
	_info_label.text = "%d FPS  -  image %d x %d" % [roundi(fps), image_size.x, image_size.y]


# --- Apply -----------------------------------------------------------------------

func _on_display_selected(index: int) -> void:
	var window: Window = get_window()
	var size: Vector2i = WINDOW_SIZES[index]
	if size == Vector2i.ZERO:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	window.size = size
	window.move_to_center()


func _on_render_selected(index: int) -> void:
	var window: Window = get_window()
	var height: int = RENDER_HEIGHTS[index]
	if height == 0:
		window.content_scale_mode = _base_mode
		window.content_scale_size = _base_size
		return
	# The window stretches an image of this height. The UI is in the same
	# image, so it looks larger at a lower height (see the banner).
	var aspect: float = float(_base_size.x) / float(_base_size.y)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = Vector2i(roundi(height * aspect), height)


func _on_bake_toggled(pressed: bool) -> void:
	var bake: Node = get_tree().get_first_node_in_group(&"paint_bake")
	if bake != null:
		bake.set(&"enabled", pressed)


func _on_quality_selected(index: int) -> void:
	var camera: Node = get_tree().get_first_node_in_group(&"painterly_camera")
	if camera == null:
		return
	# Auto quality only goes down. Off, so the choice of the player stays.
	camera.set(&"auto_quality", false)
	camera.set(&"quality", index)


func _on_resume_pressed() -> void:
	GameManager.toggle_pause()
