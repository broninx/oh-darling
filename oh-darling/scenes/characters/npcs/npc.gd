# ==============================================================================
#  NPC  (the root script of an NPC scene, task T07)
# ==============================================================================
#  TASK
#    The two things that the NpcDirector does to an NPC: put it at a spot, and
#    give it the dialogue of the active row.
#
#  HOW TO USE IT
#    Put this script on the ROOT node of the NPC scene (roger_model.tscn).
#    The scene must have an InteractionComponent somewhere under the root.
#    The script finds it. Do not set a node field by hand.
#
#  PUBLIC API
#    - go_to_spot(spot)             : the ONLY function that moves an NPC
#                                     (D14). Now it teleports.
#    - set_dialogue(resource, title): what a click on the NPC opens
#    - get_interaction()            : its InteractionComponent (or null)
#
#  RULES
#    - It does not decide where the NPC is. The NpcDirector decides.
#    - It does not open a dialogue. The InteractionComponent does that.
#    - It does not use get_parent().
# ==============================================================================
class_name Npc
extends Node3D
## The root of an NPC scene. The NpcDirector moves it and sets its dialogue.

var _interaction: InteractionComponent
var _warned_no_interaction: bool = false


## Puts the NPC on the spot, with the direction of the spot.
func go_to_spot(spot: NpcSpot) -> void:
	if spot == null:
		return
	global_transform = spot.global_transform


## Sets the dialogue file and the title that a click on the NPC opens.
func set_dialogue(resource: DialogueResource, title: String) -> void:
	var interaction: InteractionComponent = get_interaction()
	if interaction == null:
		return
	interaction.dialogue_resource = resource
	interaction.dialogue_title = title


## The InteractionComponent of this NPC. Null if the scene has none.
func get_interaction() -> InteractionComponent:
	if _interaction == null or not is_instance_valid(_interaction):
		_interaction = _find_interaction(self)
		if _interaction == null and not _warned_no_interaction:
			_warned_no_interaction = true
			push_warning("Npc %s: the scene has no InteractionComponent." % name)
	return _interaction


func _find_interaction(node: Node) -> InteractionComponent:
	for child: Node in node.get_children():
		if child is InteractionComponent:
			return child as InteractionComponent
		var found: InteractionComponent = _find_interaction(child)
		if found != null:
			return found
	return null
