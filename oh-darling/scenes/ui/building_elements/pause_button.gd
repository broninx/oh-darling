extends TextureButton

@export var hover_scale_factor: float = 1.1
@export var hover_duration: float = 0.4
@export var unhover_duration: float = 0.2
var _base_scale: Vector2 = Vector2.ONE
var _hover_tween: Tween

# Stores the initial scale, centers the pivot, and connects button signals.
func _ready() -> void:
	_base_scale = scale
	pivot_offset = size / 2.0
	pressed.connect(_on_pressed)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	hidden.connect(_on_hidden)

# Toggles the game pause state through GameManager when clicked.
func _on_pressed() -> void:
	release_focus()
	GameManager.toggle_pause()

# Plays an elastic scale-up bounce when the cursor enters the button.
func _on_mouse_entered() -> void:
	_animate_scale(_base_scale * hover_scale_factor, Tween.TRANS_ELASTIC, hover_duration)


# Restores the initial button scale when the cursor leaves the button.
func _on_mouse_exited() -> void:
	_animate_scale(_base_scale, Tween.TRANS_BACK, unhover_duration)


# Resets the button scale immediately if the node is hidden while hovered.
func _on_hidden() -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	scale = _base_scale

# Tweens the button scale smoothly, replacing any active hover animation.
func _animate_scale(target_scale: Vector2, trans_type: Tween.TransitionType, duration: float) -> void:
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hover_tween.tween_property(self, "scale", target_scale, duration).set_trans(trans_type).set_ease(Tween.EASE_OUT)
