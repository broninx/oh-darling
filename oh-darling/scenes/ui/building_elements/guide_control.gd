extends Control

@export var fade_duration: float = 0.25
var _is_visible: bool = true
var _fade_tween: Tween

# Configures the guide to start visible without blocking mouse input to the world
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	modulate.a = 1.0

# Toggles the guide when pressing H during exploration
func _unhandled_input(event: InputEvent) -> void:
	if GameManager.state != GameManager.State.EXPLORATION:
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event and key_event.pressed and not key_event.echo and key_event.keycode == KEY_H:
		toggle_guide()
		get_viewport().set_input_as_handled()


## Switches the visibility of the controls guide with a fade animation.
func toggle_guide() -> void:
	_is_visible = not _is_visible
	_animate_fade(_is_visible)

# Animates the guide opacity toward the target visibility state.
func _animate_fade(show_guide: bool) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if show_guide:
		visible = true
	var target_alpha: float = 1.0 if show_guide else 0.0
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.tween_property(self, "modulate:a", target_alpha, fade_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not show_guide:
		_fade_tween.tween_callback(_hide_after_fade)

# Hides the control node once the fade-out animation finishes.
func _hide_after_fade() -> void:
	visible = false
