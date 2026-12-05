# ==============================================================================
#  AUDIO MANAGER  (autoload)
# ==============================================================================
#  TASK
#    Play the layered soundtrack (GDD: "Procedural Audio"). All stems play at
#    the same time, in a loop. The mood decides the VOLUME of each stem.
#    The player hears the mood change before they understand it.
#    Play the short sound effects (SFX) on the "SFX" bus.
#
#  OWNS
#    - One AudioStreamPlayer for each stem
#    - The table MOOD_VOLUMES_DB (how loud each stem is in each mood)
#    - One AudioStreamPlayer for each sound effect in SFX_PATHS
#
#  SOUND EFFECTS
#    - ui_click       the balloon plays it (a choice, CONTINUE)
#    - dialogue_open  when the state goes from EXPLORATION to DIALOGUE
#    - mood_up        the mood moves toward bright / storm
#    - mood_down      the mood moves toward overcast / fog
#    - clock_tick     the clock passes a full or half hour (game time)
#                     during a dialogue. One tick, also for a long jump.
#    - Day-1 sounds. The dialogues play them with play_sfx():
#      alarm_clock (wake_up), tape_click, tape_hiss, tape_rewind and
#      answering_beep (answering machine), phone_ring (calling Mum),
#      spray_can, metal_scrape and laugh_loud (Roger at the Mayor's car),
#      tower_clock (late for work), shop_bell (Neon Padma door).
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
}
## Volume change in dB for some sound effects. The others play at 0 dB.
const SFX_VOLUME_DB: Dictionary[StringName, float] = {
	&"dialogue_open": 3.0,
}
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
var _tween: Tween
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
	player.play(SFX_START_SECONDS.get(sfx_name, 0.0))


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
