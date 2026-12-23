@tool
extends EditorScript
## Makes the map scene from the open Godot editor: open this file, then choose File > Run.


func _run() -> void:
	var folder: String = (get_script() as Script).resource_path.get_base_dir()
	var builder: RefCounted = (load(folder.path_join("map_builder.gd")) as Script).new()
	builder.build(folder.get_base_dir())
	EditorInterface.get_resource_filesystem().scan()
