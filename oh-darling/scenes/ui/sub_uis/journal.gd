extends Control

@onready var cover_inside: Control = $book_container/left_page/cover_inside
@onready var cover_title: Label = $book_container/left_page/cover_inside/cover_title
@onready var pin_board: Control = $book_container/left_page/evidence_pin_board
@onready var evidence_photo: TextureRect = $book_container/left_page/evidence_pin_board/evidence_photo

@onready var index_page: Control = $book_container/right_page/index_page
@onready var index_header: Label = $book_container/right_page/index_page/index_header
@onready var index_list: VBoxContainer = $book_container/right_page/index_page/index_list
@onready var notes_page: Control = $book_container/right_page/notes_page
@onready var evidence_title: Label = $book_container/right_page/notes_page/evidence_title
@onready var notes_scroll: ScrollContainer = $book_container/right_page/notes_page/notes_scroll
@onready var thoughts_log: RichTextLabel = $book_container/right_page/notes_page/notes_scroll/thoughts_log

@onready var prev_button: Button = $book_container/prev_page
@onready var next_button: Button = $book_container/next_page
@onready var index_button: Button = $book_container/index
@onready var book_container: TextureRect = $book_container

@export var cover_spread_texture: Texture2D
@export var open_spread_texture: Texture2D
@export var typing_chars_per_sec: float = 45.0

const DEFAULT_INK: Color = Color.BLACK

const MOOD_STYLES: Dictionary = {
	"fog": {
		"color": "#5c626b",
		"prefix": "[i]",
		"suffix": "[/i]",
		},
	"overcast": {
		"color": "#2b3d4f",
		"prefix": "",
		"suffix": "",
		},
	"clear": {
		"color": "#000000",
		"prefix": "",
		"suffix": "",
		},
	"bright": {
		"color": "#7a4b00",
		"prefix": "",
		"suffix": "",
		},
	"storm": {
		"color": "#7c1111",
		"prefix": "[b]",
		"suffix": "[/b]",
		},
	}

var discovered_ids: Array[String] = []
var current_spread: int = 0

var _typing_tween: Tween = null
var _hover_tween: Tween = null
var _photo_hover_value: float = 0.0
var _is_photo_hovered: bool = false


func _ready() -> void:
	visible = false
	_apply_default_colors()

	prev_button.pressed.connect(_on_prev_pressed)
	next_button.pressed.connect(_on_next_pressed)
	index_button.pressed.connect(_on_index_pressed)
	visibility_changed.connect(_on_visibility_changed)

	evidence_photo.mouse_filter = Control.MOUSE_FILTER_STOP
	evidence_photo.gui_input.connect(_on_photo_gui_input)
	evidence_photo.mouse_entered.connect(_on_photo_mouse_entered)
	evidence_photo.mouse_exited.connect(_on_photo_mouse_exited)

	EvidenceManager.thought_recorded.connect(_on_thought_recorded)
	EvidenceManager.journal_reloaded.connect(_on_journal_reloaded)
	UiManager.register_screen(&"journal", self)


func _apply_default_colors() -> void:
	cover_title.add_theme_color_override("font_color", DEFAULT_INK)
	index_header.add_theme_color_override("font_color", DEFAULT_INK)
	evidence_title.add_theme_color_override("font_color", DEFAULT_INK)
	thoughts_log.bbcode_enabled = true
	thoughts_log.add_theme_color_override("default_color", DEFAULT_INK)


func _on_visibility_changed() -> void:
	if visible:
		_refresh_journal()
	else:
		_stop_typing()
		_reset_photo_hover()


func _on_journal_reloaded() -> void:
	if visible:
		_refresh_journal()


func _refresh_journal() -> void:
	discovered_ids = EvidenceManager.get_found_evidence_ids()
	_build_index()
	show_spread(0)


func _build_index() -> void:
	for child in index_list.get_children():
		child.queue_free()

	if discovered_ids.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No clues recorded yet."
		empty_label.add_theme_color_override("font_color", DEFAULT_INK)
		index_list.add_child(empty_label)
		return

	for i in range(discovered_ids.size()):
		var id: String = discovered_ids[i]
		var data: Dictionary = EvidenceManager.get_evidence_data(id)
		var btn := Button.new()
		btn.text = "%d. %s" % [i + 1, data.get("title", id)]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.flat = true
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_color_override("font_color", DEFAULT_INK)
		btn.add_theme_color_override("font_hover_color", Color("#555555"))
		btn.add_theme_color_override("font_pressed_color", Color("#333333"))
		var target_spread: int = i + 1
		btn.pressed.connect(func(): show_spread(target_spread))
		index_list.add_child(btn)


func show_spread(index: int) -> void:
	_stop_typing()
	_reset_photo_hover()

	current_spread = clampi(index, 0, discovered_ids.size())
	var is_cover := (current_spread == 0)

	book_container.texture = cover_spread_texture if is_cover else open_spread_texture
	cover_inside.visible = is_cover
	index_page.visible = is_cover
	pin_board.visible = not is_cover
	notes_page.visible = not is_cover

	prev_button.visible = current_spread > 0
	next_button.visible = current_spread < discovered_ids.size()
	index_button.visible = not is_cover

	if not is_cover:
		_populate_evidence_spread(discovered_ids[current_spread - 1])


func _populate_evidence_spread(id: String) -> void:
	var data: Dictionary = EvidenceManager.get_evidence_data(id)
	evidence_title.text = data.get("title", "")

	var icon_path: String = data.get("icon", "")
	if icon_path != "" and ResourceLoader.exists(icon_path):
		evidence_photo.texture = load(icon_path)
	else:
		evidence_photo.texture = null

	var entries: Array[Dictionary] = EvidenceManager.get_thoughts_for_evidence(id)
	var blocks: PackedStringArray = []
	for entry in entries:
		var block: String = _build_thought_block(entry)
		if not block.is_empty():
			blocks.append(block)

	thoughts_log.visible_characters = -1
	thoughts_log.text = "\n\n".join(blocks)
	notes_scroll.scroll_vertical = 0

	_update_photo_interactivity()


func _format_thought_by_mood(text: String, mood: String) -> String:
	var style: Dictionary = MOOD_STYLES.get(mood.to_lower(), MOOD_STYLES["clear"])
	var color_hex: String = style.get("color", "#000000")
	var prefix: String = style.get("prefix", "")
	var suffix: String = style.get("suffix", "")
	return "[color=%s]%s%s%s[/color]" % [color_hex, prefix, text, suffix]


func _build_thought_block(entry: Dictionary) -> String:
	var mood: String = entry.get("mood", "clear")
	var text: String = entry.get("text", "")
	if text.is_empty():
		return ""
	return _format_thought_by_mood(text, mood)


func _can_inspect_current_evidence() -> bool:
	if current_spread <= 0 or current_spread > discovered_ids.size():
		return false
	var current_id: String = discovered_ids[current_spread - 1]
	return EvidenceManager.has_new_found_thought(current_id)


func _update_photo_interactivity() -> void:
	var can_inspect: bool = _can_inspect_current_evidence()
	var is_typing: bool = _typing_tween != null and _typing_tween.is_running()
	var interactive: bool = can_inspect or is_typing

	evidence_photo.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if interactive else Control.CURSOR_ARROW
	)

	if _is_photo_hovered and can_inspect:
		_animate_photo_hover(1.0)
	else:
		_animate_photo_hover(0.0)


func _on_photo_mouse_entered() -> void:
	_is_photo_hovered = true
	_update_photo_interactivity()


func _on_photo_mouse_exited() -> void:
	_is_photo_hovered = false
	_animate_photo_hover(0.0)


func _animate_photo_hover(target: float) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hover_tween.tween_method(_set_photo_hover, _photo_hover_value, target, 0.12)


func _set_photo_hover(value: float) -> void:
	_photo_hover_value = value
	var mat := evidence_photo.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("hover_amount", value)


func _reset_photo_hover() -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = null
	_is_photo_hovered = false
	_set_photo_hover(0.0)


func _on_photo_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_on_evidence_photo_clicked()


func _on_evidence_photo_clicked() -> void:
	if current_spread <= 0 or current_spread > discovered_ids.size():
		return

	if _typing_tween != null and _typing_tween.is_running():
		_stop_typing()
		_scroll_to_bottom.call_deferred()
		_update_photo_interactivity()
		return

	if not _can_inspect_current_evidence():
		return

	var current_id: String = discovered_ids[current_spread - 1]
	EvidenceManager.discover_evidence(current_id)
	_update_photo_interactivity()


func _on_thought_recorded(entry: Dictionary) -> void:
	if not visible or current_spread <= 0:
		return
	var current_id: String = discovered_ids[current_spread - 1]
	if entry.get("evidence_id", "") != current_id:
		return
	_append_thought_typed(entry)
	_update_photo_interactivity()


func _append_thought_typed(entry: Dictionary) -> void:
	_stop_typing()

	var block: String = _build_thought_block(entry)
	if block.is_empty():
		return

	var start_chars: int = thoughts_log.get_total_character_count()
	if thoughts_log.text.is_empty():
		thoughts_log.text = block
	else:
		thoughts_log.text += "\n\n" + block

	var end_chars: int = thoughts_log.get_total_character_count()
	if end_chars <= start_chars:
		return

	thoughts_log.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	thoughts_log.visible_characters = start_chars

	var duration: float = float(end_chars - start_chars) / maxf(typing_chars_per_sec, 1.0)
	_typing_tween = create_tween()
	_typing_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_typing_tween.tween_method(_on_typing_step, start_chars, end_chars, duration)
	_typing_tween.finished.connect(func():
		thoughts_log.visible_characters = -1
		_typing_tween = null
		_scroll_to_bottom.call_deferred()
		_update_photo_interactivity()
	)


func _on_typing_step(char_count: int) -> void:
	thoughts_log.visible_characters = char_count
	_scroll_to_bottom()


func _scroll_to_bottom() -> void:
	var v_bar: VScrollBar = notes_scroll.get_v_scroll_bar()
	if v_bar != null:
		notes_scroll.scroll_vertical = int(v_bar.max_value)


func _stop_typing() -> void:
	if _typing_tween != null and _typing_tween.is_valid():
		_typing_tween.kill()
	_typing_tween = null
	thoughts_log.visible_characters = -1


func _on_prev_pressed() -> void:
	show_spread(current_spread - 1)


func _on_next_pressed() -> void:
	show_spread(current_spread + 1)


func _on_index_pressed() -> void:
	show_spread(0)