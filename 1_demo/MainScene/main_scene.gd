## FOR TESTING ONLY
@tool
extends Node3D

@export_tool_button("Generate") var regenerate_action:Callable = _on_generate_button_pressed


func _on_generate_button_pressed() -> void:
	print("pootis")
	regenerate_terrain()

func regenerate_terrain():
	var size:float = float($WorldParams/Size/TextEdit.text)
	$VoxelMap.map_size = Vector3(size, size, size)
	$VoxelMap.random_threshold = float($WorldParams/RandomThreshold/TextEdit.text)
	$VoxelMap.regenerate_terrain()
