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
#  ANIMATION (short and fast, group "Animation" in the Inspector)
#    - Open: many brush strokes paint the panel, one after the other, from
#      the top to the bottom (open_time). The text, the
#      portrait and the gold line come in the second half of that time. The
#      panel does not slide (slide_distance is 0). The first line types at once.
#    - A new line fades in, and the log glides up to it (scroll_speed).
#    - The options fade in one after the other. CONTINUE fades in with a
#      small pop. A hover paints a gold line under it.
#    - Another speaker: the portrait dips to dark and comes back.
#    - Close: the paint goes away, backward (close_time). The game state
#      changes at once, and the balloon takes no input while it closes.
#    - A dialogue cue: the paint goes away before the cue and comes back
#      after it.
#    - A time of 0 turns that animation off.
#
#  PAINT (D73)
#    Three small shaders in paint/ draw the painted parts. This script only
#    animates their "progress" value and gives them their size in pixels.
#      - PaintBackground (balloon_paint.gdshader): the dark panel, made of
#        brush strokes. It is wider
#        than the panel, because its rough left edge needs space.
#      - Divider and ContinueButton/Underline (paint_line.gdshader): a gold
#        brush line.
#      - ContinueButton/Splash (paint_splash.gdshader): the paint splash of
#        the move marker (D72). It loops by itself.
#    The look is in the materials of these nodes (the Inspector).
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

@export_group("Animation")
## Seconds for the panel to come in (0 = at once).
@export_range(0.0, 1.0, 0.01, "suffix:s") var open_time: float = 0.3
## Seconds for the panel to go out (0 = at once).
@export_range(0.0, 1.0, 0.01, "suffix:s") var close_time: float = 0.16
## How far to the right the panel starts and ends (pixels). 0 = no slide:
## the panel only appears with the paint strokes.
@export_range(0.0, 400.0, 1.0, "suffix:px") var slide_distance: float = 0.0
## The text and the portrait start to show when the paint is this far (0 to 1).
@export_range(0.0, 0.95, 0.05) var content_fade_start: float = 0.45
## Seconds for a new line to fade in.
@export_range(0.0, 1.0, 0.01, "suffix:s") var line_fade_time: float = 0.1
## How fast the log glides to the newest line (higher is faster, 0 = jump).
@export_range(0.0, 60.0, 0.5) var scroll_speed: float = 22.0
## Seconds for one option, and for CONTINUE, to fade in.
@export_range(0.0, 1.0, 0.01, "suffix:s") var option_fade_time: float = 0.08
## Seconds between two options.
@export_range(0.0, 0.5, 0.005, "suffix:s") var option_stagger: float = 0.03
## Seconds for the portrait to change to another speaker.
@export_range(0.0, 1.0, 0.01, "suffix:s") var portrait_swap_time: float = 0.12
## Seconds for CONTINUE to pop in. It starts at continue_pop_scale.
@export_range(0.0, 1.0, 0.01, "suffix:s") var continue_pop_time: float = 0.14
@export_range(0.3, 1.0, 0.05) var continue_pop_scale: float = 0.75
## Seconds for the gold line under CONTINUE to paint itself on a hover.
@export_range(0.0, 1.0, 0.01, "suffix:s") var underline_time: float = 0.1

const _PROGRESS: StringName = &"progress"
const _RECT_SIZE: StringName = &"rect_size"

var _resource: DialogueResource
var _game_states: Array = []
var _line: DialogueLine
var _typing_label: DialogueLabel
var _waiting_for_continue: bool = false
var _title_line_ids: Dictionary = {}  # line id -> true
var _closing: bool = false
var _scroll_pos: float = 0.0
var _open_tween: Tween
var _open_id: int = 0  # A new slide cancels an open that still waits.
var _portrait_tween: Tween
# How far the balloon is open: 0 = out, 1 = in place.
var _open_amount: float = 0.0
var _underline_tween: Tween
var _pop_tween: Tween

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
@onready var _paint: ColorRect = $PaintBackground
@onready var _divider: ColorRect = %Divider
@onready var _underline: ColorRect = %ContinueButton/Underline
@onready var _blocker: Control = $Blocker
@onready var _portrait_view: Control = $PortraitFrame/PortraitView


func _ready() -> void:
	set_process(false)  # On only while the log glides.
	_continue_button.hide()
	_continue_button.pressed.connect(_continue)
	_continue_button.mouse_entered.connect(_set_continue_hover.bind(true))
	_continue_button.mouse_exited.connect(_set_continue_hover.bind(false))
	# The paint shaders work in pixels, so the brush marks keep their size
	# when the window changes.
	for painted: ColorRect in [_paint, _divider, _underline]:
		painted.resized.connect(_update_paint_size.bind(painted))
		_update_paint_size(painted)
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
	_play_open()
	_show_line(await _resource.get_next_dialogue_line(cue, _game_states))


func _show_line(line: DialogueLine) -> void:
	if _closing:
		return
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
		_fade_in(_continue_button, option_fade_time)
		_pop_continue()


# Hides the balloon, plays every DialogueCue with this id and shows the
# balloon again. The cue covers the screen with the level transition.
func _play_cue(cue_id: String) -> void:
	await _slide_out()
	hide()
	for node: Node in get_tree().get_nodes_in_group(&"dialogue_cues"):
		var cue := node as DialogueCue
		if cue != null and cue.cue_id == cue_id:
			await cue.play()
	show()
	_play_open()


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
	_fade_in(label, line_fade_time)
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
		_fade_in(item, option_fade_time, i * option_stagger)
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
		_fade_in(leave, option_fade_time, responses.size() * option_stagger)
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
	if not response.is_allowed or _closing:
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
	if not _waiting_for_continue or _closing:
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
	if texture == _portrait.texture and _portrait_frame.visible:
		return
	if _portrait_tween != null:
		_portrait_tween.kill()
	if portrait_swap_time <= 0.0:
		_portrait.texture = texture
		_portrait_view.modulate = Color.WHITE
		_portrait_frame.show()
		return
	_portrait_tween = create_tween()
	if _portrait_frame.visible:
		# Another speaker: dip to dark, change the picture, come back.
		_portrait_tween.tween_property(_portrait_view, ^"modulate", Color.BLACK, portrait_swap_time * 0.5)
		_portrait_tween.tween_callback(func() -> void: _portrait.texture = texture)
	else:
		_portrait.texture = texture
		_portrait_view.modulate = Color.BLACK
		_portrait_frame.show()
	_portrait_tween.tween_property(_portrait_view, ^"modulate", Color.WHITE, portrait_swap_time * 0.5)


func _close() -> void:
	if _closing:
		return
	_closing = true
	_waiting_for_continue = false
	# The state changes at once, so the camera goes back while the panel leaves.
	GameManager.end_dialogue()
	if close_time <= 0.0:
		queue_free()
		return
	# The world gets its clicks back at once.
	_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await _slide_out()
	queue_free()


# --- Animation ----------------------------------------------------------------

# The brush strokes paint the panel, one after the other.
func _play_open() -> void:
	_open_id += 1
	var id: int = _open_id
	if _open_tween != null:
		_open_tween.kill()
	if open_time <= 0.0:
		_set_open(1.0)
		return
	_set_open(0.0)
	# The frame that makes the balloon can be long (it loads the portraits).
	# A tween that starts in it gets that long step and ends at once. So wait
	# for two frames.
	for i: int in 2:
		await get_tree().process_frame
	if _closing or id != _open_id or not is_inside_tree():
		return
	_open_tween = create_tween()
	_open_tween.tween_method(_set_open, 0.0, 1.0, open_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# The paint goes away. Used by the close and by a dialogue cue.
func _slide_out() -> void:
	_open_id += 1
	if _open_tween != null:
		_open_tween.kill()
	if close_time <= 0.0 or _open_amount <= 0.0:
		_set_open(0.0)
		return
	_open_tween = create_tween()
	_open_tween.tween_method(_set_open, _open_amount, 0.0, close_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _open_tween.finished


# 0 = out (to the right, not visible), 1 = in place.
func _set_open(amount: float) -> void:
	_open_amount = amount
	offset.x = (1.0 - amount) * slide_distance
	# The paint first. The text, the portrait and the gold line come when the
	# paint is partly on.
	_set_progress(_paint, amount)
	var content: float = smoothstep(content_fade_start, 1.0, amount)
	_panel.modulate.a = content
	_portrait_frame.modulate.a = content
	_set_progress(_divider, smoothstep(0.7, 1.0, amount))


func _set_progress(painted: ColorRect, value: float) -> void:
	(painted.material as ShaderMaterial).set_shader_parameter(_PROGRESS, value)


func _update_paint_size(painted: ColorRect) -> void:
	(painted.material as ShaderMaterial).set_shader_parameter(_RECT_SIZE, painted.size)


# CONTINUE comes in a little small and grows to its size, with a small bounce.
func _pop_continue() -> void:
	_set_progress(_underline, 0.0)
	if _pop_tween != null:
		_pop_tween.kill()
	_continue_button.scale = Vector2.ONE
	if continue_pop_time <= 0.0:
		return
	_continue_button.pivot_offset = _continue_button.size * 0.5
	_continue_button.scale = Vector2.ONE * continue_pop_scale
	_pop_tween = create_tween()
	_pop_tween.tween_property(_continue_button, ^"scale", Vector2.ONE, continue_pop_time) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# The mouse is on CONTINUE (or not any more): the gold line paints itself
# under the word (or goes away).
func _set_continue_hover(on: bool) -> void:
	if _underline_tween != null:
		_underline_tween.kill()
	var target: float = 1.0 if on else 0.0
	if underline_time <= 0.0:
		_set_progress(_underline, target)
		return
	var from: float = (_underline.material as ShaderMaterial).get_shader_parameter(_PROGRESS)
	_underline_tween = create_tween()
	_underline_tween.tween_method(
			func(value: float) -> void: _set_progress(_underline, value), from, target, underline_time) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# Fades an item in from transparent. A time of 0 does nothing.
func _fade_in(item: CanvasItem, time: float, delay: float = 0.0) -> void:
	_stop_fade(item)
	if time <= 0.0:
		return
	item.modulate.a = 0.0
	var tween: Tween = item.create_tween()
	tween.tween_property(item, ^"modulate:a", 1.0, time).set_delay(delay)
	item.set_meta(&"fade", tween)


func _stop_fade(item: CanvasItem) -> void:
	if item.has_meta(&"fade"):
		(item.get_meta(&"fade") as Tween).kill()
		item.remove_meta(&"fade")
		item.modulate.a = 1.0


# The log glides to the newest line. It runs only until it arrives, so the
# player can still scroll up to read old lines.
func _process(delta: float) -> void:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	var target: float = maxf(bar.max_value - bar.page, 0.0)
	_scroll_pos = lerpf(_scroll_pos, target, 1.0 - exp(-scroll_speed * delta))
	if absf(target - _scroll_pos) < 0.5:
		_scroll_pos = target
		set_process(false)
	_scroll.scroll_vertical = int(round(_scroll_pos))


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
		_stop_fade(child as CanvasItem)
		(child as CanvasItem).modulate.a = old_line_alpha
		if calm_old_lines and child is RichTextLabel and child != _typing_label:
			_calm(child)


func _clear_responses() -> void:
	for child: Node in _responses.get_children():
		_responses.remove_child(child)
		child.queue_free()


func _scroll_to_bottom() -> void:
	if scroll_speed <= 0.0:
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
		return
	if not is_processing():
		_scroll_pos = _scroll.scroll_vertical
		set_process(true)


# A click on the panel skips the typing, or continues.
func _on_panel_gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_skip_or_continue()


func _unhandled_input(event: InputEvent) -> void:
	if _closing:
		return  # The world has the input again.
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
	if _closing:
		return
	if is_instance_valid(_typing_label) and _typing_label.is_typing:
		_typing_label.skip_typing()
	elif _waiting_for_continue:
		_continue()
