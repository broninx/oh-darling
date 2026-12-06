# ==============================================================================
#  CALIBRATION SCREEN  (D62)
# ==============================================================================
#  TASK
#    The screen "Setting the recommended graphics preset" that covers the game
#    for 2 seconds when the game opens. The graphics settings measure the GPU
#    time of the world behind it (the world still renders under the screen).
#
#  HOW TO USE
#    graphics_settings.gd adds it to the root of the tree and calls close()
#    at the end of the measurement. Nothing else uses it.
#
#  RULES
#    - It stops all input while it is open (mouse and keys), so the player
#      cannot press a menu button during the measurement.
#    - close() fades it out and frees it.
# ==============================================================================
extends CanvasLayer
## Covers the game while the graphics settings measure the GPU time.

## The time of the fade out.
@export_range(0.0, 2.0, 0.05, "suffix:s") var fade_time: float = 0.5

var _closing: bool = false

@onready var _root: Control = $Root


## Fades the screen out and frees it.
func close() -> void:
	if _closing:
		return
	_closing = true
	var tween: Tween = create_tween()
	tween.tween_property(_root, ^"modulate:a", 0.0, fade_time)
	tween.tween_callback(queue_free)


func _input(_event: InputEvent) -> void:
	if not _closing:
		get_viewport().set_input_as_handled()
