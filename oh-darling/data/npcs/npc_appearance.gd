# ==============================================================================
#  NPC APPEARANCE  (resource, task T07)
# ==============================================================================
#  TASK
#    One row of an NPC schedule: "at THIS spot, when THIS rule is true, with
#    THIS dialogue". Example: Roger, at town_mayor_car, from 12 to 13, with
#    the title "car" of his dialogue file.
#
#  FIELDS
#    - spot_id   : the id of an NpcSpot in a level. The row has no level path.
#                  The NPC is in the level that has the spot.
#    - condition : a StoryCondition. Empty = always true.
#    - dialogue  : the dialogue file of this appearance.
#    - title     : the title in that file. Default "start".
#
#  PUBLIC API
#    - is_met() -> bool : the condition is true now (or there is no condition)
#
#  RULES
#    - It is data. It moves nothing. The NpcDirector reads it.
#    - Do not call is_met() in the editor: the managers are not there.
# ==============================================================================
class_name NpcAppearance
extends Resource
## One row of an NPC schedule: a spot, a rule and a dialogue.

## The id of an NpcSpot. The NPC stands there when this row is active.
@export var spot_id: String = ""
## When this row is true. Empty means always.
@export var condition: StoryCondition
## The dialogue file that a click on the NPC opens.
@export var dialogue: DialogueResource
## The title in the dialogue file.
@export var title: String = "start"


## True if the condition is true now. A row with no condition is always true.
func is_met() -> bool:
	return condition == null or condition.is_met()
