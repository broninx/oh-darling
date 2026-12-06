# ==============================================================================
#  DIALOGUE BALLOON  (task T02) - first simple version, to refine later
# ==============================================================================
#  TASK
#    Show a dialogue in the style of Disco Elysium:
#      - A dark panel on the right side of the screen.
#      - A log that scrolls. Old lines stay, dimmed. New lines type out.
#      - "SPEAKER — text". The narrator has no name. Each inner voice has its
#        own colour (speaker_colors).
#      - Numbered choices. Keys 1 to 9 choose too. A locked choice (its
#        [if ... /] is false) is shown grey and cannot be chosen.
#      - The chosen line goes into the log.
#      - An option that the player chose does not show again (see below).
#      - A line with no choices waits for CONTINUE (click, Space or Enter).
#
#  HOW IT OPENS
#    GameManager.start_dialogue() -> DialogueManager.show_dialogue_balloon(),
#    which uses the project setting dialogue_manager/runtime/balloon_path.
#    The plugin calls start() on this scene.
#
#  RULES
#    - It stops its own input, so a click on it does not reach the world
#      (the full-screen Blocker and _unhandled_input).
#    - The "pause" action passes through, so the pause menu still works.
#    - When the dialogue ends it calls GameManager.end_dialogue(). That does
#      nothing if GameManager already got the plugin signal dialogue_ended.
#    - It does NOT call GameManager.on_choice_made() (that saves, and the
#      prototype does not save).
#
#  PORTRAITS
#    - The portrait of the speaker is in a dark frame on the left of the
#      panel, near the top, as in Disco Elysium (drawing style: Hades 2).
#      "portraits" gives one picture for each speaker name, the
#      same name as in the .dialogue files ("Roger", "Neha"...).
#    - A line of a speaker with no portrait (MC, the narrator, an inner voice)
#      does not change it, as in Disco Elysium. A dialogue with no portrait
#      at all (an object) shows no portrait.
#    - The picture is painted in the style of the current mood: it is in its
#      own SubViewport (PortraitViewport) with its own MoodFilter. That
#      viewport has its own World3D, so the 3D parts of that MoodFilter (the
#      backdrop quad) do not go into the game world.
#
#  CHOSEN OPTIONS
#    When the player chooses an option, the balloon remembers it
#    (_chosen_options). After that, an option with the same text in the same
#    file does not show. This is true in the same dialogue and in a later one.
#    - An option with the tag [#keep] always shows. Use it for menu options
#      ("Back", "Leave"):   - Back. [#keep]
#    - If no option that the player can choose is left (none, or only locked
#      ones), the balloon shows all of them, so a dialogue cannot stop with
#      no way out.
#    - The memory is for one run of the game. It is not in the save file.
#      A return to the main menu loads the main scene again, and that
#      clears it.
#      TODO (T15): move it to the story flags when the team has them.
#
#  LOCKED OPTIONS
#    - Locked by the mood ([if EmotionManager.get_mood() ... /]): the option
#      shows in grey, and the player cannot choose it.
#    - Locked by the story ([if EventManager... /] or [if EvidenceManager... /]):
#      the option does not show at all. It would tell the player about an
#      event that did not happen.
#    - If the player can choose none of the options, the balloon adds one
#      more option (leave_text, "Leave."). It ends the dialogue.
#
#  TODO (later)
#    - A theme that follows the mood.
#    - A nicer font.
#
#  SOUNDS
#    - A choice and CONTINUE play AudioManager.play_sfx(&"ui_click").
#    - The open sound plays in AudioManager, when the state becomes DIALOGUE.
# ==============================================================================
extends CanvasLayer
## Disco Elysium style dialogue panel: a scrolling log with numbered choices.


## Portrait for each speaker name (the name in the .dialogue files).
## Speakers with no portrait do not change the one on screen.
@export var portraits: Dictionary[String, Texture2D] = {}
## Colour of the name, for each speaker. Other speakers use default_speaker_color.
@export var speaker_colors: Dictionary[String, Color] = {}
@export var default_speaker_color: Color = Color(0.95, 0.8, 0.5)
## BBCode opening tags put around every line of a speaker (font, effects).
## The closing tags are made automatically. Example for "The Fog":
## [font=res://art/fonts/voice_fog.tres][wave amp=10 freq=1.5]
@export var speaker_styles: Dictionary[String, String] = {}
## Custom text effects that writers can use as BBCode tags ([glitch]...).
@export var custom_effects: Array[RichTextEffect] = [GlitchTextEffect.new()]
## Extra space (pixels) before a line that starts a title (~ title) again, for
## example "=> letter" back to a menu. The player sees that a branch ended.
@export var title_gap: int = 48
## Moving effects stop when a line becomes old, so the log calms down and only
## the newest line moves.
@export var calm_old_lines: bool = true
const _MOVING_TAGS: String = "shake|wave|tornado|pulse|rainbow|glitch|fade"
## Option colours. An option can set its own colour with BBCode.
@export var response_color: Color = Color(0.88, 0.45, 0.25)
@export var locked_color: Color = Color(0.38, 0.38, 0.38)
## The option that the balloon adds when all the options of a choice are locked.
@export var leave_text: String = "Leave."
## Colour multiplier while the mouse is over an option.
@export var hover_tint: Color = Color(1.35, 1.3, 1.2)
## Colour of the line that the player chose, when it goes into the log.
@export var chosen_color: Color = Color(0.6, 0.55, 0.5)
## Transparency of old lines in the log (1 = no change).
@export_range(0.1, 1.0, 0.05) var old_line_alpha: float = 0.55
## Seconds for each typed character (0 = show the line at once).
@export_range(0.0, 0.1, 0.005) var seconds_per_step: float = 0.01
@export var next_action: StringName = &"ui_accept"
@export var skip_action: StringName = &"ui_cancel"

var _resource: DialogueResource
var _game_states: Array = []
var _line: DialogueLine
var _typing_label: DialogueLabel
var _waiting_for_continue: bool = false
var _title_line_ids: Dictionary = {}  # line id -> true

# Options the player chose in this run of the game ("<file>|<text>" -> true).
# Static: each dialogue makes a new balloon, and the memory must stay.
static var _chosen_options: Dictionary = {}
# The main scene at the last dialogue start. A new game loads the main scene
# again (GameManager.return_to_main_menu()), so then the memory is cleared.
static var _chosen_scene_id: int = 0

@onready var _panel: Control = %Panel
@onready var _scroll: ScrollContainer = %Scroll
@onready var _log: VBoxContainer = %Log
@onready var _responses: VBoxContainer = %Responses
@onready var _continue_button: Button = %ContinueButton
@onready var _portrait_frame: Control = %PortraitFrame
@onready var _portrait: TextureRect = %Portrait


func _ready() -> void:
	_continue_button.hide()
	_continue_button.pressed.connect(_continue)
	_panel.gui_input.connect(_on_panel_gui_input)
	# Keep the newest line in view while the log grows.
	_scroll.get_v_scroll_bar().changed.connect(_scroll_to_bottom)


## Called by the Dialogue Manager plugin.
func start(resource: DialogueResource, cue: String = "", extra_game_states: Array = []) -> void:
	_resource = resource
	var scene: Node = get_tree().current_scene
	var scene_id: int = scene.get_instance_id() if scene != null else 0
	if scene_id != _chosen_scene_id:
		_chosen_options.clear()
	_chosen_scene_id = scene_id
	_game_states = [self] + extra_game_states
	_collect_title_lines()
	_show_line(await _resource.get_next_dialogue_line(cue, _game_states))


func _show_line(line: DialogueLine) -> void:
	if line == null:
		_close()
		return
	_line = line
	_show_portrait(line.character)
	_waiting_for_continue = false
	_continue_button.hide()
	_clear_responses()
	_dim_old_lines()

	# [#cue=name]: something appears in the world before this line (DialogueCue).
	var cue_id: String = line.get_tag_value("cue")
	if not cue_id.is_empty():
		await _play_cue(cue_id)
		if line != _line:
			return

	# The plugin returns ids like "<file key>@58|<trail>". Keep only "58".
	var local_id: String = line.id.get_slice("|", 0).get_slice("@", line.id.count("@"))
	if _log.get_child_count() > 0 and _title_line_ids.has(local_id):
		var gap := Control.new()
		gap.custom_minimum_size.y = title_gap
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_log.add_child(gap)

	if not line.text.is_empty():
		var label: DialogueLabel = _make_log_line(line)
		_typing_label = label
		label.type_out()
		if label.is_typing:
			await label.finished_typing
		_typing_label = null

	if line != _line:
		return  # Another line started while this one was typing.
	if line.responses.size() > 0:
		_show_responses(line.responses)
	elif not line.time.is_empty():
		# [next=auto] or [next=2]: go on without CONTINUE (a voice that interrupts).
		var seconds: float = line.text.length() * 0.02 if line.time == "auto" else line.time.to_float()
		await get_tree().create_timer(seconds).timeout
		if line == _line:
			_show_line(await _resource.get_next_dialogue_line(line.next_id, _game_states))
	else:
		_waiting_for_continue = true
		_continue_button.show()


# Hides the balloon, plays every DialogueCue with this id and shows the
# balloon again. The cue covers the screen with the level transition.
func _play_cue(cue_id: String) -> void:
	hide()
	for node: Node in get_tree().get_nodes_in_group(&"dialogue_cues"):
		var cue := node as DialogueCue
		if cue != null and cue.cue_id == cue_id:
			await cue.play()
	show()


# Find the first visible line of each title. A title can start with "do" lines
# or a goto, so follow those until a real line.
func _collect_title_lines() -> void:
	_title_line_ids.clear()
	for cue: String in _resource.cues:
		var id: String = str(_resource.cues[cue])
		for i: int in 32:
			var data: Dictionary = _resource.lines.get(id, {})
			if data.get("type", "") in ["mutation", "goto"]:
				id = str(data.get("next_id", ""))
			else:
				break
		_title_line_ids[id] = true


func _make_log_line(line: DialogueLine) -> DialogueLogLine:
	var label := DialogueLogLine.new()
	_setup_rich_label(label)
	label.seconds_per_step = seconds_per_step
	label.skip_action = skip_action
	var style_open: String = speaker_styles.get(line.character, "")
	var visible_length: int = 0 if line.character.is_empty() else line.character.length() + 3
	label.setup(_speaker_prefix(line.character), visible_length, style_open, _closing_tags(style_open))
	label.dialogue_line = line
	_log.add_child(label)
	return label


func _speaker_prefix(character: String) -> String:
	if character.is_empty():
		return ""
	var color: Color = speaker_colors.get(character, default_speaker_color)
	return "[color=#%s][b]%s[/b][/color] — " % [color.to_html(false), character.to_upper()]


# "[font=x][wave amp=3]" -> "[/wave][/font]"
static func _closing_tags(open_tags: String) -> String:
	var regex := RegEx.create_from_string("\\[([a-z_]+)")
	var closing: String = ""
	for found: RegExMatch in regex.search_all(open_tags):
		closing = "[/%s]" % found.get_string(1) + closing
	return closing


# Remove the moving effects from an old line, so only the newest line moves.
func _calm(label: RichTextLabel) -> void:
	if label.has_meta(&"calm"):
		return
	label.set_meta(&"calm", true)
	var regex := RegEx.create_from_string("\\[/?(%s)[^\\]]*\\]" % _MOVING_TAGS)
	label.text = regex.sub(label.text, "", true)
	label.visible_characters = -1


func _show_responses(all_responses: Array) -> void:
	# An option locked by a story flag never shows: it would tell the player
	# about an event that did not happen.
	var known: Array = all_responses.filter(func(r: DialogueResponse) -> bool: return not _is_story_locked(r))
	var responses: Array = known.filter(_is_option_visible)
	# Never leave the player with no option to choose (none, or only locked).
	if not responses.any(func(r: DialogueResponse) -> bool: return r.is_allowed):
		responses = known
	for i: int in responses.size():
		var response: DialogueResponse = responses[i]
		# A RichTextLabel, not a Button, so the option text can use BBCode
		# (fonts, colours, [shake], [glitch]...) written in the .dialogue file.
		var item := RichTextLabel.new()
		_setup_rich_label(item)
		item.set_meta(&"response", response)
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		if response.is_allowed:
			item.add_theme_color_override(&"default_color", response_color)
			item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			item.text = "%d. %s" % [i + 1, response.text]
			item.mouse_entered.connect(func() -> void: item.modulate = hover_tint)
			item.mouse_exited.connect(func() -> void: item.modulate = Color.WHITE)
			item.gui_input.connect(_on_response_gui_input.bind(response))
		else:
			# Locked: plain grey text, no effects, so it reveals nothing.
			item.add_theme_color_override(&"default_color", locked_color)
			item.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
			item.text = "%d. %s" % [i + 1, _strip_bbcode(response.text)]
		_responses.add_child(item)
	# All options are locked (their conditions are false): add a way out.
	if not known.any(func(r: DialogueResponse) -> bool: return r.is_allowed):
		var leave := RichTextLabel.new()
		_setup_rich_label(leave)
		leave.mouse_filter = Control.MOUSE_FILTER_STOP
		leave.add_theme_color_override(&"default_color", response_color)
		leave.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		leave.text = "%d. %s" % [responses.size() + 1, leave_text]
		leave.mouse_entered.connect(func() -> void: leave.modulate = hover_tint)
		leave.mouse_exited.connect(func() -> void: leave.modulate = Color.WHITE)
		leave.gui_input.connect(_on_leave_gui_input)
		_responses.add_child(leave)
	_refresh_layout()


# A RichTextLabel with fit_content gets its height one frame late. With only
# one option, the log did not grow for it, so the option was below the edge
# of the panel and the player saw no option. Measure again for a few frames.
func _refresh_layout() -> void:
	for i: int in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		for item: Node in _responses.get_children():
			(item as Control).update_minimum_size()
		_responses.update_minimum_size()
		(_responses.get_parent() as Control).update_minimum_size()
		_scroll.queue_sort()
		_scroll_to_bottom()


# The key of an option in _chosen_options: its file and its text. Two options
# with the same text in the same file are the same option (a file can repeat
# a menu in more than one title).
# The plugin id of an option from an imported file is "<file uid>@<line>".
func _option_key(response: DialogueResponse) -> String:
	var id: String = response.id.get_slice("|", 0)
	var file: String = id.get_slice("@", 0) if id.contains("@") else _resource.resource_path
	return "%s|%s" % [file, _strip_bbcode(response.text)]


# True if the option is locked and its condition reads a story flag or an
# evidence (EventManager, EvidenceManager). A mood lock is not a story lock.
func _is_story_locked(response: DialogueResponse) -> bool:
	if response.is_allowed:
		return false
	var condition: String = response.condition_as_text
	return condition.contains("EventManager") or condition.contains("EvidenceManager")


func _is_option_visible(response: DialogueResponse) -> bool:
	return response.has_tag("keep") or not _chosen_options.has(_option_key(response))


func _on_response_gui_input(event: InputEvent, response: DialogueResponse) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_choose(response)


func _on_leave_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_close()


static func _strip_bbcode(text: String) -> String:
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true)


func _choose(response: DialogueResponse) -> void:
	if not response.is_allowed:
		return
	AudioManager.play_sfx(&"ui_click")
	_chosen_options[_option_key(response)] = true
	_clear_responses()
	_dim_old_lines()
	var chosen := RichTextLabel.new()
	_setup_rich_label(chosen)
	chosen.text = "[color=#%s]— %s[/color]" % [chosen_color.to_html(false), response.text]
	_log.add_child(chosen)
	_show_line(await _resource.get_next_dialogue_line(response.next_id, _game_states))


func _continue() -> void:
	if not _waiting_for_continue:
		return
	_waiting_for_continue = false
	AudioManager.play_sfx(&"ui_click")
	_continue_button.hide()
	_show_line(await _resource.get_next_dialogue_line(_line.next_id, _game_states))


# Shows the portrait of this speaker. A speaker with no portrait changes nothing.
func _show_portrait(character: String) -> void:
	var texture: Texture2D = portraits.get(character)
	if texture == null:
		return
	_portrait.texture = texture
	_portrait_frame.show()


func _close() -> void:
	GameManager.end_dialogue()
	queue_free()


func _setup_rich_label(label: RichTextLabel) -> void:
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for effect: RichTextEffect in custom_effects:
		label.install_effect(effect)
	label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE  # The panel gets the clicks.
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _dim_old_lines() -> void:
	for child: Node in _log.get_children():
		(child as CanvasItem).modulate.a = old_line_alpha
		if calm_old_lines and child is RichTextLabel and child != _typing_label:
			_calm(child)


func _clear_responses() -> void:
	for child: Node in _responses.get_children():
		_responses.remove_child(child)
		child.queue_free()


func _scroll_to_bottom() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


# A click on the panel skips the typing, or continues.
func _on_panel_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_skip_or_continue()


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("pause") and event.is_action("pause"):
		return  # Let the pause menu work.
	get_viewport().set_input_as_handled()  # Nothing reaches the world.

	if event.is_action_pressed(next_action) or event.is_action_pressed(skip_action):
		_skip_or_continue()
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		var index: int = key.physical_keycode - KEY_1
		if index >= 0 and index < 9 and index < _responses.get_child_count():
			var item: Node = _responses.get_child(index)
			if not item.has_meta(&"response"):
				_close()  # The "Leave." option of _show_responses().
				return
			var response: DialogueResponse = item.get_meta(&"response")
			if response.is_allowed:
				_choose(response)


func _skip_or_continue() -> void:
	if is_instance_valid(_typing_label) and _typing_label.is_typing:
		_typing_label.skip_typing()
	elif _waiting_for_continue:
		_continue()
