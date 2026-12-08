# ==============================================================================
#  GAME CURSOR
# ==============================================================================
#  TASK
#    Show the mouse cursor of the game:
#      - the normal cursor (a wedge)
#      - the hover cursor (an eye), while the mouse is on an object that the
#        player can use now.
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
#
#  HOW IT WORKS
#    It uses the built-in Input.set_custom_mouse_cursor(). The hover cursor
#    replaces the picture of the arrow shape, so it works on each Control
#    and in each viewport.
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

var _sources: Array[int] = []
var _hover_shown: bool = false


func _ready() -> void:
	add_to_group(&"game_cursor")
	_apply()


func _exit_tree() -> void:
	# Back to the system cursor.
	Input.set_custom_mouse_cursor(null)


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


func _apply() -> void:
	if _hover_shown and hover_texture != null:
		Input.set_custom_mouse_cursor(hover_texture, Input.CURSOR_ARROW, hover_hotspot)
	elif normal_texture != null:
		Input.set_custom_mouse_cursor(normal_texture, Input.CURSOR_ARROW, normal_hotspot)
