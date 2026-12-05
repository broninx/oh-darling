# ==============================================================================
#  MUSIC ZONE  (component)
# ==============================================================================
#  TASK
#    Play the music of a place (the town outside) while the player is in the
#    zone, on the "Music" bus. It can have a second track for the night.
#    A track can start later when the player comes back to the place
#    (return_from_seconds). With 0 (the default) it starts from the
#    beginning each time.
#
#  TWO KINDS OF TRACK
#    - An OGG file (the day music of the town). The loop goes from
#      loop_from_seconds to the end of the file. This node sets "loop" and
#      "loop_offset" of the stream, so the import settings stay at their
#      defaults.
#    - An AudioStreamSynchronized (the night music, audio/music/night.tres).
#      Its layers play in exact sync. Each layer is a WAV with the same intro
#      and its own section, with a loop marker from the end of the intro.
#      "mood_layers" says which layer is heard in each mood. A mood change
#      crossfades the layers (layer_fade_seconds), at the same position.
#
#  HOW TO USE
#    1. Add music_zone.tscn to a level scene.
#    2. Give the instance one or more CollisionShape3D children (one large box
#       for a level).
#    3. Set the streams and the times. Put the times on a bar line: a loop
#       that is a few ms off makes the beat stumble.
#
#  WHAT IT DOES
#    - It finds the player with the group "player".
#    - AudioManager plays the music (play_place_sound / stop_place_sound), not
#      this node. So the music fades out slowly after a door loads another
#      level, and day and night crossfade.
#    - A static list remembers the tracks that played once in this session,
#      also after the level is loaded again.
#    - It does not take mouse clicks (input_ray_pickable is off).
#
#  LISTENS TO
#    - TimeManager.time_changed (day and night)
#    - EmotionManager.mood_changed (the layers)
#
#  MUST NOT
#    - Change game data or the game state. It only asks for music.
#    - Use get_parent().
# ==============================================================================
class_name MusicZone
extends Area3D
## Plays the music of a place: an intro the first time, then an endless loop.

const MUSIC_BUS: StringName = &"Music"
const SILENT_DB: float = -60.0

@export_group("Day")
## The music file of the day.
@export var stream: AudioStream
## OGG only: the start of the part that repeats. It repeats to the end of the file.
@export_range(0.0, 600.0, 0.0001, "suffix:s") var loop_from_seconds: float = 0.0
## Where the day music starts when the player comes back (after the intro).
@export_range(0.0, 600.0, 0.0001, "suffix:s") var return_from_seconds: float = 0.0

@export_group("Night")
## Optional. Plays instead of "stream" between night_from_hour and night_to_hour.
@export var night_stream: AudioStream
## Where the night music starts when the player comes back (after the intro).
@export_range(0.0, 600.0, 0.0001, "suffix:s") var night_return_from_seconds: float = 0.0
@export_range(0, 23) var night_from_hour: int = 19
@export_range(0, 23) var night_to_hour: int = 6

@export_group("Mood layers")
## For an AudioStreamSynchronized: the layer that is heard in each mood.
## A mood that is not in the list keeps the layer that plays.
@export var mood_layers: Dictionary[String, int] = { }
@export_range(0.1, 15.0, 0.1, "suffix:s") var layer_fade_seconds: float = 4.0

@export_group("Volume")
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db: float = 0.0
@export_range(0.0, 15.0, 0.1, "suffix:s") var fade_in_seconds: float = 2.0
@export_range(0.1, 15.0, 0.1, "suffix:s") var fade_out_seconds: float = 6.0

# The tracks (resource paths) that played once in this game session.
static var _played: Dictionary[String, bool] = { }

var _inside: bool = false
var _current: AudioStream
var _layer_tween: Tween


func _ready() -> void:
	input_ray_pickable = false
	var ogg := stream as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = true
		ogg.loop_offset = loop_from_seconds
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	TimeManager.time_changed.connect(_on_time_changed)
	EmotionManager.mood_changed.connect(_on_mood_changed)


func _exit_tree() -> void:
	# The level is removed (a door to another level): fade out slowly.
	if _inside:
		_inside = false
		_current = null
		AudioManager.stop_place_sound(self, fade_out_seconds)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not _inside:
		_inside = true
		_play(_wanted_stream())


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and _inside:
		_inside = false
		_current = null
		AudioManager.stop_place_sound(self, fade_out_seconds)


func _on_time_changed(_day: int, _minutes: int) -> void:
	var wanted: AudioStream = _wanted_stream()
	if _inside and wanted != _current:
		_play(wanted) # AudioManager crossfades the old track and the new one.


func _on_mood_changed(new_mood: String, _old_mood: String) -> void:
	if _inside and _current is AudioStreamSynchronized:
		_set_layers(_current as AudioStreamSynchronized, new_mood, false)


func _wanted_stream() -> AudioStream:
	if night_stream != null and TimeManager.is_between(night_from_hour, night_to_hour):
		return night_stream
	return stream


func _play(track: AudioStream) -> void:
	_current = track
	if track == null:
		return
	var from: float = 0.0
	if _played.has(track.resource_path):
		from = night_return_from_seconds if track == night_stream else return_from_seconds
	_played[track.resource_path] = true
	var layered := track as AudioStreamSynchronized
	if layered != null:
		_set_layers(layered, EmotionManager.get_mood(), true)
	AudioManager.play_place_sound(self, track, volume_db, fade_in_seconds, MUSIC_BUS, from)


# Turns on the layer of the mood and turns off the others. The fade changes
# the linear volume, so it sounds even (see AudioManager._fade()).
func _set_layers(layered: AudioStreamSynchronized, mood: String, instant: bool) -> void:
	if not mood_layers.has(mood):
		return
	var wanted: int = mood_layers[mood]
	if _layer_tween:
		_layer_tween.kill()
		_layer_tween = null
	if instant:
		for i: int in layered.stream_count:
			layered.set_sync_stream_volume(i, 0.0 if i == wanted else SILENT_DB)
		return
	# The tween surely gets tweeners: stream_count is 1 or more (D21).
	if layered.stream_count == 0:
		return
	_layer_tween = create_tween().set_parallel(true)
	for i: int in layered.stream_count:
		var from: float = db_to_linear(layered.get_sync_stream_volume(i))
		var to: float = 1.0 if i == wanted else 0.0
		_layer_tween.tween_method(_set_layer_volume.bind(layered, i), from, to, layer_fade_seconds)


func _set_layer_volume(linear: float, layered: AudioStreamSynchronized, index: int) -> void:
	layered.set_sync_stream_volume(index, maxf(linear_to_db(maxf(linear, 0.00001)), SILENT_DB))
