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
#  TIMING (still to decide with the team, so all three exist)
#    - DURING : the push comes a little at a time while the player talks,
#               but only AFTER the first answer of the player. The lines
#               before it (the click, the greeting) change nothing.
#               Then each dialogue line gives amount / steps, until the whole
#               amount is given. If the dialogue ends first, the rest is
#               given at the end. So the total is always "amount".
#    - AFTER  : the whole push comes when the dialogue ends.
#    - LINES  : the push comes ONLY on the lines of this character (the lines
#               that start with "character_name:"). Each line gives an equal
#               part. Narration, MC lines and answers give nothing.
#               [#push=0.3] on a line: that line gives 0.3, the other lines
#               of the character share the rest. [#push=0] = nothing.
#
#  THE DIALOGUE CAN DECIDE EVERYTHING (any timing, no Inspector change)
#    If the dialogue has at least one [#push] tag, ONLY the lines with the
#    tag give a push. The timing in the Inspector is not used.
#      [#impact=0.75] on the first line : the total for this talk
#      [#push]                          : this line gives an equal part
#      [#push=0.25]                     : this line gives 0.25
#    The lines with [#push] share in equal parts what the [#push=...]
#    lines do not take. Example: total 0.75, three lines with [#push] and
#    one with [#push=0.15]: 0.15 + 0.2 + 0.2 + 0.2.
#    The dialogue branches, so the number of lines still to come is a guess
#    (DialogueLineCounter, the average of the branches). The guess is made
#    again at each line, and the rest is given at the end: the total is
#    always the amount.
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
#  DEBUG
#    Every push is written in debug_log (the debug panel shows it, F1) and in
#    the Output panel: who, which line, how much, why, and the total so far.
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
enum Timing { DURING, AFTER, LINES }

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

@export var timing: Timing = Timing.AFTER:
	set(value):
		timing = value
		update_configuration_warnings()

## DURING only: in how many dialogue lines the push is split.
@export_range(1, 20) var steps: int = 4

## LINES only: the name of this character in the .dialogue files, as it is
## written before the ":" (for example "Roger").
@export var character_name: String = "":
	set(value):
		character_name = value
		update_configuration_warnings()

## DEBUG: the last pushes of ALL EmotionImpact nodes. The debug panel shows it.
static var debug_log: Array[String] = []
const DEBUG_LOG_SIZE: int = 10

var _talking: bool = false
var _talk_amount: float = 0.0  # "amount", or the [#impact=...] of this talk.
var _given: float = 0.0  # Size already given in this talk (DURING).
var _choice_shown: bool = false  # A line with answers was shown (DURING).
var _answered: bool = false  # The player chose the first answer (DURING).
var _counter: DialogueLineCounter  # Guesses the lines still to come.
var _tag_mode: bool = false  # The dialogue has [#push] tags: only they push.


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
	if timing == Timing.LINES and character_name.strip_edges() == "":
		warnings.append("Timing LINES: set 'Character Name' (the name before ':' in the dialogue).")
	return warnings


# --- Talk ---------------------------------------------------------------------

func _on_interacted() -> void:
	# No check on amount: the dialogue can give the total with [#impact=...].
	_talking = true
	_talk_amount = amount
	_given = 0.0
	_choice_shown = false
	_answered = false
	_counter = null
	_tag_mode = false
	var resource: Resource = interaction.dialogue_resource
	if resource == null:
		return
	# First walk from the title: it finds the imported files and the tags.
	var name_to_count: String = character_name.strip_edges() if timing == Timing.LINES else ""
	_counter = DialogueLineCounter.new(name_to_count)
	_counter.count_from(resource, interaction.dialogue_title)
	if _counter.found_tags:
		_tag_mode = true
		if name_to_count != "":  # Count only the tagged lines.
			_counter = DialogueLineCounter.new("")
			_counter.count_from(resource, interaction.dialogue_title)
	elif timing != Timing.LINES:
		_counter = null
	var how: String = "[#push] tags" if _tag_mode else Timing.keys()[timing]
	_log("%s: talk starts. Total %+.2f (%s), %s, %s" % [
			_who(), amount, axis, Mode.keys()[mode], how])


# One line of the dialogue was shown.
func _on_line(line: Variant) -> void:
	if not _talking:
		return
	_read_impact_tag(line)
	if _tag_mode or timing == Timing.LINES:
		_on_line_lines(line)
		return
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
	_push(slice, "DURING, 1/%d" % steps)


# An equal part on each [#push] line (or line of the character in LINES),
# or the value of [#push=...].
func _on_line_lines(line: Variant) -> void:
	if _counter == null or not line is Object:
		return
	var total := absf(_talk_amount)
	var left: float = total - _given
	if left <= 0.0:
		return
	var tags: PackedStringArray = line.get("tags") if line.get("tags") != null else PackedStringArray()
	var slice: float = DialogueLineCounter.read_push(tags)
	if is_nan(slice):
		if _tag_mode or str(line.get("character")) != character_name.strip_edges():
			return  # No tag (tag mode), or not this character (LINES).
		slice = DialogueLineCounter.EQUAL_PART
	var why: String = "[#push=%.2f]" % slice
	if slice == DialogueLineCounter.EQUAL_PART:
		# ahead.x = equal-part lines still to come, ahead.y = [#push=...] still to come.
		var ahead: Vector2 = _counter.count_after(line)
		slice = maxf(left - ahead.y, 0.0) / (1.0 + ahead.x)
		why = "equal part, ~%.1f more to come" % ahead.x
		if ahead.y > 0.0:
			why += " + %.2f fixed" % ahead.y
	slice = minf(slice, left)
	if slice <= 0.0:
		return
	_given += slice
	_push(slice, "%s \"%s\"" % [why, _short(str(line.get("text")))])


func _on_state_changed(new_state: int, _old_state: int) -> void:
	if not _talking:
		return
	# A pause in the middle is not the end of the talk.
	if new_state == GameManager.State.DIALOGUE or new_state == GameManager.State.PAUSED:
		return
	_talking = false
	var rest := absf(_talk_amount) - _given
	if rest > 0.0:
		_given += rest
		_push(rest, "end of the talk (the rest)")
	_log("%s: talk ends. Given %.2f of %.2f" % [_who(), _given, absf(_talk_amount)])


# The tag [#impact=0.2] on a line changes the amount for this talk only.
func _read_impact_tag(line: Variant) -> void:
	if not (line is Object and line.has_method("get_tag_value")):
		return
	var value: String = line.get_tag_value("impact")
	if value.is_valid_float():
		_talk_amount = value.to_float()
		_log("%s: [#impact=%s] total for this talk %+.2f" % [_who(), value, _talk_amount])


# size is always positive. The sign comes from amount (ADD), the axis (FOLLOW)
# or the mood (REGULATE).
func _push(size: float, why: String = "") -> void:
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
					_log("%s: REGULATE in clear, no push (%s)" % [_who(), why])
					return  # Clear: nothing to fix.
	EmotionManager.shift(axis, size * sign_value)
	_log("%s: %s %+.3f  %s  [%.2f / %.2f]" % [
			_who(), axis, size * sign_value, why, _given, absf(_talk_amount)])


# --- Debug --------------------------------------------------------------------

static func _add_log(text: String) -> void:
	debug_log.append(text)
	while debug_log.size() > DEBUG_LOG_SIZE:
		debug_log.pop_front()


func _log(text: String) -> void:
	if not OS.is_debug_build():
		return
	_add_log(text)
	print("[EmotionImpact] ", text)


# A name for the log: the character name, or the NPC scene.
func _who() -> String:
	if character_name.strip_edges() != "":
		return character_name.strip_edges()
	return str(owner.name) if owner != null else str(name)


func _short(text: String) -> String:
	return text if text.length() <= 28 else text.left(26) + "..."
