# ==============================================================================
#  DIALOGUE CUE  (a thing that appears in the world during a dialogue)
# ==============================================================================
#  TASK
#    This node and its children are hidden when the level starts. A dialogue
#    line with the tag [#cue=<cue_id>] shows them. The paint of the
#    LevelTransition covers the screen during the change, so the player does
#    not see the thing appear.
#    Example: the Mayor comes to the archive desk (town_hall_interior.tscn).
#
#  HOW TO USE IT
#    1. Add a Node3D to the level and give it this script.
#    2. Set "Cue Id", for example mayor_archive.
#    3. Put the things that must appear (an NPC, a prop) as its children.
#       Move the node to the place where they must appear.
#    4. In the .dialogue file, add the tag to the line that comes after the
#       change:
#           The Mayor stands in front of your desk. [#cue=mayor_archive]
#
#  WHO CALLS IT
#    The dialogue balloon (dialogue_balloon.gd). It finds the cues in the
#    group "dialogue_cues" and waits for play() before it shows the line.
#
#  RULES
#    - It only shows its own children. It does not change the clock, the
#      story events or the game state.
#    - The children stay until the level is loaded again.
#    - It does not use get_parent().
# ==============================================================================
class_name DialogueCue
extends Node3D
## Hidden children that a dialogue line shows with the tag [#cue=<cue_id>].

## The name that the dialogue tag uses: [#cue=<cue_id>].
@export var cue_id: StringName = &""
## On: the paint of the LevelTransition covers the screen during the change.
@export var use_transition: bool = true

var _shown_mode: ProcessMode = Node.PROCESS_MODE_INHERIT


func _ready() -> void:
	add_to_group(&"dialogue_cues")
	_shown_mode = process_mode
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


## True after play().
func is_shown() -> bool:
	return visible


## Shows the children. Use it with await: it ends when the player can see the
## world again. A second call does nothing.
func play() -> void:
	if visible:
		return
	var transition: LevelTransition = null
	if use_transition:
		transition = get_tree().get_first_node_in_group(&"level_transition") as LevelTransition
	if transition != null and transition.enabled:
		await transition.cover()
	visible = true
	process_mode = _shown_mode
	if transition != null and transition.enabled:
		transition.reveal()
		await get_tree().create_timer(transition.hold_time + transition.reveal_time).timeout
