# ==============================================================================
#  ECHO SPOT  (component, task T11)
# ==============================================================================
#  TASK
#    One object (or one place) that the player sees differently in fog and
#    storm: a thing that is not really there (GDD: Echoes). Each object
#    changes in its own way:
#      - it CHANGES: in that mood the real object (normal) hides and its
#        variant shows (storm_echo / fog_echo). Example: the calendar with
#        every day crossed out.
#      - it MOVES: in that mood the object goes to a Marker3D (storm_spot /
#        fog_spot), with its position and turn. Example: the mirror turned
#        to the wall.
#      - both: the variant shows at the spot.
#      - The Distortion decides IF: from min_distortion up. (Level 1 for
#        small things, 2 for presences and symbols, 3 for the big ones.)
#      - The mood decides WHICH: storm is grand (golden light, everything
#        turns to the protagonist), fog is threatening (faces turning away,
#        objects that accuse). The Distortion exists only in fog and storm.
#      - It appears or goes away only when the camera does not see it, or
#        when a dialogue ends (GDD: Staging Rule).
#      - When the player SEES it (on screen for seen_time seconds, while
#        exploring) it sends echo_seen, and the EmotionChain counts it for
#        paranoia (GDD: "Echoes feed the paranoia"). Once per spot per day.
#
#  HOW TO USE
#    1. Instance echo_spot.tscn in the level, next to the object.
#    2. Normal = the real object (it can be a mesh inside a .glb: Editable
#       Children). Leave it empty for an Echo that appears from nothing.
#    3. For a change: add the variant as a child of the spot, and set Storm
#       Echo or Fog Echo. Only visuals: no collision, no InteractionComponent.
#    4. For a move: add a Marker3D where the object goes (turn it too), and
#       set Storm Spot or Fog Spot.
#    5. Set Min Distortion. Use only what the object needs: an empty field
#       means "nothing for that mood".
#    The variants are hidden when the scene starts. The real object stays
#    clickable even when a variant hides it: the dialogue chooses the text
#    with "if EmotionManager.get_mood() == ...".
#
#  SIGNALS IT SENDS
#    - echo_changed(mood) : "storm", "fog" or "" (normal). Once at start too.
#    - echo_seen(level)   : the player saw the changed or moved object.
#                           level = the Distortion level.
#
#  SIGNALS IT LISTENS TO
#    - EmotionManager.mood_changed, EmotionManager.distortion_changed
#    - GameManager.state_changed : the end of a dialogue, and "exploring".
#    - TimeManager.day_changed   : a new day, the Echo can count again.
#
#  RULES
#    - It only reads the emotions. The paranoia changes in EmotionChain
#      (call_group "emotion_chain", add_seen_echo), only with
#      EmotionManager.shift().
#    - It checks the camera only while a change waits, or while a shown Echo
#      is not seen yet (_process off otherwise).
#    - "Seen" and "not seen" use ViewCheck: the centre and the corners of
#      the object, where it is and where it goes, inside the frame and not
#      behind a wall. A part of it on screen is enough.
#    - After each change it calls invalidate() in the group "paint_bake", like
#      the InteriorZone: in the baked moods (fog) the painted tiles would
#      keep the old picture.
#    - A moved object goes back to its place when the mood ends (also off
#      screen, or after a dialogue).
# ==============================================================================
class_name EchoSpot
extends Node3D
## One object seen differently in fog and storm: it changes (a variant) or moves (a Marker3D), from a Distortion level.

## Sent when the object changes: "storm", "fog" or "" (normal). Also once at start.
signal echo_changed(mood: String)
## Sent when the player saw the changed object (once per spot per day). level = the Distortion level.
signal echo_seen(level: int)

const GROUP: StringName = &"echo_spots"
const CHAIN_GROUP: StringName = &"emotion_chain"
const PAINT_BAKE_GROUP: StringName = &"paint_bake"

## The real object. Empty: the Echo appears from nothing.
@export var normal: Node3D
@export_group("Storm")
## The object in storm (grand). Empty: the real object stays (and moves, with Storm Spot).
@export var storm_echo: Node3D
## Where the object goes in storm (position and turn). Empty: it does not move.
@export var storm_spot: Node3D
@export_group("Fog")
## The object in fog (threatening). Empty: the real object stays (and moves, with Fog Spot).
@export var fog_echo: Node3D
## Where the object goes in fog (position and turn). Empty: it does not move.
@export var fog_spot: Node3D
@export_group("")
## The lowest Distortion level of this Echo.
@export_range(1, 3) var min_distortion: int = 2
## How long the changed object must stay on screen to count as seen.
@export_range(0.0, 5.0, 0.1, "suffix:s") var seen_time: float = 1.0

## The state now: "storm", "fog" or "" (normal).
var shown: String = ""

var _want: String = ""
var _level: int = 0
var _exploring: bool = false
var _seen_today: bool = false
var _seen_timer: float = 0.0
## Where each object is when the scene starts: {Node3D: Transform3D}.
var _homes: Dictionary = {}
## The ViewCheck points of each object at its home: {Node3D: PackedVector3Array}.
var _home_points: Dictionary = {}


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)
	for node: Node3D in [normal, storm_echo, fog_echo]:
		if node != null:
			_homes[node] = node.global_transform
			_home_points[node] = ViewCheck.points_of(node)
	for node: Node3D in [storm_echo, fog_echo]:
		if node != null:
			node.visible = false
	EmotionManager.mood_changed.connect(_on_emotion_changed.unbind(2))
	EmotionManager.distortion_changed.connect(_on_emotion_changed.unbind(2))
	GameManager.state_changed.connect(_on_state_changed)
	TimeManager.day_changed.connect(_on_day_changed)
	_exploring = GameManager.state == GameManager.State.EXPLORATION
	_level = EmotionManager.get_distortion()
	_want = _wanted()
	_apply() # At once when the scene loads.


func _wanted() -> String:
	if _level < min_distortion:
		return ""
	var mood: String = EmotionManager.get_mood()
	if (mood == "storm" or mood == "fog") and _moved(mood) != null:
		return mood
	return ""


# The object that shows in that mood: the variant, or the real object if it moves.
func _moved(mood: String) -> Node3D:
	var variant: Node3D = storm_echo if mood == "storm" else fog_echo
	if variant != null:
		return variant
	var spot: Node3D = storm_spot if mood == "storm" else fog_spot
	return normal if spot != null else null


# Where the object of that mood is: at the spot, or at its home.
func _place(mood: String) -> Transform3D:
	var spot: Node3D = storm_spot if mood == "storm" else fog_spot
	var node: Node3D = _moved(mood)
	return spot.global_transform if spot != null else _homes[node]


# The ViewCheck points of a state ("" = the real object at home).
func _state_points(mood: String) -> PackedVector3Array:
	var node: Node3D = normal if mood == "" else _moved(mood)
	if node == null:
		return PackedVector3Array([global_position])
	var place: Transform3D = _homes[node] if mood == "" else _place(mood)
	var move: Transform3D = place * (_homes[node] as Transform3D).affine_inverse()
	var points: PackedVector3Array = []
	for point: Vector3 in _home_points[node]:
		points.append(move * point)
	return points


func _on_emotion_changed() -> void:
	_level = EmotionManager.get_distortion()
	_want = _wanted()
	_update_process()


func _on_state_changed(new_state: GameManager.State, old_state: GameManager.State) -> void:
	_exploring = new_state == GameManager.State.EXPLORATION
	if old_state == GameManager.State.DIALOGUE and _want != shown:
		_apply() # GDD: the swap can happen after a dialogue.
	_update_process()


func _on_day_changed(_new_day: int) -> void:
	_seen_today = false
	_update_process()


func _update_process() -> void:
	var waiting: bool = _want != shown
	var to_see: bool = shown != "" and not _seen_today and _exploring
	set_process(waiting or to_see)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _want != shown:
		# Wait until nobody sees the object where it is now and where it goes.
		if not ViewCheck.can_see(camera, _state_points(shown)) \
				and not ViewCheck.can_see(camera, _state_points(_want)):
			_apply()
		return
	if shown == "" or _seen_today or not _exploring:
		set_process(false)
		return
	if ViewCheck.can_see(camera, _state_points(shown)):
		_seen_timer += delta
		if _seen_timer >= seen_time:
			_seen_today = true
			echo_seen.emit(_level)
			get_tree().call_group(CHAIN_GROUP, "add_seen_echo", _level)
			set_process(false)
	else:
		_seen_timer = 0.0 # It must stay on screen, not come and go.


func _apply() -> void:
	shown = _want
	_seen_timer = 0.0
	# Everything back home first.
	for node: Node3D in _homes:
		node.global_transform = _homes[node]
	if normal != null:
		normal.visible = true
	for node: Node3D in [storm_echo, fog_echo]:
		if node != null:
			node.visible = false
	if shown != "":
		var node: Node3D = _moved(shown)
		if node != normal and normal != null:
			normal.visible = false
		node.visible = true
		node.global_transform = _place(shown)
	echo_changed.emit(shown)
	get_tree().call_group(PAINT_BAKE_GROUP, &"invalidate") # Fog tiles are baked.
	_update_process()
