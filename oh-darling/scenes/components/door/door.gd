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
#
#  SOUND
#    Each door plays "door_open" (AudioManager) when it moves the player,
#    also the stairs.
#
#  RULES
#    - It does not use get_parent(). It finds the player in the group "player"
#      and the loader in the group "level_loader".
#    - It only moves the player. It does not change the game state.
# ==============================================================================
extends Node3D
## Moves the player to [member destination] when the door is clicked.

## Where the player stands after the click (world position).
@export var destination: Vector3 = Vector3.ZERO
## The level to load before the move. Empty: the player stays in this level.
@export_file("*.tscn") var destination_scene: String = ""

@onready var _interaction: InteractionComponent = $InteractionComponent


func _ready() -> void:
	add_to_group("doors")
	_interaction.interacted.connect(_on_interacted)


func _on_interacted() -> void:
	AudioManager.play_sfx(&"door_open")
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
