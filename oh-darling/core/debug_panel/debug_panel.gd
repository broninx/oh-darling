# ==============================================================================
#  DEBUG PANEL  (task T01)
# ==============================================================================
#  TASK
#    Let every programmer test their work without playing the game:
#    change the mood, move the clock, and see the hidden state.
#
#  HOW TO USE
#    - F1 shows or hides the panel.
#    - It exists ONLY in debug builds. In an export build it removes itself.
#
#  SIGNALS IT LISTENS TO
#    - EmotionManager.mood_changed, EmotionManager.distortion_changed
#    - TimeManager.time_changed
#    - GameManager.state_changed, GameManager.dialogue_line_shown
#    - EventManager.event_changed, EventManager.events_reloaded
#
#  THE EVENTS
#    One tick box for each story event of data/events.json, in a scroll box.
#    A tick calls EventManager.set_event(). So you can test a door, an NPC row
#    or a trigger with no need to play the dialogue that sets its event.
#    The button "+1 day" moves the clock 24 hours (TimeManager.advance()).
#
#  THE NPC LINES
#    The last label shows where each NPC is and which title it has. The
#    NpcDirector makes the text (get_debug_lines()). The panel finds it in the
#    group "npc_director" and only shows the text. These lines also refresh
#    each second (a Timer): an NPC arrives and a level loads with no manager
#    signal.
#
#  MUST NOT
#    - Hold game logic or game data. It only calls the PUBLIC API of the
#      managers and shows what they say.
#    - Read the managers in _process(). It updates on signals (README rule).
#
#  NOTE
#    The panel shows the hidden energy number. This is allowed ONLY here,
#    because it is a debug tool. The real game UI never shows it.
# ==============================================================================
extends CanvasLayer
## Debug overlay. F1 toggles it. Debug builds only.

const ENERGY_STEP: float = 0.25
const PANEL_WIDTH: float = 280.0
const NPC_REFRESH_SECONDS: float = 1.0
const EVENTS_HEIGHT: float = 150.0
const MINUTES_PER_DAY: int = 24 * 60

@export var start_visible: bool = true # Local: the VM does not send F1.

var _panel: PanelContainer
var _info: Label
var _sliders: Dictionary
var _pushes: Label
var _npcs: Label
# event id -> its tick box.
var _event_boxes: Dictionary[String, CheckBox] = {}


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 100  # Above all other UI.
	process_mode = Node.PROCESS_MODE_ALWAYS  # Still works when the game is paused.
	_build_ui()
	_panel.visible = start_visible
	# Signals to listen to
	EmotionManager.mood_changed.connect(_on_manager_changed)
	EmotionManager.distortion_changed.connect(_on_manager_changed)
	TimeManager.time_changed.connect(_on_manager_changed)
	GameManager.state_changed.connect(_on_manager_changed)
	GameManager.dialogue_line_shown.connect(_on_line_shown)
	EventManager.event_changed.connect(_on_manager_changed)
	EventManager.events_reloaded.connect(_on_events_reloaded)
	var timer := Timer.new()
	timer.wait_time = NPC_REFRESH_SECONDS
	timer.autostart = true
	timer.timeout.connect(_refresh_npcs)
	add_child(timer)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _is_toggle_event(event):
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


# Use the Input Map action "debug_toggle" if it exists. If not, use F1 directly.
func _is_toggle_event(event: InputEvent) -> bool:
	if InputMap.has_action("debug_toggle"):
		return event.is_action_pressed("debug_toggle")
	return event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_F1


# --- UI construction ----------------------------------------------------------

func _build_ui() -> void:
	_panel = PanelContainer.new()  # Stops mouse clicks: the world below does not get them.
	_panel.position = Vector2(12, 12)
	_panel.custom_minimum_size.x = PANEL_WIDTH
	add_child(_panel)

	var margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	_panel.add_child(margin)

	var box := VBoxContainer.new()
	margin.add_child(box)

	_add_label(box, "DEBUG (F1 to hide)")
	_info = _add_label(box, "")


	# One slider for each hidden axis (list in EmotionManager.AXES).
	for axis: String in EmotionManager.AXES:
		_add_label(box, axis)
		var slider := HSlider.new()
		slider.min_value = EmotionManager.AXIS_MIN
		slider.max_value = EmotionManager.AXIS_MAX
		slider.step = 0.01 # Axes go from -1 to 1.
		slider.focus_mode = Control.FOCUS_NONE
		slider.value_changed.connect(_on_slider_changed.bind(axis))
		box.add_child(slider)
		_sliders[axis] = slider
		
	var emotion_row := _add_row(box)
	_add_button(emotion_row, "-%.2f" % ENERGY_STEP, _shift_energy.bind(-ENERGY_STEP))
	_add_button(emotion_row, "+%.2f" % ENERGY_STEP, _shift_energy.bind(ENERGY_STEP))
	_add_button(emotion_row, "Reset emotion", _reset_emotion)

	_add_label(box, "Pushes (EmotionImpact, last first)")
	_pushes = _add_label(box, "")
	_pushes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pushes.custom_minimum_size.x = PANEL_WIDTH
	_pushes.add_theme_font_size_override("font_size", 12)

	_add_label(box, "Time")
	var time_row := _add_row(box)
	_add_button(time_row, "+10 min", _advance_time.bind(10))
	_add_button(time_row, "+60 min", _advance_time.bind(60))
	_add_button(time_row, "+1 day", _advance_time.bind(MINUTES_PER_DAY))
	_add_button(time_row, "Reset time", _reset_time)

	_add_label(box, "NPCs (place > title)")
	_npcs = _add_label(box, "")
	_npcs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npcs.custom_minimum_size.x = PANEL_WIDTH
	_npcs.add_theme_font_size_override("font_size", 12)

	_add_label(box, "Events (tick = true)")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(PANEL_WIDTH, EVENTS_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var event_list := VBoxContainer.new()
	event_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(event_list)
	for event_id: String in EventManager.debug_get_all_events():
		var check := CheckBox.new()
		check.text = event_id
		check.focus_mode = Control.FOCUS_NONE  # As the buttons: no keyboard focus.
		check.add_theme_font_size_override("font_size", 12)
		check.toggled.connect(_on_event_toggled.bind(event_id))
		event_list.add_child(check)
		_event_boxes[event_id] = check


func _add_label(parent: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	parent.add_child(label)
	return label


func _add_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	return row


func _add_button(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	# No keyboard focus: Space or Enter must not press a button during play.
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


# --- Actions (only calls to the public API) -----------------------------------

# TODO, temporarily only put functions for shifting energy, should have one
# for each hidden emotion value
func _shift_energy(amount: float) -> void:
	EmotionManager.shift("energy", amount)
	_refresh()


func _on_slider_changed(value: float, axis: String) -> void:
	# The slider sets an exact value. EmotionManager only has shift(),
	# so we shift by the difference.
	EmotionManager.shift(axis, value - EmotionManager.debug_get_axis(axis))
	_refresh()

func _reset_emotion() -> void:
	EmotionManager.reset()
	_refresh()


func _advance_time(minutes: int) -> void:
	TimeManager.advance(minutes)
	_refresh()


func _reset_time() -> void:
	TimeManager.reset()
	_refresh()


func _on_event_toggled(pressed: bool, event_id: String) -> void:
	EventManager.set_event(event_id, pressed)


# --- Display ------------------------------------------------------------------

# All the manager signals have two arguments, so one function can listen to all.
# Deferred: the EmotionImpact nodes push after this panel hears the signal.
func _on_manager_changed(_new_value: Variant, _old_value: Variant) -> void:
	_refresh.call_deferred()


func _on_line_shown(_line: Variant) -> void:
	_refresh.call_deferred()


# A reset or a loaded save: all the events can be different.
func _on_events_reloaded() -> void:
	_refresh.call_deferred()


func _refresh() -> void:
	_info.text = "State: %s\nMental state: %.2f\nMood: %s\nDistortion: %d\nDay %d, %s" % [
		GameManager.State.keys()[GameManager.state],
		EmotionManager.debug_get_mental_state(),
		EmotionManager.get_mood(),
		EmotionManager.get_distortion(),
		TimeManager.day,
		TimeManager.get_time_string(),
	]
	for axis: String in _sliders:
		var value: float = EmotionManager.debug_get_axis(axis)
		_info.text += "\n%s: %.2f" % [axis, value]
		var slider: HSlider = _sliders[axis]
		slider.set_value_no_signal(value) # No signal, so no loop.
	var lines: Array[String] = EmotionImpact.debug_log.slice(-6)  # The last 6 fit.
	lines.reverse()
	_pushes.text = "\n".join(lines) if not lines.is_empty() else "(no push yet)"
	var events: Dictionary = EventManager.debug_get_all_events()
	for event_id: String in _event_boxes:
		# No signal, so no loop.
		_event_boxes[event_id].set_pressed_no_signal(bool(events.get(event_id, false)))
	_refresh_npcs()


# The NpcDirector is a node of the main scene, not a manager. A scene with no
# director (a test scene) shows one line that says so.
func _refresh_npcs() -> void:
	var director: Node = get_tree().get_first_node_in_group(&"npc_director")
	if director == null or not director.has_method(&"get_debug_lines"):
		_npcs.text = "(no NpcDirector)"
		return
	var npc_lines: PackedStringArray = director.call(&"get_debug_lines")
	_npcs.text = "\n".join(npc_lines) if not npc_lines.is_empty() else "(no NPC data)"
