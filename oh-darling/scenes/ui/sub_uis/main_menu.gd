extends Control

@onready var _title: GameTitle = $game_title
@onready var _play_option: menu_option = $menu_options/play
@onready var _continue_option: menu_option = $menu_options/continue
@onready var _settings_option: menu_option = $menu_options/settings


# Registers the screen, connects option buttons, and syncs initial visibility state.
func _ready() -> void:
	_play_option.pressed.connect(_on_play_pressed)
	_continue_option.pressed.connect(_on_continue_pressed)
	_settings_option.pressed.connect(_on_settings_pressed)
	visibility_changed.connect(_on_visibility_changed)
	_title.mood_shown.connect(_on_title_mood_shown)
	GameManager.state_changed.connect(_on_game_state_changed)
	UiManager.register_screen(&"main_menu", self)
	_on_visibility_changed()


# Starts or stops the title rhythm animation and refreshes save availability on visibility change.
func _on_visibility_changed() -> void:
	if visible:
		_continue_option.disabled = not SaveManager.has_save()
		_start_title_rhythm()
		_on_title_mood_shown(_title.get_cycle_mood())
	else:
		_stop_title_rhythm()


# The town behind the menu shows the mood of the title picture (D58). Only the
# look changes (the mood filter and the weather), not the emotions.
func _on_title_mood_shown(mood: String) -> void:
	get_tree().call_group(&"mood_preview", &"preview_mood", mood)


# The game left the main menu: the town shows the real mood again. The
# Settings screen of the main menu keeps the preview.
func _on_game_state_changed(_new_state: GameManager.State, old_state: GameManager.State) -> void:
	if old_state == GameManager.State.MAIN_MENU:
		get_tree().call_group(&"mood_preview", &"end_preview")


# Connects the title to AudioManager's beat signal if available, or starts the fallback timer.
func _start_title_rhythm() -> void:
	# TODO (T13 Audio): emit signal beat_occurred(beat_index: int) from AudioManager to drive this automatically.
	if AudioManager.has_signal("beat_occurred"):
		if not AudioManager.beat_occurred.is_connected(_title.on_music_beat):
			AudioManager.beat_occurred.connect(_title.on_music_beat)
	else:
		_title.start_rhythm_loop()


# Disconnects the audio beat signal and halts any local title rhythm loop.
func _stop_title_rhythm() -> void:
	if AudioManager.has_signal("beat_occurred") and AudioManager.beat_occurred.is_connected(_title.on_music_beat):
		AudioManager.beat_occurred.disconnect(_title.on_music_beat)
	_title.stop_rhythm_loop()


# Starts a fresh game through GameManager.
func _on_play_pressed() -> void:
	GameManager.new_game()


# Loads the existing autosave through GameManager.
func _on_continue_pressed() -> void:
	GameManager.continue_game()


# Switches from the main menu to the settings screen.
func _on_settings_pressed() -> void:
	UiManager.hide_screen(&"main_menu")
	UiManager.show_screen(&"settings")


# Exits the application.
func _on_quit_pressed() -> void:
	get_tree().quit()
