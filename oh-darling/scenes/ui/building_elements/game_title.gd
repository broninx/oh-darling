class_name GameTitle
extends Control

@export_group("Mood Textures")
@export var fog_texture: Texture2D
@export var overcast_texture: Texture2D
@export var clear_texture: Texture2D
@export var bright_texture: Texture2D
@export var storm_texture: Texture2D

@export_group("Rhythm Transition")
@export var transition_duration: float = 0.7
@export var beats_per_transition: int = 4
@export var fallback_bpm: float = 100.0

@onready var _current_texture: TextureRect = $current_texture
@onready var _next_texture: TextureRect = $next_texture

var _mood_textures: Dictionary = {}
var _cycle_textures: Array[Texture2D] = []
var _cycle_index: int = 0
var _beat_count: int = 0
var _fade_tween: Tween
var _rhythm_timer: Timer

# Builds the mood texture map, prepares the fallback timer, and sets an initial image.
func _ready() -> void:
	_build_texture_maps()
	_setup_fallback_timer()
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
	else:
		_fade_to(target)

## Transitions the title to the next available PNG in the sequence.
func transition_to_next_variant() -> void:
	if _cycle_textures.size() < 2:
		return
	_cycle_index = (_cycle_index + 1) % _cycle_textures.size()
	_fade_to(_cycle_textures[_cycle_index])

## Stops the fallback rhythm timer and restores full opacity.
func stop_rhythm_loop() -> void:
	_rhythm_timer.stop()
	_beat_count = 0
	_kill_fade_tween()
	_current_texture.modulate.a = 1.0
	_next_texture.visible = false
	_next_texture.modulate.a = 0.0

# Cross-dissolves by fading out the current texture while fading in the next one.
func _fade_to(target: Texture2D) -> void:
	if target == null or _current_texture.texture == target:
		return
	_kill_fade_tween()
	_current_texture.modulate.a = 1.0
	_next_texture.texture = target
	_next_texture.modulate.a = 0.0
	_next_texture.visible = true
	_fade_tween = create_tween()
	_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(_current_texture, "modulate:a", 0.0, transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_property(_next_texture, "modulate:a", 1.0, transition_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.chain().tween_callback(_finish_swap.bind(target))
	


# Commits the new texture and resets alpha layers after the cross-dissolve completes.
func _finish_swap(target: Texture2D) -> void:
	_current_texture.texture = target
	_current_texture.modulate.a = 1.0
	_next_texture.visible = false
	_next_texture.modulate.a = 0.0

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

# Maps EmotionManager mood constants to exported textures and collects non-null variants.
func _build_texture_maps() -> void:
	_mood_textures = {
		EmotionManager.MOOD_FOG: fog_texture,
		EmotionManager.MOOD_OVERCAST: overcast_texture,
		EmotionManager.MOOD_CLEAR: clear_texture,
		EmotionManager.MOOD_BRIGHT: bright_texture,
		EmotionManager.MOOD_STORM: storm_texture,
	}
	_cycle_textures.clear()
	for texture: Texture2D in _mood_textures.values():
		if texture != null:
			_cycle_textures.append(texture)


# Creates the internal timer used as a beat fallback when AudioManager has no beat signal.
func _setup_fallback_timer() -> void:
	_rhythm_timer = Timer.new()
	_rhythm_timer.one_shot = false
	_rhythm_timer.timeout.connect(_on_rhythm_timer_timeout)
	add_child(_rhythm_timer)


# Forwards fallback timer ticks to the same beat handler used by the audio system.
func _on_rhythm_timer_timeout() -> void:
	on_music_beat()

# Stops any active fade tween safely.
func _kill_fade_tween() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
