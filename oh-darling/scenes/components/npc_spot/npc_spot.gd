# ==============================================================================
#  NPC SPOT  (component, task T07)
# ==============================================================================
#  TASK
#    Name ONE place where an NPC can stand. The position of this marker is the
#    place. Its rotation is the direction the NPC looks.
#
#  HOW TO USE IT
#    1. In a level scene, add a Marker3D with this script (or instance
#       npc_spot.tscn). Put it on the floor, where the feet of the NPC go.
#    2. Set "Spot Id". The id is unique in the WHOLE game, and it starts with
#       the place: town_mayor_car, shelter_bed.
#    3. A row of an NPC schedule (data/npcs/) names the id. The NpcDirector
#       puts the NPC here when that row is active.
#    After you add or rename a spot, run the spot check (see
#    scenes/test/npc_spot_check/npc_spot_check.gd).
#
#  FIELDS
#    - spot_id : the name of the place.
#
#  RULES
#    - It is in the group "npc_spots" (GROUP).
#    - It does nothing by itself. The NpcDirector reads it.
#    - Do not use the same id two times.
# ==============================================================================
@tool
class_name NpcSpot
extends Marker3D
## A named place where the NpcDirector can put an NPC.

const GROUP: StringName = &"npc_spots"

## The name of the place. Unique in the whole game. Example: town_mayor_car.
@export var spot_id: String = "":
	set(value):
		spot_id = value
		update_configuration_warnings()


func _ready() -> void:
	add_to_group(GROUP)


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if spot_id.is_empty():
		warnings.append("Set 'Spot Id'. A spot with no id is not used.")
	return warnings
