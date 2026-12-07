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
#    - It reads the clock with TimeManager.is_between(). It does not change it.
#    - It opens the closed dialogue only with GameManager.start_dialogue().
# ==============================================================================
extends Node3D
## Moves the player to [member destination] when the door is clicked.

## Where the player stands after the click (world position).
@export var destination: Vector3 = Vector3.ZERO
## The level to load before the move. Empty: the player stays in this level.
@export_file("*.tscn") var destination_scene: String = ""

@export_group("Opening Hours")
## When the door is open. Each item is (first hour, end hour), for example
## (17, 2) for 17:00 to 02:00. Empty: the door is always open.
@export var open_hours: Array[Vector2i] = []
## What a click starts when the door is closed. It tells the opening time.
@export var closed_dialogue: DialogueResource
@export var closed_title: String = "start"

@export_group("Sound")
## A second sound effect (an AudioManager name) when the open door is clicked,
## for example "shop_bell". Empty: only "door_open".
@export var open_sfx: StringName = &""
## On: open_sfx plays when the paint of the transition fills the screen,
## not at the click. Without a transition it plays at the click.
@export var open_sfx_when_covered: bool = false

@onready var _interaction: InteractionComponent = $InteractionComponent


func _ready() -> void:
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


## True if the clock is in one of the ranges of [member open_hours].
# The door is freed with its level under the paint, so the signal calls
# AudioManager directly, not a function of the door.
func _play_open_sfx_when_covered() -> void:
	var transition := get_tree().get_first_node_in_group("level_transition") as LevelTransition
	if transition == null or not transition.enabled:
		AudioManager.play_sfx(open_sfx)
		return
	transition.covered.connect(AudioManager.play_sfx.bind(open_sfx), CONNECT_ONE_SHOT)


func is_open() -> bool:
	if open_hours.is_empty():
		return true
	for hours: Vector2i in open_hours:
		if TimeManager.is_between(hours.x, hours.y):
			return true
	return false

