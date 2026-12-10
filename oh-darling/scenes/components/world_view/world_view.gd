# ==============================================================================
#  WORLD VIEW  (the world at its own resolution, D61)
# ==============================================================================
#  TASK
#    Draw the world (3D, the painterly filters, the painted backdrop) in a
#    SubViewport at "Render Height", and scale the image up to the window.
#    The UI is not in it, so the UI keeps its size and stays sharp when the
#    render resolution goes down.
#
#  WHY
#    The painterly filter costs GPU time for each pixel (D39, D52). A smaller
#    world image is the strongest setting. Before D61 the render resolution
#    changed the stretch mode of the window, so the UI was in the small image
#    too: it looked larger and soft.
#
#  HOW TO USE
#    It is the node "WorldView" in the main scene (scenes/world/main.tscn).
#    Its child is a SubViewport ("World"). Put the world nodes in the
#    SubViewport, and the UI outside
#    it. The graphics settings find it in the group "world_view" and set
#    render_height.
#    The SubViewport shares the World3D of the window, so the paint bake still
#    knows that it shows the game world.
#
#  DATA
#    render_height: the height of the world image in pixels. 0 = the height
#    of the window. A value larger than the window is the window height.
#
#  RULES
#    - It does not use get_parent(). It finds its SubViewport in its children.
#    - It changes nothing in the world. It only sets the size of the image.
#    - Input: the container sends mouse and key events to the SubViewport.
#      World input stays as it was (_unhandled_input, physics picking).
# ==============================================================================
extends SubViewportContainer
## Draws the world in a SubViewport at a chosen height and scales it to the window.

## The height of the world image in pixels. 0 = the height of the window.
@export var render_height: int = 0:
	set(value):
		render_height = maxi(value, 0)
		if is_node_ready():
			_apply()

var _viewport: SubViewport


func _ready() -> void:
	add_to_group(&"world_view")
	stretch = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_PASS
	for child: Node in get_children():
		if child is SubViewport:
			_viewport = child as SubViewport
			break
	if _viewport == null:
		push_warning("WorldView: no SubViewport child.")
		return
	# The window has the project settings of the image. Give them to the world.
	var root: Viewport = get_viewport()
	_viewport.msaa_3d = root.msaa_3d
	_viewport.screen_space_aa = root.screen_space_aa
	_viewport.use_debanding = root.use_debanding
	_viewport.physics_object_picking = true
	_viewport.audio_listener_enable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().root.size_changed.connect(_apply)
	_apply()


## The size of the world image now, in pixels.
func get_image_size() -> Vector2i:
	return _viewport.size if _viewport != null else Vector2i.ZERO


## The RID of the world SubViewport (to measure its GPU time).
func get_world_rid() -> RID:
	return _viewport.get_viewport_rid() if _viewport != null else RID()


# The SubViewport gets the size of the window, scaled down to render_height.
# The container is scaled up, so the image fills the window.
func _apply() -> void:
	if _viewport == null:
		return
	var window: Vector2 = Vector2(get_window().size)
	var factor: float = 1.0
	if render_height > 0:
		factor = minf(1.0, render_height / maxf(window.y, 1.0))
	var image: Vector2i = Vector2i((window * factor).round()).maxi(16)
	_viewport.size = image
	position = Vector2.ZERO
	size = Vector2(image)
	scale = get_viewport().get_visible_rect().size / Vector2(image)
