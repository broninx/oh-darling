# ==============================================================================
#  DIALOGUE TRIGGER  (component)
# ==============================================================================
#  TASK
#    Starts a dialogue without a click: a thought of the MC, or a scene that
#    comes at the right moment. It waits for EXPLORATION, checks its
#    conditions, and then asks GameManager to open the dialogue.
#    Example: wake_up.dialogue when day 1 starts in the bedroom.
#
#  WHEN IT STARTS ("When")
#    LEVEL_START    Once, when its level is loaded. With "Radius" > 0, only if
#                   the player arrived near this node (a door destination).
#    PLAYER_ENTERS  When the player walks into "Radius" around this node.
#    EXPLORATION    When the conditions become true: at the level start,
#                   after each dialogue, and when the mood changes.
#    IDLE           After "Idle Seconds" of EXPLORATION with no dialogue.
#    MANUAL         Only when another script calls try_fire(). A door uses
#                   this for a thought before the player leaves (door.gd).
#
#  CONDITIONS (all must be true; an empty list means "any")
#    min_day, max_day The day is in this range (max_day 0 = no last day).
#    hours            The clock is in one of the ranges (TimeManager).
#    moods            The mood is one of these names (EmotionManager).
#    min_distortion   The Distortion level is this or higher.
#    required_events  All these events are true (EventManager).
#    blocked_events   None of these events is true.
#    These 7 are checked by a StoryCondition (data/story/story_condition.gd),
#    the same script that ConditionGate and the NPC rows use. The trigger
#    fills it from its fields at each check.
#    once_event       Not true yet. The trigger sets it when it starts the
#                     dialogue, so the dialogue comes only once. Add the event
#                     to data/events.json. Empty: it can come again.
#    skip_levels      The loaded level is not one of these scenes.
#
#  HOW TO USE IT
#    Add dialogue_trigger.tscn to a level (or to the main scene, for a
#    trigger in every level). Set "Dialogue", "Title", "When" and the
#    conditions. For LEVEL_START with a radius and for PLAYER_ENTERS, move
#    the node to the place.
#
#  WHY A RADIUS AND NOT AN AREA3D
#    One component has all five modes. Most modes need no shape, and an
#    Area3D without a shape shows a warning in the editor. A distance check
#    to the player each physics frame is cheap.
#
#  RULES
#    - It opens a dialogue only with GameManager.start_dialogue().
#    - It only reads the clock, the mood and the level. It changes only its
#      own once_event.
#    - It works only in EXPLORATION (D07).
#    - It does not use get_parent(). It finds the player in the group
#      "player" and the loader in the group "level_loader".
#    - A list field (PackedStringArray) has NO start value. Do not write
#      "= []": the export (Godot 4.7.2) then loses the values that a scene
#      sets, and the build ignores the moods and the events (D67). Do not
#      write "= PackedStringArray()": a @tool script then saves each empty
#      list in each scene (D82).
# ==============================================================================
# @tool: only for the dropdowns of the Inspector (_validate_property()).
@tool
class_name DialogueTrigger
extends Node3D
## Starts a dialogue when its conditions are true (no click).

enum When { LEVEL_START, PLAYER_ENTERS, EXPLORATION, IDLE, MANUAL }

## The dialogue to open.
@export var dialogue: DialogueResource:
	set(value):
		dialogue = value
		if Engine.is_editor_hint():
			notify_property_list_changed()  # The list of "title".
		update_configuration_warnings()
## The title in the dialogue file.
@export var title: String = "start":
	set(value):
		title = value
		update_configuration_warnings()
## What starts the check. See the banner.
@export var when: When = When.LEVEL_START
## Seconds to wait before the check (the door paint, the start screen).
@export_range(0.0, 10.0, 0.1, "suffix:s") var delay: float = 0.5
## LEVEL_START: the player must arrive this near (0 = anywhere).
## PLAYER_ENTERS: the size of the zone. Measured on the ground (X and Z).
@export_range(0.0, 50.0, 0.1, "suffix:m") var radius: float = 0.0
## IDLE: the time in EXPLORATION with no dialogue.
@export_range(1.0, 600.0, 1.0, "suffix:s") var idle_seconds: float = 120.0

@export_group("Conditions")
## The first day on which the trigger can start.
@export_range(1, 99) var min_day: int = 1
## The last day on which the trigger can start. 0: no last day.
@export_range(0, 99) var max_day: int = 0
## Each item is (first hour, end hour), as in Door. Empty: any time.
@export var hours: Array[Vector2i] = []
## Mood names, for example "fog". Empty: any mood.
@export var moods: PackedStringArray
## The Distortion level must be this or higher. 0: any level.
@export_range(0, 3) var min_distortion: int = 0
## Events of data/events.json that must all be true.
@export var required_events: PackedStringArray:
	set(value):
		required_events = value
		update_configuration_warnings()
## Events of data/events.json that stop the trigger if one is true.
@export var blocked_events: PackedStringArray:
	set(value):
		blocked_events = value
		update_configuration_warnings()
## Set when the dialogue starts. If it is true, the trigger does nothing.
@export var once_event: String = "":
	set(value):
		once_event = value
		update_configuration_warnings()
## Level scenes where the trigger does nothing.
@export_file("*.tscn") var skip_levels: PackedStringArray

var _armed: bool = false  # LEVEL_START: waiting for EXPLORATION.
var _was_inside: bool = false
var _idle_time: float = 0.0
var _check_id: int = 0
var _condition: StoryCondition
var _warned_moods: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		# In the editor the script only gives the dropdowns of the Inspector.
		set_process(false)
		set_physics_process(false)
		return
	set_physics_process(when == When.PLAYER_ENTERS)
	set_process(when == When.IDLE)
	if when == When.MANUAL:
		return
	GameManager.state_changed.connect(_on_state_changed)
	if when == When.EXPLORATION:
		EmotionManager.mood_changed.connect(_on_mood_changed)
	if when == When.LEVEL_START or when == When.EXPLORATION:
		# The loader moves the player after the level enters the tree.
		_check_later()


## True if the conditions are true now and the game is in EXPLORATION.
func can_fire() -> bool:
	if dialogue == null or GameManager.state != GameManager.State.EXPLORATION:
		return false
	if not once_event.is_empty() and EventManager.check_event(once_event):
		return false
	var condition: StoryCondition = _get_condition()
	# Mood names, but no name that exists: the trigger never starts.
	if not moods.is_empty() and condition.moods == 0:
		return false
	if not condition.is_met():
		return false
	return not _is_in_skipped_level()


## Opens the dialogue if can_fire() is true. Returns true if it opened it.
func try_fire() -> bool:
	if not can_fire():
		return false
	if not once_event.is_empty():
		EventManager.set_event(once_event)
	_idle_time = 0.0
	GameManager.start_dialogue(dialogue, title)
	return true


func _process(delta: float) -> void:
	if GameManager.state != GameManager.State.EXPLORATION:
		return
	_idle_time += delta
	if _idle_time >= idle_seconds:
		_idle_time = 0.0
		try_fire()


func _physics_process(_delta: float) -> void:
	var inside: bool = _is_player_near()
	if inside and not _was_inside:
		_check_later()
	_was_inside = inside


func _on_state_changed(new_state: int, _old_state: int) -> void:
	if new_state != GameManager.State.EXPLORATION:
		_idle_time = 0.0
		return
	if when == When.EXPLORATION or (when == When.LEVEL_START and _armed):
		_check_later()


func _on_mood_changed(_new_mood: String, _old_mood: String) -> void:
	_check_later()


# Waits for "delay", then checks. A newer request replaces an older one.
func _check_later() -> void:
	_check_id += 1
	var my_id: int = _check_id
	await get_tree().create_timer(delay).timeout
	if my_id != _check_id or not is_inside_tree():
		return
	match when:
		When.LEVEL_START:
			# The place is checked once, where the player arrived.
			if not _armed and radius > 0.0 and not _is_player_near():
				_stop_listening()
				return
			# Not in EXPLORATION yet (the main menu): wait for it.
			_armed = GameManager.state != GameManager.State.EXPLORATION
			if not _armed:
				try_fire()
				_stop_listening()
		When.PLAYER_ENTERS:
			if _is_player_near():
				try_fire()
		_:
			try_fire()


func _stop_listening() -> void:
	if GameManager.state_changed.is_connected(_on_state_changed):
		GameManager.state_changed.disconnect(_on_state_changed)


# The conditions of this trigger as one StoryCondition. Filled at each check,
# so a change of a field at runtime counts.
func _get_condition() -> StoryCondition:
	if _condition == null:
		_condition = StoryCondition.new()
	_condition.min_day = min_day
	_condition.max_day = max_day
	_condition.hours = hours
	_condition.moods = _get_mood_flags()
	_condition.min_distortion = min_distortion
	_condition.required_events = required_events
	_condition.blocked_events = blocked_events
	return _condition


# The mood names as the flags of StoryCondition (bit 0 = "fog").
func _get_mood_flags() -> int:
	var flags: int = 0
	for mood: String in moods:
		var index: int = StoryCondition.MOOD_NAMES.find(mood)
		if index >= 0:
			flags |= 1 << index
		elif not _warned_moods:
			_warned_moods = true
			push_warning("DialogueTrigger %s: '%s' is not a mood name." % [name, mood])
	return flags


func _is_in_skipped_level() -> bool:
	if skip_levels.is_empty():
		return false
	var loader: Node = get_tree().get_first_node_in_group(&"level_loader")
	if loader == null or not loader.has_method(&"get_current_path"):
		return false
	return skip_levels.has(str(loader.call(&"get_current_path")))


func _is_player_near() -> bool:
	if radius <= 0.0:
		return true
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var offset: Vector3 = player.global_position - global_position
	return Vector2(offset.x, offset.z).length() <= radius


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if dialogue == null:
		warnings.append("Set 'Dialogue'.")
	if when == When.PLAYER_ENTERS and radius <= 0.0:
		warnings.append("PLAYER_ENTERS needs a 'Radius' above 0.")
	if not InspectorHints.has_title(dialogue, title):
		warnings.append("The title '%s' is not in the file of 'Dialogue'." % title)
	var events: PackedStringArray = required_events + blocked_events
	events.append(once_event)
	for event_id: String in InspectorHints.get_unknown_events(events):
		warnings.append("Unknown event '%s'. It is not in data/events.json." % event_id)
	return warnings


# The Inspector shows the event fields, "moods" and "title" as dropdowns (see
# InspectorHints). The titles come from the file in "dialogue".
func _validate_property(property: Dictionary) -> void:
	if not Engine.is_editor_hint():
		return
	match String(property.name):
		"required_events", "blocked_events":
			InspectorHints.choose_many(property, InspectorHints.get_event_names())
		"once_event":
			InspectorHints.choose_one(property, InspectorHints.get_event_names())
		"moods":
			InspectorHints.choose_many(property, InspectorHints.get_mood_names())
		"title":
			InspectorHints.choose_one(property, InspectorHints.get_titles(dialogue))
