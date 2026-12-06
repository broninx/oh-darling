# ==============================================================================
#  DIALOGUE LINE COUNTER  (helper of EmotionImpact)
# ==============================================================================
#  TASK
#    Guess how many "equal part" lines are still to come in a dialogue
#    (lines with [#push], or lines of ONE character), and how much push the
#    lines with [#push=0.25] still ask for. EmotionImpact uses it to split
#    the push in equal parts. It also says if the dialogue has [#push] tags.
#
#  HOW IT GUESSES
#    It reads the compiled lines of the DialogueResource (the same data the
#    Dialogue Manager plugin uses). Where the dialogue branches (answers,
#    if / elif / else, random lines), it takes the AVERAGE of the branches.
#    The guess is made again at every line, so it gets better as the player
#    chooses. It is only a guess: EmotionImpact gives the rest at the end, so
#    the total is always right.
#
#  MUST NOT
#    - Change the dialogue or call the plugin. It only reads data.
# ==============================================================================
class_name DialogueLineCounter
extends RefCounted
## Guesses the lines of one character that are still to come in a dialogue.

const MAX_LINES: int = 5000  # Stops a very long or broken dialogue.
const END_IDS: Array[String] = ["", "end", "end!", "null"]
## read_push() gives this for a bare [#push] tag: the line gets an equal part.
const EQUAL_PART: float = -1.0

## True after a walk that met a [#push] or [#push=...] tag.
var found_tags: bool = false

var _character: String
var _memo: Dictionary = { }  # "path@id" -> Vector2(lines, push)
var _visiting: Dictionary = { }  # Stops loops (=> back to an earlier title).
var _resources: Array[Resource] = []  # Files met on the way (imports).
var _steps: int = 0


## character_name: its lines count as equal parts. Empty = only [#push] lines.
func _init(character_name: String) -> void:
	_character = character_name


## From the line "id" (included) to the end:
## x = lines that get an equal part, y = sum of the [#push=...] values.
func count_from(resource: Resource, id: String) -> Vector2:
	_steps = 0
	return _count(resource, id)


## Lines of the character after a shown line (the shown line not included).
func count_after(line: Object) -> Vector2:
	var resource: Resource = find_resource(line)
	var responses: Array = line.get("responses") if line.get("responses") != null else []
	if responses.is_empty():
		return count_from(resource, str(line.get("next_id")))
	var total := Vector2.ZERO
	for response: Object in responses:
		total += count_from(resource, str(response.get("next_id")))
	return total / responses.size()


## The file that holds a shown line: the first file, or an imported one.
func find_resource(line: Object) -> Resource:
	var id: String = str(line.get("id"))
	for resource: Resource in _resources:
		var lines: Dictionary = resource.get("lines")
		if lines.has(id) and str(lines[id].get("character", "")) == str(line.get("character")):
			return resource
	return _resources[0] if not _resources.is_empty() else null


## The push tag of a line: NAN = no tag, EQUAL_PART = [#push],
## a number = [#push=0.25].
static func read_push(tags: PackedStringArray) -> float:
	for tag: String in tags:
		var clean: String = tag.strip_edges()
		if clean == "push":
			return EQUAL_PART
		if clean.begins_with("push="):
			var value: String = clean.substr(5).strip_edges()
			if value.is_valid_float():
				return absf(value.to_float())
	return NAN


func _remember(resource: Resource) -> void:
	if resource != null and not resource in _resources:
		_resources.append(resource)


func _count(resource: Resource, raw_id: String) -> Vector2:
	_remember(resource)
	var id: String = raw_id.strip_edges().split("|")[0]  # Ignore the return stack.
	if "@" in id:  # A line in another file: "uid@id".
		var bits: PackedStringArray = id.split("@")
		var other: Resource = load("uid://" + bits[0]) if ResourceLoader.exists("uid://" + bits[0]) else null
		if other != null:
			resource = other
			_remember(resource)
		id = bits[1]
	if resource == null or id in END_IDS:
		return Vector2.ZERO
	var cues: Dictionary = resource.get("cues") if resource.get("cues") != null else { }
	if id.begins_with("~ "):
		id = id.substr(2)
	if cues.has(id):  # A title: go to its first line.
		return _count(resource, str(cues[id]))
	var lines: Dictionary = resource.get("lines")
	if not lines.has(id):
		return Vector2.ZERO

	var key: String = "%s@%s" % [resource.resource_path if resource.resource_path != "" else str(resource.get_instance_id()), id]
	if _memo.has(key):
		return _memo[key]
	if _visiting.has(key) or _steps > MAX_LINES:
		return Vector2.ZERO
	_steps += 1
	_visiting[key] = true

	var data: Dictionary = lines[id]
	var next: String = str(data.get("next_id", ""))
	var result := Vector2.ZERO
	match str(data.get("type", "")):
		"dialogue":
			result = _line_value(data) + _count(resource, next)
		"response":
			# The first answer of a group lists all the answers.
			var answers: Array = data.get("responses", [id])
			var branches: Array[String] = []
			for answer: String in answers:
				if lines.has(answer):
					branches.append(str(lines[answer].get("next_id", "")))
			result = _average(resource, branches)
		"condition":
			var other_way: String = str(data.get("next_sibling_id", data.get("next_id_after", "")))
			result = _average(resource, [next, other_way])
		"random":
			var branches: Array[String] = []
			for sibling: Dictionary in data.get("siblings", []):
				branches.append(str(sibling.get("id", "")))
			result = _average(resource, branches)
		"match", "while":
			result = _count(resource, str(data.get("next_id_after", next)))
		"goto":
			result = _count(resource, next)
			if data.get("is_snippet", false):  # =>< comes back after the jump.
				result += _count(resource, str(data.get("next_id_after", "")))
		_:
			result = _count(resource, next)

	_visiting.erase(key)
	_memo[key] = result
	return result


func _average(resource: Resource, ids: Array) -> Vector2:
	if ids.is_empty():
		return Vector2.ZERO
	var total := Vector2.ZERO
	for id: String in ids:
		total += _count(resource, id)
	return total / ids.size()


# [#push] = one equal part. [#push=0.25] asks for 0.25. A line of the
# character (if a name was given) without a tag = one equal part.
func _line_value(data: Dictionary) -> Vector2:
	var push: float = read_push(PackedStringArray(data.get("tags", [])))
	if not is_nan(push):
		found_tags = true
		return Vector2(1.0, 0.0) if push == EQUAL_PART else Vector2(0.0, push)
	if _character != "" and str(data.get("character", "")) == _character:
		return Vector2(1.0, 0.0)
	return Vector2.ZERO
