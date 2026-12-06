# ==============================================================================
#  GRAPHICS BENCHMARK  (test tool)
# ==============================================================================
#  TASK
#    Measure the frame time of each render step, for each preset of the
#    graphics menu (scenes/ui/graphics_settings/), in two places: the town
#    square and the inside of the pub. It runs on the computer, not in a
#    browser.
#
#  HOW IT WORKS
#    - It loads town v4 and chooses each preset through the preset list of
#      the graphics menu, like a player. So it always tests the presets that
#      the menu has.
#    - For each preset and place, it turns the render steps on one at a time
#      (see STEPS) and measures each state for "seconds" seconds. The cost of
#      a step is the frame time with it, minus the frame time before it.
#    - The paint bake of the preset comes on together with the painterly
#      filter. The benchmark waits until the bake has its tiles, then it
#      measures.
#    - The frame rate limit and vsync are off during the test.
#
#  HOW TO USE
#    Open graphics_benchmark.tscn and press F6 (Run Current Scene). Do not
#    move the mouse and do not press keys. It quits when it is done (about
#    13 minutes). Or use the command line, from the project folder:
#      godot --path . --fullscreen res://scenes/test/graphics_benchmark/graphics_benchmark.tscn
#    Arguments after "--":
#      --seconds=<n>        the time of one measurement (default 10)
#      --presets=<a,b>      only these presets, by name (for example Low,High)
#      --out=<file.csv>     write the table also to this file
#
#  RESULT
#    Lines with "GB" in the Output, a summary table at the end, and the file
#    user://graphics_benchmark.csv (one row for each measurement).
#
#  RULES
#    - It is a test tool. No game scene uses it.
#    - It makes its nodes in code. It changes no file of the project.
#    - It puts all the render settings back before the next preset.
# ==============================================================================
extends Node
## Measures the frame time of each render step for each graphics preset (test tool).

const TOWN: PackedScene = preload("res://scenes/test/town_v4/town_v4.tscn")
const TOWN_LEVEL: String = "res://scenes/test/town_v4/levels/town_exterior.tscn"
# The door of the pub in the town level. It knows the pub level and the
# place where the player comes in.
const PUB_DOOR: NodePath = ^"Doors/PubDoor"
# A place in the town square, near the fountain.
const SQUARE_POSITION: Vector3 = Vector3(2.0, 0.4, 2.0)
const SETTLE_TIME: float = 1.0
const LEVEL_WAIT_TIME: float = 4.0
const BAKE_STABLE_TIME: float = 1.5
const BAKE_MAX_TIME: float = 25.0

# The render steps, in the order they are turned on. Each step also has all
# the steps before it.
const STEPS: Array[Dictionary] = [
	{ "name": "empty frame (sky only)", "world": false, "shadow": false, "backdrop": false, "painterly": false, "tint": false, "fxaa": false },
	{ "name": "3D world", "world": true, "shadow": false, "backdrop": false, "painterly": false, "tint": false, "fxaa": false },
	{ "name": "sun shadow", "world": true, "shadow": true, "backdrop": false, "painterly": false, "tint": false, "fxaa": false },
	{ "name": "painted backdrop", "world": true, "shadow": true, "backdrop": true, "painterly": false, "tint": false, "fxaa": false },
	{ "name": "painterly filter", "world": true, "shadow": true, "backdrop": true, "painterly": true, "tint": false, "fxaa": false },
	{ "name": "mood tint", "world": true, "shadow": true, "backdrop": true, "painterly": true, "tint": true, "fxaa": false },
	{ "name": "FXAA (the full frame)", "world": true, "shadow": true, "backdrop": true, "painterly": true, "tint": true, "fxaa": true },
]

var _seconds: float = 10.0
var _only_presets: PackedStringArray = PackedStringArray()
var _out_path: String = ""

var _town: Node
var _loader: Node3D
var _player: CharacterBody3D
var _sun: DirectionalLight3D
var _mood_filter: Node
var _fxaa: Node
var _backdrop: Node
var _bake: Node
var _settings: Node
var _preset_option: OptionButton
var _preset_names: Array = []
var _presets: Array = []
var _backdrop_mode: int = 1
var _rows: Array[Dictionary] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			_seconds = maxf(arg.trim_prefix("--seconds=").to_float(), 0.5)
		elif arg.begins_with("--presets="):
			_only_presets = arg.trim_prefix("--presets=").split(",", false)
		elif arg.begins_with("--out="):
			_out_path = arg.trim_prefix("--out=")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_town = TOWN.instantiate()
	add_child(_town)
	_run.call_deferred()


# --- Helpers ---------------------------------------------------------------------

func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_usec() + int(seconds * 1.0e6)
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame


func _find_nodes() -> bool:
	_loader = get_tree().get_first_node_in_group(&"level_loader") as Node3D
	_player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	_bake = get_tree().get_first_node_in_group(&"paint_bake")
	_backdrop = get_tree().get_first_node_in_group(&"painted_backdrop")
	_mood_filter = _town.get_node_or_null(^"WorldView/World/MoodFilter")
	_settings = get_tree().get_first_node_in_group(&"graphics_settings")
	for child: Node in _town.get_children():
		if child is DirectionalLight3D:
			_sun = child as DirectionalLight3D
	if _loader == null or _player == null or _bake == null or _backdrop == null \
			or _mood_filter == null or _settings == null or _sun == null:
		return false
	_fxaa = _mood_filter.get_node_or_null(^"FxaaFilter")
	_preset_option = _settings.get_node_or_null(^"%PresetOption") as OptionButton
	var constants: Dictionary = (_settings.get_script() as Script).get_script_constant_map()
	_preset_names = constants.get("PRESET_NAMES", [])
	_presets = constants.get("PRESETS", [])
	_backdrop_mode = _backdrop.get(&"mode")
	return _fxaa != null and _preset_option != null and not _presets.is_empty()


# The painterly rectangle and the tint nodes of the mood that shows now.
func _mood_parts() -> Dictionary:
	var tints: Array[Node] = []
	var parts: Dictionary = { "painterly": null, "tint": tints }
	var holder: Node = _mood_filter.get_node_or_null(NodePath(EmotionManager.get_mood()))
	if holder == null:
		return parts
	for child: Node in holder.get_children():
		var rect := child as ColorRect
		var material: ShaderMaterial = null
		if rect != null:
			material = rect.material as ShaderMaterial
		if material != null and material.shader != null \
				and material.shader.resource_path.ends_with("painterly.gdshader"):
			parts["painterly"] = rect
		else:
			tints.append(child)
	return parts


# Turns the render steps on and off. bake = the paint bake of the preset.
func _apply_step(step: Dictionary, parts: Dictionary, bake: bool) -> void:
	_loader.visible = step["world"]
	_player.visible = step["world"]
	_sun.shadow_enabled = step["shadow"]
	_backdrop.set(&"mode", _backdrop_mode if step["backdrop"] else 0)
	var painterly := parts["painterly"] as CanvasItem
	if painterly != null:
		painterly.visible = step["painterly"]
	for node: Node in parts["tint"] as Array[Node]:
		node.set(&"visible", step["tint"])
	_fxaa.set(&"visible", step["fxaa"])
	# The bake draws the world into its tiles, so it is on only when the
	# whole world shows.
	_bake.set(&"enabled", bake and bool(step["painterly"]))


# Waits until the paint bake has no new tile for some time. Returns the
# number of tiles (0 = the bake is not active in this mood).
func _wait_for_bake() -> int:
	var start: int = Time.get_ticks_usec()
	var stable_since: int = start
	var tiles: int = -1
	while Time.get_ticks_usec() - start < int(BAKE_MAX_TIME * 1.0e6):
		await get_tree().process_frame
		var stats: Dictionary = _bake.call(&"get_stats")
		var now: int = Time.get_ticks_usec()
		if int(stats["tiles"]) != tiles:
			tiles = int(stats["tiles"])
			stable_since = now
		elif bool(stats["active"]) and tiles > 0 and now - stable_since > int(BAKE_STABLE_TIME * 1.0e6):
			return tiles
		elif not bool(stats["active"]) and now - start > 6000000:
			return 0
	return maxi(tiles, 0)


func _go_to(level_path: String, position: Vector3) -> void:
	if str(_loader.call(&"get_current_path")) != level_path:
		_loader.call(&"change_level", level_path, position)
		await _loader.level_changed
		await _wait(LEVEL_WAIT_TIME)
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	await _wait(2.0)


# Collects the frame times for "_seconds" seconds.
func _measure() -> Dictionary:
	await _wait(SETTLE_TIME)
	var viewport: RID = get_tree().root.get_viewport_rid()
	var frames: Array[float] = []
	var gpu_sum: float = 0.0
	var cpu_sum: float = 0.0
	var last: int = Time.get_ticks_usec()
	var end: int = last + int(_seconds * 1.0e6)
	while last < end:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		cpu_sum += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
	frames.sort()
	var count: int = frames.size()
	var sum: float = 0.0
	for frame: float in frames:
		sum += frame
	@warning_ignore("integer_division")
	return {
		"mean": sum / count,
		"median": frames[count / 2],
		"p99": frames[mini(count - 1, int(count * 0.99))],
		"max": frames[count - 1],
		"frames": count,
		"gpu": gpu_sum / count,
		"cpu": cpu_sum / count,
	}


# --- The test --------------------------------------------------------------------

func _run() -> void:
	await _wait(1.0)
	if not _find_nodes():
		push_error("GraphicsBenchmark: a node of town v4 is missing (level loader, player, filters or graphics menu).")
		get_tree().quit(1)
		return
	var debug_panel: Node = get_node_or_null(^"/root/DebugPanel")
	if debug_panel != null:
		debug_panel.set(&"visible", false)
	_settings.set(&"auto_preset", false)
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)
	await _wait(4.0)
	get_window().warp_mouse(Vector2(get_window().size) * 0.5)

	var door: Node = (_loader.call(&"get_current_level") as Node).get_node_or_null(PUB_DOOR)
	if door == null:
		push_error("GraphicsBenchmark: the pub door is not in the town level.")
		get_tree().quit(1)
		return
	var places: Array[Dictionary] = [
		{ "name": "town square", "level": TOWN_LEVEL, "position": SQUARE_POSITION },
		{ "name": "pub interior", "level": str(door.get(&"destination_scene")), "position": door.get(&"destination") as Vector3 },
	]
	var total: int = 0
	for index: int in _presets.size():
		if _wanted(index):
			total += 1
	print("GB start: %s, window %s, mood %s, %d presets x %d places x %d steps x %.0f s (about %.0f minutes)" % [
			RenderingServer.get_video_adapter_name(), str(get_window().size), EmotionManager.get_mood(),
			total, places.size(), STEPS.size(), _seconds,
			total * places.size() * (STEPS.size() * (_seconds + SETTLE_TIME) + 12.0) / 60.0])

	for place: Dictionary in places:
		await _go_to(place["level"], place["position"])
		for index: int in _presets.size():
			if _wanted(index):
				await _run_preset(index, place["name"])
	_print_summary()
	_write_csv()
	print("GB done")
	get_tree().quit()


func _wanted(index: int) -> bool:
	return _only_presets.is_empty() or str(_preset_names[index]) in _only_presets


func _run_preset(index: int, place: String) -> void:
	var preset_name: String = str(_preset_names[index])
	var values: Dictionary = _presets[index]
	# Choose the preset like a player: through the list of the menu.
	_preset_option.select(index)
	_preset_option.item_selected.emit(index)
	await _wait(1.0)
	var image: Vector2i = Vector2i(get_viewport().get_visible_rect().size)
	var parts: Dictionary = _mood_parts()
	var has_tint: bool = not (parts["tint"] as Array[Node]).is_empty()
	var bake: bool = values.get("bake", false)
	var before: float = 0.0
	for step: Dictionary in STEPS:
		if step["tint"] and not step["fxaa"] and not has_tint:
			continue  # This mood has no tint pass.
		_apply_step(step, parts, bake)
		var tiles: int = 0
		if bake and step["painterly"]:
			tiles = await _wait_for_bake()
		var result: Dictionary = await _measure()
		var row: Dictionary = {
			"place": place, "preset": preset_name, "step": step["name"],
			"image": "%d x %d" % [image.x, image.y],
			"bake_tiles": tiles, "cost": result["mean"] - before,
		}
		row.merge(result)
		_rows.append(row)
		before = result["mean"]
		print("GB %-12s %-8s %-24s frame %6.2f ms (%5.1f FPS)  step %+6.2f  median %6.2f  p99 %6.2f  max %6.2f  gpu %5.2f  cpu %5.2f  tiles %d" % [
				place, preset_name, step["name"], result["mean"], 1000.0 / result["mean"], row["cost"],
				result["median"], result["p99"], result["max"], result["gpu"], result["cpu"], tiles])
	# Put the render settings back.
	_apply_step(STEPS[-1], parts, bake)


# One line for each place and preset: the cost of each step and the full frame.
func _print_summary() -> void:
	print("")
	print("GB SUMMARY  (mean frame time in ms; each step is the time that it adds)")
	var header: String = "GB %-12s %-8s %-11s" % ["place", "preset", "image"]
	for step: Dictionary in STEPS:
		header += " | %s" % step["name"]
	header += " | FULL ms | FPS"
	print(header)
	var line: String = ""
	var key: String = ""
	var costs: Dictionary = { }
	var full: float = 0.0
	for row: Dictionary in _rows:
		var row_key: String = "%s|%s" % [row["place"], row["preset"]]
		if row_key != key:
			if key != "":
				print(_summary_line(line, costs, full))
			key = row_key
			costs = { }
			line = "GB %-12s %-8s %-11s" % [row["place"], row["preset"], row["image"]]
		costs[row["step"]] = row["cost"]
		full = row["mean"]
	if key != "":
		print(_summary_line(line, costs, full))


func _summary_line(line: String, costs: Dictionary, full: float) -> String:
	for step: Dictionary in STEPS:
		if costs.has(step["name"]):
			line += " | %6.2f" % float(costs[step["name"]])
		else:
			line += " |      -"
	return line + " | %6.2f | %5.1f" % [full, 1000.0 / full]


func _write_csv() -> void:
	var paths: PackedStringArray = PackedStringArray(["user://graphics_benchmark.csv"])
	if _out_path != "":
		paths.append(_out_path)
	for path: String in paths:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_warning("GraphicsBenchmark: cannot write %s." % path)
			continue
		file.store_csv_line(PackedStringArray(["place", "preset", "image", "step", "frame_ms", "step_cost_ms",
				"fps", "median_ms", "p99_ms", "max_ms", "gpu_ms", "cpu_ms", "frames", "bake_tiles"]))
		for row: Dictionary in _rows:
			file.store_csv_line(PackedStringArray([row["place"], row["preset"], row["image"], row["step"],
					"%.3f" % row["mean"], "%.3f" % row["cost"], "%.1f" % (1000.0 / float(row["mean"])),
					"%.3f" % row["median"], "%.3f" % row["p99"], "%.3f" % row["max"],
					"%.3f" % row["gpu"], "%.3f" % row["cpu"], str(row["frames"]), str(row["bake_tiles"])]))
		file.close()
		print("GB table written to %s" % ProjectSettings.globalize_path(path))
