extends SceneTree
## Makes the map scene with no window. The editor button "Build in Godot" starts this script.


func _initialize() -> void:
	await process_frame  # The autoloads of the game exist only after the first frame.
	var folder: String = (get_script() as Script).resource_path.get_base_dir()
	var builder: RefCounted = (load(folder.path_join("map_builder.gd")) as Script).new()
	quit(0 if builder.build(folder.get_base_dir()) else 1)
