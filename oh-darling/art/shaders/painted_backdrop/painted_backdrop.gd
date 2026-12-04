# ==============================================================================
#  PAINTED BACKDROP  (a painted layer under everything)
# ==============================================================================
#  TASK
#    Under the world there is a flat canvas with brush strokes in two mood
#    colours. Two ways to show it (mode):
#      A, BACKDROP : where there is no geometry (the void around the rooms),
#                    the flat, dark 2D canvas shows. Its edge is ragged:
#                    small brush strokes of the canvas go over the edge of
#                    the world, and they are fixed in the world
#                    (backdrop.gdshader on a full-screen quad).
#      B, WASH     : a wash of the same colours is under the brush strokes
#                    (the backdrop_* uniforms of the painterly materials). It
#                    shows most between the strokes.
#    The clear mood is calm (low strength). The other moods are stronger.
#
#  SIGNALS IT LISTENS TO
#    - EmotionManager.mood_changed
#
#  HOW TO USE
#    It is a child of mood_filter.tscn, so every level with the mood filter
#    has it. "materials" lists the painterly materials of the mood filter.
#    Change the colours of a mood in "palettes" (colour A, colour B) and the
#    strength in "strengths". The look of the canvas (stroke size, how dark
#    it is) is in the uniforms of backdrop.gdshader.
#    The paint bake (paint_bake.gd) finds this node in the group
#    "painted_backdrop". It asks covers_void(), and it tells the canvas
#    material where its tiles are (get_canvas_material()).
#
#  RULES
#    - It only reads the mood. It never changes emotion values.
#    - It does not use get_parent(). It makes its own quad as a child.
#    - It does not change the sky or the Environment.
#
#  MUST NOT
#    - Call create_tween() before it knows that it adds a tweener.
# ==============================================================================
class_name PaintedBackdrop
extends Node
## A painted layer under everything: the flat canvas in the void (A) and a
## wash under the strokes (B).

enum Mode { OFF, BACKDROP, WASH, BOTH }

## A = the flat canvas in the void, B = the wash under the strokes.
@export var mode: Mode = Mode.BOTH:
	set = set_mode
## The painterly materials that get the wash (B).
@export var materials: Array[ShaderMaterial] = []
## The shader of the flat canvas (A).
@export var backdrop_shader: Shader = preload("res://art/shaders/painted_backdrop/backdrop.gdshader")
## Colour A and colour B of each mood.
@export var palettes: Dictionary[String, PackedColorArray] = {
	"clear": PackedColorArray([Color(0.95, 0.76, 0.36), Color(0.46, 0.68, 0.93)]),
	"overcast": PackedColorArray([Color(0.5, 0.58, 0.7), Color(0.78, 0.73, 0.6)]),
	"bright": PackedColorArray([Color(0.62, 0.55, 0.32), Color(0.6, 0.42, 0.26)]),
	"fog": PackedColorArray([Color(0.58, 0.66, 0.78), Color(0.8, 0.82, 0.84)]),
	"storm": PackedColorArray([Color(0.1, 0.2, 0.8), Color(1.0, 0.8, 0.12)]),
}
## How strong the colours are in each mood (0 to 1).
@export var strengths: Dictionary[String, float] = {
	"clear": 0.3, "overcast": 0.55, "bright": 0.45, "fog": 0.5, "storm": 0.9,
}
## The wash (B) at strength 1.
@export_range(0.0, 1.0) var wash_max: float = 0.5
## The time of a change of mood.
@export_range(0.0, 5.0, 0.1, "suffix:s") var change_time: float = 1.5

var _quad: MeshInstance3D
var _backdrop_material: ShaderMaterial
var _tween: Tween
# Now, the start of a change, and the end of a change: colour A, colour B, strength.
var _now: Array = [Color.WHITE, Color.WHITE, 0.0]
var _from: Array = [Color.WHITE, Color.WHITE, 0.0]
var _to: Array = [Color.WHITE, Color.WHITE, 0.0]


func _ready() -> void:
	_backdrop_material = ShaderMaterial.new()
	_backdrop_material.shader = backdrop_shader
	# Draw it before the other transparent things (rain, glass), so they stay on top.
	_backdrop_material.render_priority = Material.RENDER_PRIORITY_MIN
	_quad = MeshInstance3D.new()
	_quad.name = "BackdropQuad"
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0) # The vertex shader puts it on the whole screen.
	_quad.mesh = mesh
	_quad.material_override = _backdrop_material
	_quad.extra_cull_margin = 16384.0 # Never culled.
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(_quad)
	add_to_group(&"painted_backdrop")
	EmotionManager.mood_changed.connect(_on_mood_changed)
	# First state: we missed the old signals.
	_to = _target(EmotionManager.get_mood())
	_set_blend_values(_to)
	_apply_mode()


func set_mode(value: Mode) -> void:
	mode = value
	if is_node_ready():
		_apply_mode()


## True if the flat canvas shows in the void (mode A).
func covers_void() -> bool:
	return mode == Mode.BACKDROP or mode == Mode.BOTH


## The material of the flat canvas. Only for paint_bake.gd: it sets the
## uniforms of the group "bake".
func get_canvas_material() -> ShaderMaterial:
	return _backdrop_material


func _on_mood_changed(new_mood: String, _old_mood: String) -> void:
	if _tween != null and _tween.is_running():
		_tween.kill()
	_from = _now.duplicate()
	_to = _target(new_mood)
	if change_time <= 0.0:
		_set_blend_values(_to)
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_blend, 0.0, 1.0, change_time)


func _target(mood: String) -> Array:
	var colors: PackedColorArray = palettes.get(mood, palettes.get("clear", PackedColorArray()))
	if colors.size() < 2:
		colors = PackedColorArray([Color.WHITE, Color.WHITE])
	return [colors[0], colors[1], strengths.get(mood, 0.3)]


func _blend(weight: float) -> void:
	_set_blend_values([
		(_from[0] as Color).lerp(_to[0], weight),
		(_from[1] as Color).lerp(_to[1], weight),
		lerpf(_from[2], _to[2], weight),
	])


func _set_blend_values(values: Array) -> void:
	_now = values
	_backdrop_material.set_shader_parameter("color_a", values[0])
	_backdrop_material.set_shader_parameter("color_b", values[1])
	_backdrop_material.set_shader_parameter("strength", values[2])
	_apply_wash()


func _apply_wash() -> void:
	var on: bool = mode == Mode.WASH or mode == Mode.BOTH
	for material: ShaderMaterial in materials:
		if material == null:
			continue
		material.set_shader_parameter("backdrop_a", _now[0])
		material.set_shader_parameter("backdrop_b", _now[1])
		material.set_shader_parameter("backdrop_amount", wash_max * float(_now[2]) if on else 0.0)


func _apply_mode() -> void:
	_quad.visible = covers_void()
	_apply_wash()
