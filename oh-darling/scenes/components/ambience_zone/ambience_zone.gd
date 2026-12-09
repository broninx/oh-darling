# ==============================================================================
#  AMBIENCE ZONE  (component)
# ==============================================================================
#  TASK
#    Play a looped background sound (room tone, street, café) while the player
#    is in the zone. The sound fades in slowly when the player comes in and
#    fades out slowly when the player goes out. It can have a second sound
#    for the night.
#
#  HOW TO USE
#    1. Add ambience_zone.tscn to a level scene.
#    2. Give the instance one or more CollisionShape3D children. One large
#       box is enough for a level with one sound. A level with more places
#       (the Town Hall floors and the archive) has one zone for each sound.
#    3. Set "stream". Set "night_stream" if the place sounds different at night.
#    The files are in res://audio/ambience/. They have a loop marker, so they
#    loop with the default import settings.
#
#  WHAT IT DOES
#    - It finds the player with the group "player".
#    - AudioManager plays the sound (play_place_sound / stop_place_sound),
#      not this node. So the fade-out goes on after a door loads another
#      level and this zone is gone, and the two places crossfade.
#    - When the clock moves into or out of the night hours, it asks for the
#      other sound. The clock moves only in dialogues (D18).
#    - It does not take mouse clicks (input_ray_pickable is off).
#
#  LISTENS TO
#    - TimeManager.time_changed
#
#  MUST NOT
#    - Change game data or the game state. It only asks for a sound.
#    - Use get_parent().
# ==============================================================================
class_name AmbienceZone
extends Area3D
## Plays a looped background sound while the player is in the zone.

## The sound of the place.
@export var stream: AudioStream
## Optional. Plays instead of "stream" between night_from_hour and night_to_hour.
@export var night_stream: AudioStream
@export_range(0, 23) var night_from_hour: int = 19
@export_range(0, 23) var night_to_hour: int = 6
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume_db: float = 0.0
## The fade when the player comes in (and between day and night).
@export_range(0.1, 15.0, 0.1, "suffix:s") var fade_in_seconds: float = 4.0
## The fade when the player goes out (or a door loads another level).
@export_range(0.1, 15.0, 0.1, "suffix:s") var fade_out_seconds: float = 6.0

var _inside: bool = false


func _ready() -> void:
	input_ray_pickable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	TimeManager.time_changed.connect(_on_time_changed)


func _exit_tree() -> void:
	# The level is removed (a door to another level): fade out slowly.
	if _inside:
		_inside = false
		AudioManager.stop_place_sound(self, fade_out_seconds)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not _inside:
		_inside = true
		AudioManager.play_place_sound(self, _wanted_stream(), volume_db, fade_in_seconds)


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player") and _inside:
		_inside = false
		AudioManager.stop_place_sound(self, fade_out_seconds)


func _on_time_changed(_day: int, _minutes: int) -> void:
	# Same sound: AudioManager only keeps the volume. Another sound: crossfade.
	if _inside:
		AudioManager.play_place_sound(self, _wanted_stream(), volume_db, fade_in_seconds)


func _wanted_stream() -> AudioStream:
	if night_stream != null and TimeManager.is_between(night_from_hour, night_to_hour):
		return night_stream
	return stream
