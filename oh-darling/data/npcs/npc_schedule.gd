# ==============================================================================
#  NPC SCHEDULE  (resource, task T07)
# ==============================================================================
#  TASK
#    A list of the appearances of ONE NPC, usually for one day:
#    data/npcs/roger/roger_d1.tres.
#
#  FIELDS
#    - appearances : the rows, IN ORDER. The first true row wins. So the
#                    special cases go on top and the normal day goes below.
#
#  RULES
#    - It is data. NpcData reads the rows in order.
# ==============================================================================
class_name NpcSchedule
extends Resource
## The rows of one NPC, in order. The first true row wins.

## The rows, in order. Special cases on top, the normal day below.
@export var appearances: Array[NpcAppearance] = []
