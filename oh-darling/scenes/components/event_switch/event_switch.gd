# ==============================================================================
#  EVENT SWITCH  (component)
# ==============================================================================
#  TASK
#    Show one node and hide a second node when a story event is true, and the
#    opposite when it is false. Example: the bedroom curtains. The dialogue
#    sets the event HOME_D1_curtains_open, and this node shows the open
#    curtains and hides the closed ones.
#
#  HOW TO USE IT
#    1. Add a Node to the level and give it this script.
#    2. Set "Event Id" to an event of data/events.json.
#    3. In the Inspector, set "Shown When On" (for example the open curtains)
#       and "Shown When Off" (for example the closed curtains). One of the
#       two can stay empty.
#    4. In the .dialogue file:
#           do EventManager.set_event("HOME_D1_curtains_open")
#           do EventManager.set_event("HOME_D1_curtains_open", false)
#
#  LISTENS TO
#    - EventManager.event_changed
#    - EventManager.events_reloaded (new game, load)
#
#  RULES
#    - It only reads the event. It never changes it.
#    - It only changes "visible" of its two nodes.
#    - It does not use get_parent().
# ==============================================================================
# @tool: only for the dropdowns of the Inspector (_validate_property()).
@tool
class_name EventSwitch
extends Node
## Shows one node or another, by the value of a story event.

## The event of data/events.json that this switch reads.
@export var event_id: String = ""
## The node that is visible when the event is true.
@export var shown_when_on: Node3D
## The node that is visible when the event is false.
@export var shown_when_off: Node3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # In the editor the script only gives the dropdown.
	EventManager.event_changed.connect(_on_event_changed)
	EventManager.events_reloaded.connect(refresh)
	refresh()


## Reads the event and sets the two nodes.
func refresh() -> void:
	var on: bool = not event_id.is_empty() and EventManager.check_event(event_id)
	if shown_when_on != null:
		shown_when_on.visible = on
	if shown_when_off != null:
		shown_when_off.visible = not on


func _on_event_changed(changed_id: String, _value: bool) -> void:
	if changed_id == event_id:
		refresh()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if event_id.is_empty():
		warnings.append("'Event Id' is empty.")
	if shown_when_on == null and shown_when_off == null:
		warnings.append("Set 'Shown When On' or 'Shown When Off' in the Inspector.")
	return warnings


# The Inspector shows "event_id" as a dropdown (see InspectorHints).
func _validate_property(property: Dictionary) -> void:
	if not Engine.is_editor_hint():
		return
	if String(property.name) == "event_id":
		InspectorHints.choose_one(property, InspectorHints.get_event_names())
