extends Control

@onready var _title: GameTitle = $game_title
@onready var _continue_option: menu_option = $menu_options/continue
@onready var _settings_option: menu_option = $menu_options/settings
@onready var _main_menu_option: menu_option = $menu_options/main_menu


# Registers the pause screen, connects buttons, and syncs the title to the player's mood.
func _ready() -> void:
	_continue_option.pressed.connect(_on_continue_pressed)
	_settings_option.pressed.connect(_on_settings_pressed)
	_main_menu_option.pressed.connect(_on_main_menu_pressed)
	EmotionManager.mood_changed.connect(_on_mood_changed)
	_title.set_mood(EmotionManager.get_mood(), true)
	UiManager.register_screen(&"pause_menu", self)


# Updates the static pause title whenever the protagonist's mood changes.
func _on_mood_changed(new_mood: String, _old_mood: String) -> void:
	_title.set_mood(new_mood, true)


# Resumes the game from pause through GameManager.
func _on_continue_pressed() -> void:
	GameManager.toggle_pause()


# Switches from the pause menu to the settings screen.
func _on_settings_pressed() -> void:
	UiManager.hide_screen(&"pause_menu")
	UiManager.show_screen(&"settings")


# Unpauses the tree and returns to the main menu state.
func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	GameManager.change_state(GameManager.State.MAIN_MENU)
