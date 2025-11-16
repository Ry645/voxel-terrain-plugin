## FOR TESTING ONLY
extends Node3D


func _on_generate_button_pressed() -> void:
	regenerate_terrain()

func regenerate_terrain():
	var size:float = float($WorldParams/Size/TextEdit.text)
	$VoxelMap.map_size = Vector3(size, size, size)
	$VoxelMap.random_threshold = float($WorldParams/RandomThreshold/TextEdit.text)
	$VoxelMap.regenerate_terrain()
