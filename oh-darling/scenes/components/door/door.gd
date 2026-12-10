# ==============================================================================
#  DOOR
# ==============================================================================
#  TASK
#    A clickable door. A valid click moves the player to "destination".
#    If "destination_scene" is set, the door first asks the LevelLoader to
#    load that level (for example the town -> the pub interior).
#    Without it, the door asks the LevelLoader to move the player. Both use
#    the paint transition, if the scene has one (a short delay).
#    The click rules (range, EXPLORATION only, block()) come from the
#    InteractionComponent of the item prefab. This script adds only the move.
#
#  HOW TO USE IT
#    Add an instance of door.tscn to the level. Set "Destination" (a world
#    position, where the player stands after the click). For a door to
#    another level, set "Destination Scene" too. Leave it empty for stairs
#    and doors inside the same level.
#    The default mesh is a visible door panel. For a door that is part of a
#    building model, turn on Editable Children and give MeshInstance3D a box
#    with an invisible material. The overlay still shows on hover.
#    For a place with opening hours, add the hours to "Open Hours" and set
#    "Closed Dialogue". Outside the hours a click does not move the player.
#    It starts the dialogue (for example a card with the opening time).
#
#  A DOOR THAT THE STORY CLOSES
#    The group "Open When" has the rules of the door. All must be true (AND).
#    A field with its default value is ignored.
#      - Open Hours      : (first hour, end hour). One true range is enough.
#      - Min Day, Max Day: the days on which the door is open. Max Day 0 =
#                          no last day.
#      - Required Events : events of data/events.json that must all be true
#                          (for example "the Mayor gave the key").
#      - Blocked Events  : if one of these events is true, the door is closed.
#    The door has one "Closed Dialogue" for all the rules. If the door can be
#    closed for more than one reason, the dialogue file chooses the text with
#    "if" lines (the hour, the day, an event).
#
#  A THOUGHT BEFORE THE PLAYER LEAVES
#    Add a DialogueTrigger with "When" = MANUAL as a child of the door. When
#    the door is open and the trigger's conditions are true, a click first
#    opens its dialogue. When the dialogue ends, the door moves the player.
#    The thought does not block the door. Example: home_interior.tscn,
#    HomeExit/FrontDoorThought (front_door.dialogue).
#
#  SOUND
#    Each door plays "door_open" (AudioManager) when it moves the player,
#    also the stairs.
#    A door can also have "open_sfx" (for example "shop_bell" on the two pub
#    doors). It plays at the click on an open door, before a leave thought,
#    so the bell rings when the door opens, not when the thought ends.
#    With "open_sfx_when_covered" on, it waits for the signal "covered" of
#    the LevelTransition: the sound plays when the paint fills the screen
#    (PubDoor, the way into the pub).
#
#  RULES
#    - It does not use get_parent(). It finds the player in the group "player"
#      and the loader in the group "level_loader".
#    - It only moves the player. It does not change the game state.
#    - It does not check the clock, the day or the events itself. It fills
#      a StoryCondition from its fields and asks is_met() (as ConditionGate
#      and DialogueTrigger do). It changes no manager.
#    - It opens the closed dialogue only with GameManager.start_dialogue().
# ==============================================================================
# @tool: only for the dropdowns (_validate_property()) and the yellow warnings
# (_get_configuration_warnings()) of the editor.
@tool
extends Node3D
## Moves the player to [member destination] when the door is clicked.

## Where the player stands after the click (world position).
@export var destination: Vector3 = Vector3.ZERO
## The level to load before the move. Empty: the player stays in this level.
@export_file("*.tscn") var destination_scene: String = ""

@export_group("Open When")
## When the door is open. Each item is (first hour, end hour), for example
## (17, 2) for 17:00 to 02:00. Empty: any time.
@export var open_hours: Array[Vector2i] = []:
	set(value):
		open_hours = value
		update_configuration_warnings()
## The first day on which the door is open.
@export_range(1, 99) var min_day: int = 1:
	set(value):
		min_day = value
		update_configuration_warnings()
## The last day on which the door is open. 0: no last day.
@export_range(0, 99) var max_day: int = 0:
	set(value):
		max_day = value
		update_configuration_warnings()
## Events of data/events.json that must all be true.
@export var required_events: PackedStringArray:
	set(value):
		required_events = value
		update_configuration_warnings()
## Events of data/events.json that close the door if one is true.
@export var blocked_events: PackedStringArray:
	set(value):
		blocked_events = value
		update_configuration_warnings()
## What a click starts when the door is closed. It tells why (for example
## the opening time).
@export var closed_dialogue: DialogueResource:
	set(value):
		closed_dialogue = value
		if Engine.is_editor_hint():
			notify_property_list_changed()  # The list of "closed_title".
		update_configuration_warnings()
@export var closed_title: String = "start":
	set(value):
		closed_title = value
		update_configuration_warnings()

@export_group("Sound")
## A second sound effect (an AudioManager name) when the open door is clicked,
## for example "shop_bell". Empty: only "door_open".
@export var open_sfx: StringName = &""
## On: open_sfx plays when the paint of the transition fills the screen,
## not at the click. Without a transition it plays at the click.
@export var open_sfx_when_covered: bool = false

# The rule of the group "Open When". Made once, filled at each check.
var _condition: StoryCondition

@onready var _interaction: InteractionComponent = $InteractionComponent


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # In the editor the script only gives the dropdowns.
	add_to_group("doors")
	_interaction.interacted.connect(_on_interacted)


func _on_interacted() -> void:
	if not is_open():
		if closed_dialogue != null:
			GameManager.start_dialogue(closed_dialogue, closed_title)
		return
	if not open_sfx.is_empty() and not open_sfx_when_covered:
		AudioManager.play_sfx(open_sfx)
	if await _play_leave_thought():
		return
	AudioManager.play_sfx(&"door_open")
	if not open_sfx.is_empty() and open_sfx_when_covered:
		_play_open_sfx_when_covered()
	if not destination_scene.is_empty():
		get_tree().call_group("level_loader", "change_level", destination_scene, destination)
		return
	# The loader moves the player under the paint of the transition.
	if get_tree().get_first_node_in_group("level_loader") != null:
		get_tree().call_group("level_loader", "move_player", destination)
		return
	# A scene without a LevelLoader (a test scene): an instant move.
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	player.global_position = destination
	var body := player as CharacterBody3D
	if body != null:
		body.velocity = Vector3.ZERO


# Opens the dialogue of a child DialogueTrigger (MANUAL), if its conditions
# are true, and waits for its end. Returns true if the player must not move
# (the game left EXPLORATION in another way, for example the main menu).
func _play_leave_thought() -> bool:
	for child: Node in get_children():
		var thought := child as DialogueTrigger
		if thought == null or thought.when != DialogueTrigger.When.MANUAL:
			continue
		if not thought.try_fire():
			continue
		while GameManager.state == GameManager.State.DIALOGUE \
				or GameManager.state == GameManager.State.PAUSED:
			await GameManager.state_changed
		return GameManager.state != GameManager.State.EXPLORATION
	return false


# The door is freed with its level under the paint, so the signal calls
# AudioManager directly, not a function of the door.
func _play_open_sfx_when_covered() -> void:
	var transition := get_tree().get_first_node_in_group("level_transition") as LevelTransition
	if transition == null or not transition.enabled:
		AudioManager.play_sfx(open_sfx)
		return
	transition.covered.connect(AudioManager.play_sfx.bind(open_sfx), CONNECT_ONE_SHOT)


## True if all the rules of the group "Open When" are true now.
func is_open() -> bool:
	return _get_condition().is_met()


# The fields of the group "Open When" as one StoryCondition.
func _get_condition() -> StoryCondition:
	if _condition == null:
		_condition = StoryCondition.new()
	_condition.min_day = min_day
	_condition.max_day = max_day
	_condition.hours = open_hours
	_condition.required_events = required_events
	_condition.blocked_events = blocked_events
	return _condition


# True if a field of the group "Open When" can close the door.
func _has_rule() -> bool:
	return not open_hours.is_empty() or min_day > 1 or max_day > 0 \
			or not required_events.is_empty() or not blocked_events.is_empty()


# The yellow warnings of the editor.
func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if closed_dialogue == null and _has_rule():
		warnings.append("The door can be closed, but it has no 'Closed Dialogue'. A click on the closed door does nothing.")
	if not InspectorHints.has_title(closed_dialogue, closed_title):
		warnings.append("The title '%s' is not in the file of 'Closed Dialogue'." % closed_title)
	if max_day > 0 and max_day < min_day:
		warnings.append("'Max Day' is smaller than 'Min Day', so the door is never open.")
	for event_id: String in InspectorHints.get_unknown_events(required_events + blocked_events):
		warnings.append("Unknown event '%s'. It is not in data/events.json." % event_id)
	return warnings


# The Inspector shows the event fields, "closed_title" and "open_sfx" as
# dropdowns (see InspectorHints). The titles come from the file in
# "closed_dialogue".
func _validate_property(property: Dictionary) -> void:
	if not Engine.is_editor_hint():
		return
	match String(property.name):
		"required_events", "blocked_events":
			InspectorHints.choose_many(property, InspectorHints.get_event_names())
		"closed_title":
			InspectorHints.choose_one(property, InspectorHints.get_titles(closed_dialogue))
		"open_sfx":
			InspectorHints.choose_one(property, InspectorHints.get_sfx_names())
