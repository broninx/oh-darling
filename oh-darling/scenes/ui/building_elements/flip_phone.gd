extends Control

@export var jump_height: float = 40.0
@export var jump_duration: float = 0.15
@export var land_duration: float = 0.25
@onready var _phone_closed: TextureButton = $closed_phone
@onready var _phone_open: TextureButton = $open_phone
@onready var _closed_time: Label = $closed_phone/closed_time
@onready var _open_time: Label = $open_phone/open_time
var _is_animating: bool = false
var _closed_start_y: float = 0.0
var _open_start_y: float = 0.0

# Initializes the closed phone state, stores resting positions, and connects to TimeManager.
func _ready() -> void:
	_phone_closed.show()
	_phone_open.hide()
	_closed_start_y = _phone_closed.position.y
	_open_start_y = _phone_open.position.y
	update_time_displays()
	TimeManager.time_changed.connect(_on_time_changed)

## Updates both phone screen labels with the current in-game time.
func update_time_displays() -> void:
	var time_string: String = TimeManager.get_time_string()
	_closed_time.text = time_string
	_open_time.text = time_string

# Refreshes the phone clocks whenever TimeManager emits a time change.
func _on_time_changed(_day: int, _minutes: int) -> void:
	update_time_displays()

# Starts the jump-and-open animation when the closed phone is clicked.
func _on_closed_phone_pressed() -> void:
	if _is_animating:
		return
	_is_animating = true
	var tween: Tween = create_tween()
	tween.tween_property(_phone_closed, "position:y", _closed_start_y - jump_height, jump_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_finish_opening)

# Swaps to the open phone sprite and plays the landing bounce animation.
func _finish_opening() -> void:
	_phone_closed.hide()
	_phone_open.show()
	_phone_closed.position.y = _closed_start_y
	_phone_open.position.y = _open_start_y - jump_height
	var tween: Tween = create_tween()
	tween.tween_property(_phone_open, "position:y", _open_start_y, land_duration).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_animation_finished)

# Starts the jump-and-close animation when the open phone is clicked.
func _on_open_phone_pressed() -> void:
	if _is_animating:
		return
	_is_animating = true
	var tween: Tween = create_tween()
	tween.tween_property(_phone_open, "position:y", _open_start_y - jump_height, jump_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_finish_closing)

# Swaps back to the closed phone sprite and plays the landing bounce animation.
func _finish_closing() -> void:
	_phone_open.hide()
	_phone_closed.show()
	_phone_open.position.y = _open_start_y
	_phone_closed.position.y = _closed_start_y - jump_height
	var tween: Tween = create_tween()
	tween.tween_property(_phone_closed, "position:y", _closed_start_y, land_duration).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_animation_finished)

# Re-enables phone clicks after an open or close animation completes.
func _on_animation_finished() -> void:
	_is_animating = false
