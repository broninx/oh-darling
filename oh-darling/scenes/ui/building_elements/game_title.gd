class_name GameTitle
extends Control

## The title starts to show the picture of a mood (the rhythm cycle).
## The main menu uses it to show the same mood on the town (D58).
signal mood_shown(mood: String)

# TODO (Post-prototype): replace or remove once AudioManager drives title transitions.
const PROTOTYPE_MOOD_CYCLE: Array[String] = [
	EmotionManager.MOOD_CLEAR,
	EmotionManager.MOOD_BRIGHT,
	EmotionManager.MOOD_STORM,
	EmotionManager.MOOD_BRIGHT,
	EmotionManager.MOOD_CLEAR,
	EmotionManager.MOOD_OVERCAST,
	EmotionManager.MOOD_FOG,
	EmotionManager.MOOD_OVERCAST,
]

@export_group("Mood Textures")
@export var fog_texture: Texture2D
@export var overcast_texture: Texture2D
@export var clear_texture: Texture2D
@export var bright_texture: Texture2D
@export var storm_texture: Texture2D

@export_group("Rhythm Transition")
@export var transition_duration: float = 1.4
@export var beats_per_transition: int = 4
@export var fallback_bpm: float = 100.0

@onready var _current_texture: TextureRect = $current_texture
@onready var _next_texture: TextureRect = $next_texture

var _mood_textures: Dictionary = {}
var _cycle_textures: Array[Texture2D] = []
var _cycle_moods: Array[String] = []  # The mood of each picture in _cycle_textures.
var _cycle_index: int = 0
var _beat_count: int = 0
var _fade_tween: Tween
var _rhythm_timer: Timer
var _shader_material: ShaderMaterial


# Builds the mood map, duplicates the morph shader per instance, and sets an initial image.
func _ready() -> void:
	_build_texture_maps()
	_setup_fallback_timer()
	_setup_shader_material()
	_next_texture.visible = false
	_next_texture.modulate.a = 0.0
	if not _cycle_textures.is_empty():
		_current_texture.texture = _cycle_textures[0]


## Displays the title variant matching the given mood name.
func set_mood(mood: String, instant: bool = true) -> void:
	var target: Texture2D = _mood_textures.get(mood, clear_texture)
	if target == null:
		return
	if instant:
		_kill_fade_tween()
		_current_texture.texture = target
		_current_texture.modulate.a = 1.0
		_next_texture.visible = false
		_next_texture.modulate.a = 0.0
		_set_morph_progress(0.0)
	else:
		_morph_to(target)


## Transitions the title to the next available PNG in the sequence.
func transition_to_next_variant() -> void:
	if _cycle_textures.size() < 2:
		return
	_cycle_index = (_cycle_index + 1) % _cycle_textures.size()
	_morph_to(_cycle_textures[_cycle_index])
	mood_shown.emit(_cycle_moods[_cycle_index])


## The mood of the picture that the rhythm cycle shows now.
func get_cycle_mood() -> String:
	if _cycle_moods.is_empty():
		return EmotionManager.MOOD_CLEAR
	return _cycle_moods[_cycle_index]


## Advances the title on every music beat; hook this to AudioManager's beat signal.
func on_music_beat(_beat_index: int = 0) -> void:
	_beat_count += 1
	if _beat_count >= beats_per_transition:
		_beat_count = 0
		transition_to_next_variant()


## Starts a local BPM timer to drive transitions until AudioManager emits beat signals.
func start_rhythm_loop(bpm: float = 0.0) -> void:
	if _cycle_textures.size() < 2:
		return
	var effective_bpm: float = bpm if bpm > 0.0 else fallback_bpm
	if effective_bpm <= 0.0:
		return
	_beat_count = 0
	_rhythm_timer.wait_time = 60.0 / effective_bpm
	_rhythm_timer.start()


## Stops the fallback rhythm timer and restores a clean resting state.
func stop_rhythm_loop() -> void:
	_rhythm_timer.stop()
	_beat_count = 0
	_kill_fade_tween()
	_current_texture.modulate.a = 1.0
	_next_texture.visible = false
	_next_texture.modulate.a = 0.0
	_set_morph_progress(0.0)


# Duplicates the attached ShaderMaterial so each GameTitle instance animates independently.
func _setup_shader_material() -> void:
	if _current_texture.material is ShaderMaterial:
		_shader_material = _current_texture.material.duplicate() as ShaderMaterial
		_current_texture.material = _shader_material
		_set_morph_progress(0.0)


# Maps EmotionManager mood constants to exported textures and builds the prototype cycle.
func _build_texture_maps() -> void:
	_mood_textures = {
		EmotionManager.MOOD_FOG: fog_texture,
		EmotionManager.MOOD_OVERCAST: overcast_texture,
		EmotionManager.MOOD_CLEAR: clear_texture,
		EmotionManager.MOOD_BRIGHT: bright_texture,
		EmotionManager.MOOD_STORM: storm_texture,
	}
	_cycle_textures.clear()
	_cycle_moods.clear()
	for mood: String in PROTOTYPE_MOOD_CYCLE:
		var texture: Texture2D = _mood_textures.get(mood)
		if texture != null and (_cycle_textures.is_empty() or _cycle_textures[-1] != texture):
			_cycle_textures.append(texture)
			_cycle_moods.append(mood)


# Creates the internal timer used as a beat fallback when AudioManager has no beat signal.
func _setup_fallback_timer() -> void:
	_rhythm_timer = Timer.new()
	_rhythm_timer.one_shot = false
	_rhythm_timer.timeout.connect(_on_rhythm_timer_timeout)
	add_child(_rhythm_timer)


# Forwards fallback timer ticks to the same beat handler used by the audio system.
func _on_rhythm_timer_timeout() -> void:
	on_music_beat()


# Morphs to the target texture using the shader, or falls back to a cross-dissolve.
func _morph_to(target: Texture2D) -> void:
	if target == null or _current_texture.texture == target:
		return
	_kill_fade_tween()
	_current_texture.modulate.a = 1.0

	if _shader_material != null:
		_shader_material.set_shader_parameter(&"next_texture", target)
		_set_morph_progress(0.0)
		_fade_tween = create_tween()
		_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade_tween.tween_method(_set_morph_progress, 0.0, 1.0, transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_fade_tween.tween_callback(_finish_swap.bind(target))
		return

	_next_texture.texture = target
	_next_texture.modulate.a = 0.0
	_next_texture.visible = true
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(_current_texture, "modulate:a", 0.0, transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_property(_next_texture, "modulate:a", 1.0, transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.chain().tween_callback(_finish_swap.bind(target))


# Updates the morph shader progress parameter safely.
func _set_morph_progress(value: float) -> void:
	if _shader_material != null:
		_shader_material.set_shader_parameter(&"progress", value)


# Commits the new texture and resets transition state after completion.
func _finish_swap(target: Texture2D) -> void:
	_current_texture.texture = target
	_current_texture.modulate.a = 1.0
	_next_texture.visible = false
	_next_texture.modulate.a = 0.0
	_set_morph_progress(0.0)


# Stops any active transition tween safely.
func _kill_fade_tween() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
