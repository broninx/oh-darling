# ==============================================================================
#  GAME CURSOR
# ==============================================================================
#  TASK
#    Show the mouse cursor of the game:
#      - the normal cursor (a wedge)
#      - the hover cursor (an eye), while the mouse is on an object that the
#        player can use now.
#      - the pointer cursor (a hand), where the system shows a pointing
#        hand: buttons, dialogue options, links.
#      - the highlight cursor (a gold wedge), while the player holds the
#        highlight key ("highlight_interactables") in EXPLORATION. On a
#        usable object the eye wins.
#
#  HOW TO USE
#    Put one instance of game_cursor.tscn in the main scene. The pictures and
#    their hotspots are exports. A scene without this node uses the system
#    cursor.
#
#  PUBLIC API (through the group "game_cursor")
#    - set_hover(source_id, on) : a source (the instance id of a node) says
#                                 that the mouse is on it, or not any more.
#    - is_hover_shown() -> bool
#    - is_highlight_shown() -> bool
#
#  HOW IT WORKS
#    It uses the built-in Input.set_custom_mouse_cursor(). The hover cursor
#    replaces the picture of the arrow shape, so it works on each Control
#    and in each viewport. The pointer cursor replaces the picture of the
#    pointing hand shape, so each Control that asks for that shape gets it.
#
#  MUST NOT
#    - Decide what "hover" is. The InteractionComponent decides it.
# ==============================================================================
class_name GameCursor
extends Node
## Shows the normal cursor, and the hover cursor while the mouse is on a usable object.

## The normal cursor. 32 x 32 pixels is the usual size.
@export var normal_texture: Texture2D
## The pixel of the normal cursor that clicks (the tip).
@export var normal_hotspot: Vector2 = Vector2(5.0, 3.0)
## The cursor on a usable object.
@export var hover_texture: Texture2D
## The pixel of the hover cursor that clicks (the centre of the eye).
@export var hover_hotspot: Vector2 = Vector2(15.0, 15.0)
## The cursor on a button, a dialogue option or a link (the pointing hand shape).
@export var pointer_texture: Texture2D
## The pixel of the pointer cursor that clicks (the tip of the finger).
@export var pointer_hotspot: Vector2 = Vector2(12.0, 3.0)
## The cursor while the player holds the highlight key.
@export var highlight_texture: Texture2D
## The pixel of the highlight cursor that clicks (the tip, as in the normal cursor).
@export var highlight_hotspot: Vector2 = Vector2(5.0, 3.0)

const HIGHLIGHT_ACTION: StringName = &"highlight_interactables"

var _sources: Array[int] = []
var _hover_shown: bool = false
var _highlight_held: bool = false


func _ready() -> void:
	add_to_group(&"game_cursor")
	if pointer_texture != null:
		Input.set_custom_mouse_cursor(pointer_texture, Input.CURSOR_POINTING_HAND, pointer_hotspot)
	_highlight_held = InputMap.has_action(HIGHLIGHT_ACTION) and Input.is_action_pressed(HIGHLIGHT_ACTION)
	GameManager.state_changed.connect(_on_state_changed)
	_apply()


# _input and not _unhandled_input: the key release must arrive also when the
# UI handles the input (the same reason as in the InteractionComponent).
func _input(event: InputEvent) -> void:
	if event.is_action(HIGHLIGHT_ACTION) and not event.is_echo():
		_highlight_held = event.is_pressed()
		_apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# The key release goes to another window.
		_highlight_held = false
		_apply()


func _exit_tree() -> void:
	# Back to the system cursor.
	Input.set_custom_mouse_cursor(null)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)


## A source says that the mouse is on it ([param on] true) or not any more.
## [param source_id] is the instance id of the source.
func set_hover(source_id: int, on: bool) -> void:
	if on:
		if not _sources.has(source_id):
			_sources.append(source_id)
	else:
		_sources.erase(source_id)
	var show_hover: bool = not _sources.is_empty()
	if show_hover != _hover_shown:
		_hover_shown = show_hover
		_apply()


func is_hover_shown() -> bool:
	return _hover_shown


## True while the highlight cursor is the cursor (the key is held in
## EXPLORATION, and the mouse is not on a usable object).
func is_highlight_shown() -> bool:
	return (
		_highlight_held
		and not _hover_shown
		and GameManager.state == GameManager.State.EXPLORATION
	)


func _on_state_changed(_new_state: int, _old_state: int) -> void:
	_apply()


func _apply() -> void:
	if _hover_shown and hover_texture != null:
		Input.set_custom_mouse_cursor(hover_texture, Input.CURSOR_ARROW, hover_hotspot)
	elif is_highlight_shown() and highlight_texture != null:
		Input.set_custom_mouse_cursor(highlight_texture, Input.CURSOR_ARROW, highlight_hotspot)
	elif normal_texture != null:
		Input.set_custom_mouse_cursor(normal_texture, Input.CURSOR_ARROW, normal_hotspot)
