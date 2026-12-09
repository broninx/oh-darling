# ==============================================================================
#  NPC DATA  (resource, task T07)
# ==============================================================================
#  TASK
#    All that the NpcDirector must know about ONE NPC: its name, its scene
#    and its schedules. File: data/npcs/roger/roger.tres.
#
#  FIELDS
#    - id        : the name of the NPC, as in data/evidence.json ("ROGER").
#    - scene     : the scene of the NPC. Its root has the script npc.gd.
#    - schedules : the NpcSchedule files, IN ORDER (for example a schedule of
#                  story cases first, then day 1, then day 2).
#
#  PUBLIC API
#    - get_appearances() -> Array[NpcAppearance] : all the rows, in order
#    - get_active_appearance() -> NpcAppearance  : the first true row, or null
#
#  RULES
#    - The first true row wins: schedules in order, rows in order.
#    - No true row: the NPC is not in the world.
#    - It is data. It moves nothing. Do not call get_active_appearance() in
#      the editor: the managers are not there.
# ==============================================================================
class_name NpcData
extends Resource
## One NPC: its id, its scene and its schedules.

## The name of the NPC, as in data/evidence.json. Example: ROGER.
@export var id: String = ""
## The scene of the NPC. Its root has the script npc.gd.
@export var scene: PackedScene
## The schedules, in order. The first true row of the first schedule wins.
@export var schedules: Array[NpcSchedule] = []


## All the rows: the schedules in order, and in each schedule the rows in order.
func get_appearances() -> Array[NpcAppearance]:
	var rows: Array[NpcAppearance] = []
	for schedule: NpcSchedule in schedules:
		if schedule == null:
			continue
		for row: NpcAppearance in schedule.appearances:
			if row != null:
				rows.append(row)
	return rows


## The first row that is true now. Null if no row is true.
func get_active_appearance() -> NpcAppearance:
	for row: NpcAppearance in get_appearances():
		if row.is_met():
			return row
	return null


## The last row that has this spot. An NPC that stays in a place after its
## hours takes the dialogue of this row, so its title must work at each hour.
## Null if no row has the spot.
func get_last_appearance_at(spot_id: String) -> NpcAppearance:
	var last: NpcAppearance = null
	for row: NpcAppearance in get_appearances():
		if row.spot_id == spot_id:
			last = row
	return last
