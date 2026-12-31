# ==============================================================================
#  EMOTION CHAIN  (component)
# ==============================================================================
#  TASK
#    1. Mood -> self_perception. Bright and storm push it up, overcast and
#       fog push it down (storm and fog twice as much). In clear it goes
#       back towards 0.
#    2. Self_perception -> dereism. Far from 0 (past self_gate) dereism goes
#       up. Near 0 it goes down. This is the gate between a changed mood and
#       the loss of contact with reality.
#    3. Echoes -> paranoia. The echoes seen since the last step make
#       paranoia go up (more with a higher Distortion). No echo: it goes down.
#       Two ways to count them (echoes_from_spots):
#       - off (today): Distortion 1 to 3 at the end of the dialogue counts as
#         one echo seen, because the levels have no EchoSpot yet;
#       - on: only the echoes that the player really saw (EchoSpot calls
#         add_seen_echo()).
#    4. Paranoia -> energy. Paranoia pushes energy further to the side the
#       player is on (bright / storm = up, overcast / fog = down). This loop
#       keeps the player in fog or storm.
#
#  HOW TO USE
#    One node in scenes/world/main.tscn (the lead adds it). The speeds are
#    Inspector fields. They are placeholders: tune them with the writers.
#
#  SIGNALS IT SENDS
#    - step_done(note) : after each step. note says what changed (debug).
#
#  SIGNALS IT LISTENS TO
#    - GameManager.state_changed : the end of a dialogue.
#
#  RULES
#    - It changes the axes only with EmotionManager.shift(), like EmotionImpact.
#    - It waits one frame after the dialogue, so the pushes of the characters
#      (EmotionImpact AFTER) come first.
#    - A pause in the middle of a dialogue is not its end.
#
#  NOTE
#    It reads the axes with EmotionManager.debug_get_axis(), the only getter
#    that exists today (EmotionImpact does the same). The EmotionManager
#    should get a public getter for one axis.
#    The echoes (T11) do not exist yet.
# ==============================================================================
class_name EmotionChain
extends Node
## One step of the chain of the hidden axes at the end of each dialogue.

const MOOD_LEVEL: Dictionary = { "fog": -2, "overcast": -1, "clear": 0, "bright": 1, "storm": 2 }

## Sent after each step. note says what changed.
signal step_done(note: String)

## How much one mood level moves self_perception (storm and fog: twice).
@export_range(0.0, 1.0, 0.01) var self_step: float = 0.12
## In clear: how much self_perception goes back towards 0.
@export_range(0.0, 1.0, 0.01) var self_back: float = 0.1
## Past this distance from 0, self_perception makes dereism go up.
@export_range(0.0, 1.0, 0.01) var self_gate: float = 0.4
## How much dereism goes up or down in one step.
@export_range(0.0, 1.0, 0.01) var dereism_step: float = 0.15
## On: dereism goes up only in fog and storm. Off: in any mood (version of 22/11).
@export var dereism_only_fog_storm: bool = true
## Paranoia up with echoes, at Distortion 3 (Distortion 1: one third).
@export_range(0.0, 1.0, 0.01) var paranoia_per_echo: float = 0.2
## On: count only the echoes really seen (EchoSpot). Off: Distortion 1 to 3 stands for them.
@export var echoes_from_spots: bool = false
## Paranoia down with no echo.
@export_range(0.0, 1.0, 0.01) var paranoia_back: float = 0.1
## How much paranoia pushes energy (times paranoia).
@export_range(0.0, 1.0, 0.01) var paranoia_to_energy: float = 0.15
## Test only: write each step in the Output panel.
@export var print_steps: bool = true

## What the last step changed (debug).
var last_note: String = ""

## The Distortion levels of the echoes seen since the last step (EchoSpot).
var _echoes_seen: Array[int] = []
## +1 = bright / storm side, -1 = overcast / fog side. Starts like the EmotionManager.
var _side: int = -1


func _ready() -> void:
	add_to_group(&"emotion_chain")
	GameManager.state_changed.connect(_on_state_changed)


func _on_state_changed(new_state: GameManager.State, old_state: GameManager.State) -> void:
	if old_state != GameManager.State.DIALOGUE:
		return
	if new_state == GameManager.State.DIALOGUE or new_state == GameManager.State.PAUSED:
		return
	step.call_deferred() # After the pushes of the characters.


## An EchoSpot calls this (call_group) when the player saw its Echo.
func add_seen_echo(level: int) -> void:
	_echoes_seen.append(level)


## One step of the chain. Public, so a test or a debug button can call it.
func step() -> void:
	var notes: PackedStringArray = []
	var level: int = MOOD_LEVEL.get(EmotionManager.get_mood(), 0)
	# 1. mood -> self_perception
	var self_perception: float = EmotionManager.debug_get_axis("self_perception")
	var self_change: float = self_step * level
	if level == 0:
		self_change = move_toward(self_perception, 0.0, self_back) - self_perception
	_shift("self_perception", self_change, notes)
	# 2. self_perception -> dereism
	var far: bool = absf(EmotionManager.debug_get_axis("self_perception")) > self_gate
	var extreme: bool = EmotionManager.get_mood() == "fog" or EmotionManager.get_mood() == "storm"
	var rises: bool = far and (extreme or not dereism_only_fog_storm)
	_shift("dereism", dereism_step if rises else -dereism_step, notes)
	# 3. echoes -> paranoia
	var echo_levels: Array[int] = _echoes_seen.duplicate()
	_echoes_seen.clear()
	if not echoes_from_spots:
		echo_levels.clear()
		if EmotionManager.get_distortion() > 0:
			echo_levels.append(EmotionManager.get_distortion())
	if echo_levels.is_empty():
		_shift("paranoia", -paranoia_back, notes)
	else:
		var rise: float = 0.0
		for echo_level: int in echo_levels:
			rise += paranoia_per_echo * echo_level / 3.0
		_shift("paranoia", rise, notes)
	# 4. paranoia -> energy, to the side the player is on
	_update_side()
	_shift("energy", paranoia_to_energy * EmotionManager.debug_get_axis("paranoia") * _side, notes)
	last_note = "chain: %s -> %s, Distortion %d. %s" % [
			_mood_name(level), EmotionManager.get_mood(), EmotionManager.get_distortion(),
			", ".join(notes) if not notes.is_empty() else "nothing changed"]
	if print_steps:
		print(last_note)
	step_done.emit(last_note)


# Same side as the EmotionManager formula: the sign of self_perception + energy,
# else the last side.
func _update_side() -> void:
	var direction: float = EmotionManager.debug_get_axis("self_perception") \
			+ EmotionManager.debug_get_axis("energy")
	if direction > 0.0:
		_side = 1
	elif direction < 0.0:
		_side = -1


# Shifts one axis and writes the real change (after the clamp) in notes.
func _shift(axis: String, amount: float, notes: PackedStringArray) -> void:
	var before: float = EmotionManager.debug_get_axis(axis)
	EmotionManager.shift(axis, amount)
	var change: float = EmotionManager.debug_get_axis(axis) - before
	if not is_zero_approx(change):
		notes.append("%s %+.2f" % [axis, change])


func _mood_name(level: int) -> String:
	for mood: String in MOOD_LEVEL:
		if MOOD_LEVEL[mood] == level:
			return mood
	return "?"
