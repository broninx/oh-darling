extends Control

# The graphics and audio controls are the GraphicsSettings panel
# (scenes/ui/graphics_settings/). It needs nothing from this script.
@onready var _back_option: menu_option = %back


# Hides settings on startup, registers with UiManager, and connects signals.
func _ready() -> void:
	visible = false
	_back_option.pressed.connect(_on_back_pressed)
	GameManager.state_changed.connect(_on_game_state_changed)
	UiManager.register_screen(&"settings", self)


# Closes settings and restores the menu matching the current game state.
func _on_back_pressed() -> void:
	UiManager.hide_screen(&"settings")
	if GameManager.state == GameManager.State.PAUSED:
		UiManager.show_screen(&"pause_menu")
	elif GameManager.state == GameManager.State.MAIN_MENU:
		UiManager.show_screen(&"main_menu")


# Ensures settings closes automatically if the game state changes (e.g. unpausing via ESC).
func _on_game_state_changed(_new_state: GameManager.State, _old_state: GameManager.State) -> void:
	if visible:
		UiManager.hide_screen(&"settings")
