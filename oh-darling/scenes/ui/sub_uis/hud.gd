extends Control


# Connects to GameManager state changes and sets initial HUD visibility.
func _ready() -> void:
	UiManager.register_screen(&"hud", self)


# Updates HUD visibility whenever the game state changes.
func _on_game_state_changed(new_state: GameManager.State, _old_state: GameManager.State) -> void:
	_update_visibility(new_state)

# Shows the HUD overlay only during exploration.
func _update_visibility(current_state: GameManager.State) -> void:
	self.visible = current_state == GameManager.State.EXPLORATION
