# ==============================================================================
#  EMOTION IMPACT  (component)
# ==============================================================================
#  TASK
#    Give a character its own push on ONE hidden axis. The push happens every
#    time the player talks to the character, whatever the dialogue says.
#    Example: the barista gives energy +0.8, a love interest energy -0.3.
#
#  HOW TO USE IT
#    1. In the NPC scene, add a child node "EmotionImpact" (or instance
#       emotion_impact.tscn).
#    2. Set "Interaction" to the InteractionComponent of the NPC.
#    3. Choose the axis, the amount, the mode and the timing.
#    The dialogue files do not change. Their own shift() lines (one for each
#    answer) are added on top of this push.
#
#  MODES
#    - ADD    : always add "amount" (with its sign).
#    - FOLLOW : push the axis further where it already is. If the axis is
#               >= 0 it adds |amount|, if it is < 0 it removes |amount|.
#               Use it for a "±" character (it makes the current state worse).
#    - REGULATE : bring the player back towards clear. In bright or storm it
#               removes |amount|, in overcast or fog it adds |amount|, in
#               clear it does nothing. Use it for the barista.
#
#  TIMING (still to decide with the team, so both exist)
#    - DURING : the push comes a little at a time while the player talks,
#               but only AFTER the first answer of the player. The lines
#               before it (the click, the greeting) change nothing.
#               Then each dialogue line gives amount / steps, until the whole
#               amount is given. If the dialogue ends first, the rest is
#               given at the end. So the total is always "amount".
#    - AFTER  : the whole push comes when the dialogue ends.
#
#  ONE DIALOGUE CAN CHANGE THE AMOUNT
#    A line of the dialogue can carry the tag [#impact=0.2]. For this talk
#    only, the push uses 0.2 instead of "amount" (same axis, mode, timing).
#    Put the tag on the FIRST line, so it is read before any push.
#    Example: Roger gives 0.8, but the light car scene asks for 0.2.
#
#  SIGNALS IT LISTENS TO
#    - GameManager.dialogue_line_shown
#
#  MUST NOT
#    - Use get_parent(). It knows only the "interaction" field.
#    - Change an axis in another way than EmotionManager.shift().
#
#  NOTE
#    FOLLOW reads the axis with EmotionManager.debug_get_axis(), the only
#    getter that exists today. If FOLLOW stays in the game, EmotionManager
#    should get a public getter for one axis.
# ==============================================================================
@tool
class_name EmotionImpact
extends Node
## Pushes one hidden axis every time the player talks to this character.

enum Mode { ADD, FOLLOW, REGULATE }
enum Timing { DURING, AFTER }

## The InteractionComponent of this character. Its click starts the talk.
@export var interaction: InteractionComponent:
	set(value):
		interaction = value
		update_configuration_warnings()

## The hidden axis to push (see EmotionManager.AXES).
@export_enum("energy", "self_perception", "paranoia", "dereism") var axis: String = "energy"

## How much in total. In ADD the sign matters. In FOLLOW only the size matters.
@export_range(-1.0, 1.0, 0.05) var amount: float = 0.0

@export var mode: Mode = Mode.ADD

@export var timing: Timing = Timing.AFTER

## DURING only: in how many dialogue lines the push is split.
@export_range(1, 20) var steps: int = 4

var _talking: bool = false
var _talk_amount: float = 0.0  # "amount", or the [#impact=...] of this talk.
var _given: float = 0.0  # Size already given in this talk (DURING).
var _choice_shown: bool = false  # A line with answers was shown (DURING).
var _answered: bool = false  # The player chose the first answer (DURING).


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if interaction == null:
		push_warning("EmotionImpact '%s': set 'Interaction'." % name)
		return
	interaction.interacted.connect(_on_interacted)
	GameManager.state_changed.connect(_on_state_changed)
	GameManager.dialogue_line_shown.connect(_on_line)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if interaction == null:
		warnings.append("Set 'Interaction' to the InteractionComponent of this character.")
	return warnings


# --- Talk ---------------------------------------------------------------------

func _on_interacted() -> void:
	if is_zero_approx(amount):
		return
	_talking = true
	_talk_amount = amount
	_given = 0.0
	_choice_shown = false
	_answered = false


# One line of the dialogue was shown.
func _on_line(line: Variant) -> void:
	if not _talking:
		return
	_read_impact_tag(line)
	if timing != Timing.DURING:
		return
	if not _answered:
		# The first line after a line with answers comes after the choice.
		if _choice_shown:
			_answered = true
		else:
			if line is Object and not (line.get("responses") as Array).is_empty():
				_choice_shown = true
			return
	var total := absf(_talk_amount)
	var slice := minf(total / steps, total - _given)
	if slice <= 0.0:
		return
	_given += slice
	_push(slice)


func _on_state_changed(new_state: int, _old_state: int) -> void:
	if not _talking:
		return
	# A pause in the middle is not the end of the talk.
	if new_state == GameManager.State.DIALOGUE or new_state == GameManager.State.PAUSED:
		return
	_talking = false
	var rest := absf(_talk_amount) - _given
	if rest > 0.0:
		_push(rest)


# The tag [#impact=0.2] on a line changes the amount for this talk only.
func _read_impact_tag(line: Variant) -> void:
	if not (line is Object and line.has_method("get_tag_value")):
		return
	var value: String = line.get_tag_value("impact")
	if value.is_valid_float():
		_talk_amount = value.to_float()


# size is always positive. The sign comes from amount (ADD), the axis (FOLLOW)
# or the mood (REGULATE).
func _push(size: float) -> void:
	var sign_value: float = signf(_talk_amount)
	match mode:
		Mode.FOLLOW:
			sign_value = 1.0 if EmotionManager.debug_get_axis(axis) >= 0.0 else -1.0
		Mode.REGULATE:
			match EmotionManager.get_mood():
				EmotionManager.MOOD_BRIGHT, EmotionManager.MOOD_STORM:
					sign_value = -1.0
				EmotionManager.MOOD_OVERCAST, EmotionManager.MOOD_FOG:
					sign_value = 1.0
				_:
					return  # Clear: nothing to fix.
	EmotionManager.shift(axis, size * sign_value)
