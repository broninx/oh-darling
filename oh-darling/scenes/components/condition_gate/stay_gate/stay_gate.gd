# ==============================================================================
#  STAY GATE  (component, a ConditionGate with one more rule)
# ==============================================================================
#  TASK
#    Show an object when the conditions become true, and then KEEP it until
#    the level is loaded again. A normal ConditionGate hides the object at
#    once when the conditions become false.
#    Example: Roger at the Mayor's car. He comes at 12:00. His talk moves the
#    clock to 14:00, but he stays there until the MC goes into a building.
#
#  HOW TO USE IT
#    Use it like a ConditionGate (same Inspector fields). Put this script on
#    the gate node.
#
#  HOW IT WORKS
#    While the result is true, it does not check again. A new level makes a
#    new gate, and that gate checks one time when the scene loads.
#
#  MUST NOT
#    - Save anything or change game data (same as ConditionGate).
# ==============================================================================
@tool
class_name StayGate
extends ConditionGate
## A ConditionGate that keeps its target shown until the level is loaded again.


func _on_world_changed(a: Variant = null, b: Variant = null) -> void:
	if is_met:
		return
	super(a, b)
