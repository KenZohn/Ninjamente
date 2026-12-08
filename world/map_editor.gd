@tool
extends Node2D

const CHUNK_SIZE = Vector2(384, 224)
const CHUNK_FOLDER = "res://world/chunks/"

@export_tool_button("Update Map") var update_map: Callable = update_map_editor

func update_map_editor():
	for child in $Chunks.get_children():
		child.free()
	
	for child in $Labels.get_children():
		child.free()
	
	load_chunks()

func load_chunks():
	var directory = DirAccess.open(CHUNK_FOLDER)
	
	for file in directory.get_files():
		if not file.ends_with(".tscn"):
			continue
		
		var coordinates = file.trim_suffix(".tscn").trim_prefix("chunk_").split("_")
		
		if coordinates.size() != 2:
			continue
		
		var x = int(coordinates[0])
		var y = int(coordinates[1])
		
		var chunk_scene = load(CHUNK_FOLDER + file)
		var chunk = chunk_scene.instantiate()
		
		$Chunks.add_child(chunk)
		chunk.owner = get_tree().edited_scene_root
		chunk.position = Vector2(x, y) * CHUNK_SIZE
		
		create_chunk_label(Vector2i(x, y))

func create_chunk_label(coordinates: Vector2i):
	var label = Label.new()
	
	label.text = str(coordinates)
	label.position = Vector2(coordinates) * CHUNK_SIZE + CHUNK_SIZE / 2
	
	$Labels.add_child(label)
	label.owner = get_tree().edited_scene_root
