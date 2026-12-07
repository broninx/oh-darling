class_name menu_option
extends Button

@export var hover_scale_factor: float = 1.12
@export var hover_duration: float = 0.25
@export var unhover_duration: float = 0.15

var _base_scale: Vector2 = Vector2.ONE
var _hover_tween: Tween


# Configures flat appearance, stores base scale, and connects interaction signals.
func _ready() -> void:
	flat = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_base_scale = scale
	_center_pivot()
	resized.connect(_center_pivot)
	mouse_entered.connect(_on_hover_started)
	mouse_exited.connect(_on_hover_ended)
	focus_entered.connect(_on_hover_started)
	focus_exited.connect(_on_hover_ended)
	hidden.connect(_on_hidden)


# Keeps the scale pivot centered whenever the button text or layout changes size.
func _center_pivot() -> void:
	pivot_offset = size / 2.0


# Plays a subtle bounce scale-up when hovered or focused while enabled.
func _on_hover_started() -> void:
	if disabled:
		return
	_animate_scale(_base_scale * hover_scale_factor, Tween.TRANS_BACK, hover_duration)


# Restores the resting scale when hover or focus ends.
func _on_hover_ended() -> void:
	_animate_scale(_base_scale, Tween.TRANS_CUBIC, unhover_duration)


# Resets scale immediately when the menu hides so the button never stays enlarged.
func _on_hidden() -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	scale = _base_scale


# Tweens the button scale smoothly, working both during gameplay and while paused.
func _animate_scale(target_scale: Vector2, trans_type: Tween.TransitionType, duration: float) -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hover_tween.tween_property(self, "scale", target_scale, duration).set_trans(trans_type).set_ease(Tween.EASE_OUT)
