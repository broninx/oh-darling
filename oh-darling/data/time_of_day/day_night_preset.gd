# ==============================================================================
#  DAY NIGHT PRESET  (data)
# ==============================================================================
#  TASK
#    The light of each hour of the day: the sun, the ambient light, the sky
#    and the lamps. DayNightController reads it.
#    The file is res://data/time_of_day/day_night.tres.
#
#  HOW TO EDIT
#    Open day_night.tres in the Inspector. Each curve goes from 0 to 24 on the
#    X axis: the hour of the day (12.5 = 12:30). Each gradient goes from
#    00:00 (left) to 24:00 (right): 0.5 is 12:00. The value at 0 and at 24
#    must be the same, or the light jumps at midnight.
#
#  RULES
#    - Only data. No code reads the clock here.
# ==============================================================================
class_name DayNightPreset
extends Resource
## The light of each hour of the day. Read by DayNightController.

@export_group("Sun")
## The energy of the sun (the DirectionalLight3D in the group "sun").
## X = hour (0 to 24).
@export var sun_energy: Curve
## The colour of the sun. Left = 00:00, right = 24:00.
@export var sun_color: Gradient

@export_group("Ambient light")
## The energy of the ambient light of the Environment. X = hour (0 to 24).
@export var ambient_energy: Curve
## The colour of the ambient light. Left = 00:00, right = 24:00.
@export var ambient_color: Gradient

@export_group("Sky")
## The brightness of the sky (background energy of the Environment).
## X = hour (0 to 24).
@export var sky_energy: Curve

@export_group("Lamps")
## How much the lamps of the night are on: 0 = off, 1 = full energy.
## The lamps in the group "night_lights" follow it. The lights in the group
## "day_lights" (light through a window) do the opposite. X = hour (0 to 24).
@export var night_lights: Curve

@export_group("Change")
## The time of the change from one light to the next, after the clock moves.
@export_range(0.0, 10.0, 0.1, "suffix:s") var transition_time: float = 3.0


## All values at one time of the day. "minutes" = minutes since 00:00.
func sample(minutes: float) -> Dictionary:
	var hour: float = fposmod(minutes / 60.0, 24.0)
	var t: float = hour / 24.0
	return {
		"sun_energy": sun_energy.sample(hour) if sun_energy else 1.0,
		"sun_color": sun_color.sample(t) if sun_color else Color.WHITE,
		"ambient_energy": ambient_energy.sample(hour) if ambient_energy else 1.0,
		"ambient_color": ambient_color.sample(t) if ambient_color else Color.WHITE,
		"sky_energy": sky_energy.sample(hour) if sky_energy else 1.0,
		"night": clampf(night_lights.sample(hour), 0.0, 1.0) if night_lights else 0.0,
	}
