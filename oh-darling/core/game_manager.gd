# ==============================================================================
#  GAME MANAGER  (autoload)
# ==============================================================================
#  TASK
#    Own the GAME STATE and run the main loop. It is the "conductor": it does
#    not play any instrument. It tells the others when to start.
#
#        EXPLORATION --(player clicks NPC)--> DIALOGUE
#        DIALOGUE    --(dialogue ends)------> EXPLORATION  (+ autosave)
#        EXPLORATION <-(journal key / ESC)--> JOURNAL      (tree paused)
#        EXPL/DIAL   --(pause key)----------> PAUSED       (tree paused)
#
#  OWNS
#    - state : MAIN_MENU, EXPLORATION, DIALOGUE, PAUSED or JOURNAL
#
#  SIGNALS IT SENDS
#    - state_changed(new_state, old_state)
#    - dialogue_line_shown(line)        : one line of the open dialogue was
#                                         shown. Others listen to this, not to
#                                         the plugin (README: only GameManager
#                                         talks to DialogueManager).
#
#  SIGNALS IT LISTENS TO
#    - DialogueManager.dialogue_ended   (plugin signal, wip)
#    - DialogueManager.got_dialogue     (plugin signal, sent again as
#                                         dialogue_line_shown)
#
#  PUBLIC API
#    - start_dialogue(resource, title)  : THE only way to open a dialogue.
#                                         NPCs and objects call this on click.
#    - end_dialogue()                   : returns to EXPLORATION and autosaves
#    - on_choice_made()                 : hook for the dialogue balloon (see TODO)
#    - new_game() / continue_game()
#    - return_to_main_menu()            : ends the game. The clock, the
#                                         emotions and the main scene start
#                                         again, as when the game opens (D58).
#    - toggle_pause()                   : pauses/resumes, or closes JOURNAL
#    - toggle_journal()                 : opens/closes JOURNAL in EXPLORATION
#    - change_state(new_state)
#
#  WHY start_dialogue() IS HERE
#    The state must change BEFORE the balloon opens, so the player cannot
#    click the world during a dialogue. One entry point = no mistakes.
#
#  THE BALLOON SCENE
#    The balloon (the project setting dialogue_manager/runtime/balloon_path)
#    is loaded once, in the background, when the game starts, and kept. The
#    plugin would load it again for each dialogue: about 160 ms (it holds the
#    portraits and its own mood filter), a freeze each time a dialogue opens.
#
#  MUST NOT
#    - Know the content of a dialogue, or any NPC.
#    - Change emotion or time values. Dialogue files do that.
#
#  TODO (team decision)
#    - Autosave now happens when a dialogue ENDS. The core loop says "after
#      each choice". If we want that, the balloon calls on_choice_made().
#      Then we must decide what "Continue" does if the player quit in the
#      middle of a dialogue.
#    - If our dialogue implementation does not send dialogue_ended, the balloon must
#      call GameManager.end_dialogue() itself when it closes.
#    - new_game() / continue_game() must also load MainScene. Main does this.
# ==============================================================================
extends Node
## Game state and main loop.

signal state_changed(new_state: State, old_state: State)
## One line of the open dialogue was shown. [param line] is the plugin's DialogueLine.
signal dialogue_line_shown(line: Variant)

enum State {
	MAIN_MENU,
	EXPLORATION,
	DIALOGUE,
	PAUSED,
	JOURNAL,
}

var state: State = State.MAIN_MENU
var _state_before_pause: State = State.EXPLORATION
var _balloon_path: String = ""
var _balloon_scene: PackedScene  # Kept, so it is not loaded again (see the banner).


func _ready() -> void:
	# This node must still work when the tree is paused (to unpause).
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The plugin is an autoload too. We look for it by path, so the project
	# still runs before the plugin is installed.
	var dialogue_manager: Node = get_node_or_null("/root/DialogueManager")
	if dialogue_manager and dialogue_manager.has_signal("dialogue_ended"):
		dialogue_manager.dialogue_ended.connect(_on_dialogue_ended)
	if dialogue_manager and dialogue_manager.has_signal("got_dialogue"):
		dialogue_manager.got_dialogue.connect(_on_got_dialogue)
	_balloon_path = ProjectSettings.get_setting("dialogue_manager/runtime/balloon_path", "")
	if ResourceLoader.exists(_balloon_path):
		ResourceLoader.load_threaded_request(_balloon_path)
	if OS.is_debug_build():
		_debug_ready()

func _debug_ready()->void:
	new_game()
	#state = State.EXPLORATION

func _unhandled_input(event: InputEvent) -> void:
	# Add the action "pause" in Project Settings > Input Map.
	if InputMap.has_action("pause") and event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
	var pressed_journal := false
	if InputMap.has_action("toggle_journal"):
		pressed_journal = event.is_action_pressed("toggle_journal")
	elif event is InputEventKey and event.pressed and not event.echo:
		pressed_journal = (event.keycode == KEY_TAB)

	if pressed_journal and (state == State.EXPLORATION or state == State.JOURNAL):
		toggle_journal()
		get_viewport().set_input_as_handled()


func change_state(new_state: State) -> void:
	if new_state == state:
		return
	var old_state: State = state
	state = new_state
	state_changed.emit(new_state, old_state)


func new_game() -> void:
	SaveManager.delete_save()
	TimeManager.reset()
	EmotionManager.reset()
	change_state(State.EXPLORATION)
	# TODO, load start scene (from a default save?)



## Ends the game and shows the main menu, as when the game opens.
## The main scene is loaded again, so the level, the player, the NPCs, the
## dialogue balloon and the UI are new. The managers are autoloads: they stay,
## so the clock, the emotions, the story events and the evidence are reset
## here. AudioManager stops the place sounds when the state becomes MAIN_MENU.
func return_to_main_menu() -> void:
	get_tree().paused = false
	_state_before_pause = State.EXPLORATION
	TimeManager.reset()
	EmotionManager.reset()
	EventManager.reset()
	EvidenceManager.reset()
	change_state(State.MAIN_MENU)
	get_tree().reload_current_scene()


func continue_game() -> void:
	if SaveManager.load_game():
		change_state(State.EXPLORATION)


## Open a dialogue. The only valid entry point.
func start_dialogue(resource: Resource, title: String = "start") -> void:
	if state != State.EXPLORATION:
		push_warning("start_dialogue() works only in EXPLORATION.")
		return
	# TODO WIP!
	var dialogue_manager: Node = get_node_or_null("/root/DialogueManager")
	if dialogue_manager == null:
		push_error("The Dialogue Manager plugin is not enabled.")
		return
	change_state(State.DIALOGUE)
	var balloon: PackedScene = _get_balloon_scene()
	if balloon != null:
		dialogue_manager.show_dialogue_balloon_scene(balloon, resource, title)
	else:
		dialogue_manager.show_dialogue_balloon(resource, title)


# The balloon scene, loaded in the background in _ready(). If the load is not
# finished yet, this waits for it.
func _get_balloon_scene() -> PackedScene:
	if _balloon_scene == null and ResourceLoader.exists(_balloon_path):
		if ResourceLoader.load_threaded_get_status(_balloon_path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_balloon_scene = load(_balloon_path) as PackedScene
		else:
			_balloon_scene = ResourceLoader.load_threaded_get(_balloon_path) as PackedScene
	return _balloon_scene


func end_dialogue() -> void:
	if state != State.DIALOGUE:
		return
	#SaveManager.save()
	change_state(State.EXPLORATION)


## Hook for the dialogue balloon. Call it after each player choice
## if the team wants autosave after each choice.
func on_choice_made() -> void:
	SaveManager.save()


func toggle_pause() -> void:
	if state == State.JOURNAL:
		toggle_journal()
		return
	if state == State.PAUSED:
		print("paused")
		get_tree().paused = false
		change_state(_state_before_pause)
	elif state == State.EXPLORATION or state == State.DIALOGUE:
		_state_before_pause = state
		get_tree().paused = true
		change_state(State.PAUSED)
		
# Add the action "journal" in Project Settings > Input Map.
func toggle_journal() -> void:
	if state == State.JOURNAL:
		get_tree().paused = false
		change_state(State.EXPLORATION)
	elif state == State.EXPLORATION:
		get_tree().paused = true
		change_state(State.JOURNAL)
	
func _on_dialogue_ended(_resource: Resource = null) -> void:
	end_dialogue()


func _on_got_dialogue(line: Variant) -> void:
	dialogue_line_shown.emit(line)
