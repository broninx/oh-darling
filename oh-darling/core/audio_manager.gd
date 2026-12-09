# ==============================================================================
#  AUDIO MANAGER  (autoload)
# ==============================================================================
#  TASK
#    Play the layered soundtrack (GDD: "Procedural Audio"). All stems play at
#    the same time, in a loop. The mood decides the VOLUME of each stem.
#    The player hears the mood change before they understand it.
#    Play the short sound effects (SFX) on the "SFX" bus.
#    Play the sounds of the places, with slow fades: the ambience on the
#    "Ambience" bus and the music of a place (the town) on the "Music" bus.
#
#  OWNS
#    - One AudioStreamPlayer for each stem
#    - The table MOOD_VOLUMES_DB (how loud each stem is in each mood)
#    - One AudioStreamPlayer for each sound effect in SFX_PATHS
#    - One AudioStreamPlayer for each place sound that plays or fades out.
#      They are children of this autoload, not of a level, so a sound can
#      fade out after its level is gone (a door to another level).
#
#  PLACE SOUNDS (ambience and music of a place)
#    - An AmbienceZone or a MusicZone calls play_place_sound() when the
#      player comes in and stop_place_sound() when the player goes out or
#      the zone leaves the tree.
#    - Each zone (the "source") has one sound. A new sound for the same source
#      (day -> night) fades out the old one and fades in the new one.
#    - Two zones can sound at the same time during a fade. That is the
#      crossfade between two places.
#
#  DIALOGUE
#    - During a dialogue the Music and Ambience buses are DIALOGUE_DUCK_DB
#      quieter (an AudioEffectAmplify that this script adds to each bus).
#
#  MAIN MENU
#    - When the state becomes MAIN_MENU, all place sounds fade out in
#      MENU_FADE_SECONDS. The main scene loads again, and its zones start
#      their sounds again (D58).
#
#  SOUND EFFECTS
#    - ui_click       the balloon plays it (a choice, CONTINUE)
#    - dialogue_open  when the state goes from EXPLORATION to DIALOGUE
#    - mood_up        the mood moves toward bright / storm
#    - mood_down      the mood moves toward overcast / fog
#    - clock_tick     the clock passes a full or half hour (game time)
#                     during a dialogue. One tick, also for a long jump.
#    - Day-1 sounds. The dialogues play them with inline tags, at the word
#      that names the sound: [do AudioManager.play_sfx("tape_click")].
#      A long sound stops early with [do AudioManager.stop_sfx("...", 0.1)].
#      alarm_clock (wake_up), tape_click, tape_hiss, tape_rewind and
#      answering_beep (answering_machine), phone_ring (calling Mum),
#      spray_can and laugh_loud (roger_day1_car), tower_clock
#      (late_for_work). metal_scrape is not used (D66).
#    - shop_bell      the two pub doors (open_sfx of door.gd), in and out
#    - door_open      a door moves the player (also the stairs)
#    - footstep       the player plays it on each step. The file is an
#                     AudioStreamRandomizer (small random pitch and volume).
#    Mood and clock sounds play only in EXPLORATION or DIALOGUE, so a new
#    game or a load does not play them.
#
#  SIGNALS IT SENDS
#    - none
#
#  SIGNALS IT LISTENS TO
#    - EmotionManager.mood_changed
#    - TimeManager.time_changed
#    - GameManager.state_changed
#
#  PUBLIC API
#    - start_music() / stop_music()
#    - play_sfx(sfx_name)
#    - stop_sfx(sfx_name, fade_seconds)
#    - play_place_sound(source, stream, volume_db, fade_in_seconds, bus,
#      from_seconds)
#    - stop_place_sound(source, fade_out_seconds)
#
#  RULES FOR THE AUDIO FILES
#    - Put stems in res://audio/music/stems/xxx/ as <name>.ogg
#    - Related stems must have the SAME length and the SAME tempo.
#      If not, they drift apart and the layers stop matching.
#    - Turn on "Loop" in the import settings of each file.
#
#  MUST NOT
#    - Read EmotionManager values in _process(). Use the signal.
#    - Change the mood. It only reacts.
#
#  TODO
#    - Use real stem names. The four names below are placeholders.
# ==============================================================================
extends Node
## Layered music. Volume of each stem follows the mood.

const STEM_DIR: String = "res://audio/music/stems/"
const STEM_NAMES: Array[String] = ["base", "pad", "rhythm", "lead"]
const SILENT_DB: float = -80.0
const FADE_SECONDS: float = 2.0

const SFX_PATHS: Dictionary[StringName, String] = {
	&"ui_click": "res://audio/sfx/ui_click.wav",
	&"dialogue_open": "res://audio/sfx/dialogue_open.ogg",
	&"mood_up": "res://audio/sfx/mood_up.ogg",
	&"mood_down": "res://audio/sfx/mood_down.ogg",
	&"clock_tick": "res://audio/sfx/clock_tick.ogg",
	&"alarm_clock": "res://audio/sfx/alarm_clock.ogg",
	&"tape_click": "res://audio/sfx/tape_click.ogg",
	&"tape_hiss": "res://audio/sfx/tape_hiss.ogg",
	&"tape_rewind": "res://audio/sfx/tape_rewind.ogg",
	&"answering_beep": "res://audio/sfx/answering_beep.ogg",
	&"phone_ring": "res://audio/sfx/phone_ring.ogg",
	&"spray_can": "res://audio/sfx/spray_can.ogg",
	&"metal_scrape": "res://audio/sfx/metal_scrape.ogg",
	&"laugh_loud": "res://audio/sfx/laugh_loud.ogg",
	&"tower_clock": "res://audio/sfx/tower_clock.ogg",
	&"shop_bell": "res://audio/sfx/shop_bell.ogg",
	&"door_open": "res://audio/sfx/door_open.wav",
	&"footstep": "res://audio/sfx/footstep.tres",
}
## Volume change in dB for some sound effects. The others play at 0 dB.
const SFX_VOLUME_DB: Dictionary[StringName, float] = {
	&"dialogue_open": 3.0,
	&"door_open": -4.0,
	&"footstep": -12.0,
}
const AMBIENCE_BUS: StringName = &"Ambience"
## During a dialogue the music and the ambience are this much quieter.
## An AudioEffectAmplify on each bus does it, so the volume sliders (the bus
## volume) stay as the player set them.
const DIALOGUE_DUCK_DB: float = -6.0
const DUCK_DOWN_SECONDS: float = 0.8
const DUCK_UP_SECONDS: float = 1.5
const DUCKED_BUSES: Array[StringName] = [&"Music", &"Ambience"]
## Back to the main menu: the fade out of all place sounds.
const MENU_FADE_SECONDS: float = 0.5
## Silence at the start of some files, in seconds. play_sfx() skips it.
## Measured in Godot: a few ms before the sound becomes clearly audible.
const SFX_START_SECONDS: Dictionary[StringName, float] = {
	&"ui_click": 0.009,
	&"tape_click": 0.13,
	&"tape_hiss": 0.21,
	&"tape_rewind": 0.14,
	# The file has a click at 0.1 s and the beep at 1.6 s. Only the beep.
	&"answering_beep": 1.55,
	&"spray_can": 0.1,
	&"metal_scrape": 0.12,
	&"laugh_loud": 0.11,
	# The recording starts in the middle of a ring. First clean strike.
	&"tower_clock": 1.72,
	&"shop_bell": 0.05,
}
## How many copies of one sound effect can play at the same time.
const SFX_POLYPHONY: int = 4
## Game minutes between two clock ticks.
const TICK_EVERY_MINUTES: int = 30

# Mood order, from fog to storm. A higher number plays mood_up.
const MOOD_ORDER: Array[String] = ["fog", "overcast", "clear", "bright", "storm"]

# Volume in dB for each stem, for each mood. Placeholder values.
const MOOD_VOLUMES_DB: Dictionary = {
	"fog": { "base": 0.0, "pad": -6.0, "rhythm": -80.0, "lead": -80.0 },
	"overcast": { "base": 0.0, "pad": -3.0, "rhythm": -12.0, "lead": -80.0 },
	"clear": { "base": 0.0, "pad": -6.0, "rhythm": -6.0, "lead": -80.0 },
	"bright": { "base": 0.0, "pad": -3.0, "rhythm": 0.0, "lead": -6.0 },
	"storm": { "base": 0.0, "pad": 0.0, "rhythm": 0.0, "lead": 0.0 },
}

var _players: Dictionary = { } # stem name -> AudioStreamPlayer
var _sfx_players: Dictionary[StringName, AudioStreamPlayer] = { }
# The fade out of each sound effect that stop_sfx() fades.
var _sfx_tweens: Dictionary[StringName, Tween] = { }
var _tween: Tween
# Place sounds: the player of each source, and the fade tween of each player.
var _place_players: Dictionary[Object, AudioStreamPlayer] = { }
var _place_tweens: Dictionary[AudioStreamPlayer, Tween] = { }
# Dialogue ducking: the AudioEffectAmplify of each ducked bus.
var _duck_effects: Array[AudioEffectAmplify] = []
var _duck_tween: Tween
# The last clock value, in minutes from the start of day 0.
var _last_clock_minutes: int = 0


func _ready() -> void:
	_create_players()
	_create_sfx_players()
	EmotionManager.mood_changed.connect(_on_mood_changed)
	TimeManager.time_changed.connect(_on_time_changed)
	_last_clock_minutes = _clock_minutes(TimeManager.day, TimeManager.minutes)
	GameManager.state_changed.connect(_on_state_changed)
	_apply_mood(EmotionManager.get_mood(), true)
	start_music()
	_add_duck_effects()


func start_music() -> void:
	# Start all stems in the same frame, so they stay in sync.
	for player: AudioStreamPlayer in _players.values():
		if not player.playing:
			player.play()


func stop_music() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()


## Play one sound effect by name (a key of SFX_PATHS).
func play_sfx(sfx_name: StringName) -> void:
	var player: AudioStreamPlayer = _sfx_players.get(sfx_name)
	if player == null:
		push_warning("AudioManager: no sound effect named '%s'." % sfx_name)
		return
	_end_sfx_fade(sfx_name)
	player.play(SFX_START_SECONDS.get(sfx_name, 0.0))


## Stop one sound effect by name (all its copies). With fade_seconds above 0
## it fades out first. A dialogue calls it when a long sound must end early:
## the phone rings until Mum answers, the alarm gives one beep.
func stop_sfx(sfx_name: StringName, fade_seconds: float = 0.0) -> void:
	var player: AudioStreamPlayer = _sfx_players.get(sfx_name)
	if player == null:
		push_warning("AudioManager: no sound effect named '%s'." % sfx_name)
		return
	if not player.playing:
		return
	_end_sfx_fade(sfx_name)
	if fade_seconds <= 0.0:
		player.stop()
		return
	# The tween gets its tweeners at once (D21).
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_linear", 0.0, fade_seconds)
	tween.tween_callback(_finish_sfx_fade.bind(sfx_name))
	_sfx_tweens[sfx_name] = tween


# Stops the fade of sfx_name, if there is one, and gives its player the
# normal volume again.
func _end_sfx_fade(sfx_name: StringName) -> void:
	var tween: Tween = _sfx_tweens.get(sfx_name)
	if tween != null:
		tween.kill()
		_sfx_tweens.erase(sfx_name)
	_sfx_players[sfx_name].volume_db = SFX_VOLUME_DB.get(sfx_name, 0.0)


func _finish_sfx_fade(sfx_name: StringName) -> void:
	_sfx_tweens.erase(sfx_name)
	_sfx_players[sfx_name].stop()
	_sfx_players[sfx_name].volume_db = SFX_VOLUME_DB.get(sfx_name, 0.0)


## Fades in the sound of source (an AmbienceZone or a MusicZone) on bus.
## from_seconds: where the sound starts. Below 0: a random point, so a new
## visit does not always begin with the same second (ambience).
## If source plays another sound, that sound fades out at the same time.
func play_place_sound(source: Object, stream: AudioStream, volume_db: float, fade_in_seconds: float, bus: StringName = AMBIENCE_BUS, from_seconds: float = -1.0) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = _place_players.get(source)
	if player != null and player.stream == stream:
		_fade(player, volume_db, fade_in_seconds, false)
		return
	if player != null:
		_fade(player, SILENT_DB, fade_in_seconds, true)
	player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.volume_linear = 0.0
	add_child(player)
	_place_players[source] = player
	player.play(randf() * stream.get_length() if from_seconds < 0.0 else from_seconds)
	_fade(player, volume_db, fade_in_seconds, false)


## Fades out the sound of source, then frees its player.
func stop_place_sound(source: Object, fade_out_seconds: float) -> void:
	var player: AudioStreamPlayer = _place_players.get(source)
	if player == null:
		return
	_place_players.erase(source)
	if not is_inside_tree():
		return # The game quits.
	_fade(player, SILENT_DB, fade_out_seconds, true)


# One tween for each place sound player. A new fade replaces the old one.
# It fades the linear volume, not the dB value. A dB fade from -80 dB stays
# silent for most of its time, so it sounds short.
func _fade(player: AudioStreamPlayer, target_db: float, seconds: float, free_after: bool) -> void:
	var old: Tween = _place_tweens.get(player)
	if old != null:
		old.kill()
	var target: float = 0.0 if target_db <= SILENT_DB else db_to_linear(target_db)
	# The tween gets its tweener at once (D21).
	var tween: Tween = create_tween()
	tween.tween_property(player, "volume_linear", target, maxf(seconds, 0.01))
	if free_after:
		tween.tween_callback(_free_place_player.bind(player))
	_place_tweens[player] = tween


func _free_place_player(player: AudioStreamPlayer) -> void:
	_place_tweens.erase(player)
	player.queue_free()


func _create_players() -> void:
	for stem_name in STEM_NAMES:
		var path: String = "%s%s.ogg" % [STEM_DIR, stem_name]
		if not ResourceLoader.exists(path):
			continue # The file is not made yet. Skip it, no error.
		var player := AudioStreamPlayer.new()
		player.stream = load(path)
		player.bus = &"Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_players[stem_name] = player


func _create_sfx_players() -> void:
	for sfx_name: StringName in SFX_PATHS:
		var path: String = SFX_PATHS[sfx_name]
		if not ResourceLoader.exists(path):
			push_warning("AudioManager: missing sound effect file %s." % path)
			continue
		var player := AudioStreamPlayer.new()
		player.stream = load(path)
		player.bus = &"SFX"
		player.max_polyphony = SFX_POLYPHONY
		player.volume_db = SFX_VOLUME_DB.get(sfx_name, 0.0)
		add_child(player)
		_sfx_players[sfx_name] = player


func _on_mood_changed(new_mood: String, old_mood: String) -> void:
	_apply_mood(new_mood, false)
	if not _is_playing() or new_mood == old_mood:
		return
	if MOOD_ORDER.find(new_mood) > MOOD_ORDER.find(old_mood):
		play_sfx(&"mood_up")
	else:
		play_sfx(&"mood_down")


func _on_time_changed(day: int, minutes: int) -> void:
	var now: int = _clock_minutes(day, minutes)
	var step: float = float(TICK_EVERY_MINUTES)
	var crossed: bool = floori(now / step) > floori(_last_clock_minutes / step)
	_last_clock_minutes = now
	# The clock moves only in dialogues. A reset or a load is not a tick.
	if crossed and GameManager.state == GameManager.State.DIALOGUE:
		play_sfx(&"clock_tick")


static func _clock_minutes(day: int, minutes: int) -> int:
	return day * TimeManager.MINUTES_PER_DAY + minutes


func _on_state_changed(new_state: int, old_state: int) -> void:
	if new_state == GameManager.State.DIALOGUE and old_state == GameManager.State.EXPLORATION:
		play_sfx(&"dialogue_open")
	if new_state == GameManager.State.DIALOGUE:
		_duck(DIALOGUE_DUCK_DB, DUCK_DOWN_SECONDS)
	elif old_state == GameManager.State.DIALOGUE:
		_duck(0.0, DUCK_UP_SECONDS)
	if new_state == GameManager.State.MAIN_MENU:
		# Back to the main menu: the main scene loads again (D58), and its zones
		# start their sounds again from the start. The old sounds stop quickly.
		for source: Object in _place_players.keys():
			stop_place_sound(source, MENU_FADE_SECONDS)


# One AudioEffectAmplify at the end of each ducked bus. Added in code, so the
# bus layout file does not change.
func _add_duck_effects() -> void:
	for bus_name: StringName in DUCKED_BUSES:
		var index: int = AudioServer.get_bus_index(bus_name)
		if index < 0:
			continue
		var amplify := AudioEffectAmplify.new()
		amplify.volume_db = 0.0
		AudioServer.add_bus_effect(index, amplify)
		_duck_effects.append(amplify)


func _duck(target_db: float, seconds: float) -> void:
	if _duck_tween:
		_duck_tween.kill()
		_duck_tween = null
	if _duck_effects.is_empty():
		return
	# The tween gets its tweeners at once (D21).
	_duck_tween = create_tween().set_parallel(true)
	for amplify: AudioEffectAmplify in _duck_effects:
		_duck_tween.tween_property(amplify, "volume_db", target_db, seconds)


# True while the player is in the game (not in a menu, not paused).
func _is_playing() -> bool:
	return GameManager.state == GameManager.State.EXPLORATION 			or GameManager.state == GameManager.State.DIALOGUE


func _apply_mood(mood: String, instant: bool) -> void:
	var volumes: Dictionary = MOOD_VOLUMES_DB.get(mood, { })
	if _tween:
		_tween.kill()
	if _players.is_empty() or instant:
		for stem_name: String in _players:
			_players[stem_name].volume_db = volumes.get(stem_name, SILENT_DB)
		return
	# Make the tween only now, when it surely gets tweeners (D21).
	_tween = create_tween().set_parallel(true)
	for stem_name: String in _players:
		var target_db: float = volumes.get(stem_name, SILENT_DB)
		_tween.tween_property(_players[stem_name], "volume_db", target_db, FADE_SECONDS)
