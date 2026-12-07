# ==============================================================================
#  LEVEL TRANSITION  (paint strokes when the player enters or leaves a place)
# ==============================================================================
#  TASK
#    Short, thick brush dabs paint the screen black, in a wave from the
#    centre. Under the paint, the LevelLoader changes the level. Then a second
#    wave of dabs removes the black and shows the new place.
#
#  HOW TO USE IT
#    Add an instance of level_transition.tscn to the main scene, next to the
#    LevelLoader. That is all: the loader finds it in the group
#    "level_transition".
#    To go back to the instant change: delete the node, or turn off "Enabled".
#    Change the times in the Inspector. The look of the dabs (size, swirl,
#    grey) is in the uniforms of level_transition.gdshader.
#
#  PUBLIC FUNCTIONS
#    cover()    paints the screen. Use it with await: it ends when the screen
#               is full of paint.
#    reveal()   wipes the paint away. It does not wait.
#
#  SIGNALS
#    covered    the screen is full of paint (at the end of cover()). A door
#               uses it to play a sound under the paint.
#
#  RULES
#    - It is only a picture. It does not move the player, load a level or
#      change the game state.
#    - While the paint is on the screen, it stops the mouse clicks, so the
#      player cannot click the world.
#    - It costs nothing when no transition runs (the rectangle is hidden).
#    - It does not use get_parent().
#
#  MUST NOT
#    - Call create_tween() before it knows that it adds a tweener.
# ==============================================================================
class_name LevelTransition
extends CanvasLayer
## Black brush dabs that cover the screen during a change of level.

## The screen is full of paint. Also sent when the transition is off.
signal covered

## Off: cover() and reveal() do nothing, and the level changes at once.
@export var enabled: bool = true
## The time to paint the screen.
@export_range(0.05, 2.0, 0.05, "suffix:s") var cover_time: float = 0.35
## The time that the screen stays full of paint.
@export_range(0.0, 1.0, 0.05, "suffix:s") var hold_time: float = 0.05
## The time to remove the paint.
@export_range(0.05, 2.0, 0.05, "suffix:s") var reveal_time: float = 0.5

@onready var _paint: ColorRect = $Paint

var _material: ShaderMaterial
var _tween: Tween


func _ready() -> void:
	add_to_group("level_transition")
	_material = _paint.material as ShaderMaterial
	_paint.visible = false


## Paints the screen. It ends when the screen is full of paint.
func cover() -> void:
	if not enabled:
		covered.emit()
		return
	_stop_tween()
	_material.set_shader_parameter("stroke_seed", randf() * 50.0)
	_material.set_shader_parameter("cover", 0.0)
	_material.set_shader_parameter("reveal", 0.0)
	_paint.visible = true
	_tween = create_tween()
	_tween.tween_property(_material, "shader_parameter/cover", 1.0, cover_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween.finished
	covered.emit()


## Wipes the paint away. It does nothing if the screen has no paint.
func reveal() -> void:
	if not _paint.visible:
		return
	_stop_tween()
	_material.set_shader_parameter("cover", 1.0)
	_tween = create_tween()
	if hold_time > 0.0:
		_tween.tween_interval(hold_time)
	_tween.tween_property(_material, "shader_parameter/reveal", 1.0, reveal_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_paint.hide)


func _stop_tween() -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
