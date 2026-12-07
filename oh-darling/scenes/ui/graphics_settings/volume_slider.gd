# ==============================================================================
#  VOLUME SLIDER
# ==============================================================================
#  TASK
#    A slider for the volume of one audio bus (Master, Music, Ambience, SFX).
#    0 is silent, 1 is the volume of the bus layout (0 dB).
#
#  HOW TO USE
#    Add an HSlider with this script and set "bus". It needs no other setup.
#    The range (0 to 1) is set by the script.
#
#  RULES
#    - It changes only the bus volume (AudioServer). It does not call a manager.
#    - The value is not saved (the prototype does not save, D25).
# ==============================================================================
extends HSlider
## Sets the volume of one audio bus.

## The name of the bus in default_bus_layout.tres.
@export var bus: StringName = &"Master"

var _bus_index: int = -1


func _ready() -> void:
	min_value = 0.0
	max_value = 1.0
	step = 0.01
	_bus_index = AudioServer.get_bus_index(bus)
	if _bus_index < 0:
		push_warning("VolumeSlider: no audio bus named '%s'." % bus)
		editable = false
		return
	set_value_no_signal(AudioServer.get_bus_volume_linear(_bus_index))
	value_changed.connect(_on_value_changed)


func _on_value_changed(new_value: float) -> void:
	# 0 is -inf dB, so mute the bus there instead.
	AudioServer.set_bus_mute(_bus_index, new_value <= 0.0)
	if new_value > 0.0:
		AudioServer.set_bus_volume_linear(_bus_index, new_value)
