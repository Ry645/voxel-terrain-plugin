## FOR TESTING ONLY
@tool
extends Node3D

@export_tool_button("Generate") var regenerate_action:Callable = _on_generate_button_pressed
@export var map_size:int = 128
@export_range(-1.0, 1.0) var cut_off:float = -0.2

func _ready() -> void:
	$WorldParams/Size/TextEdit.text = str(map_size)
	$WorldParams/CutOff/TextEdit.text = str(cut_off)


func _on_generate_button_pressed() -> void:
	regenerate_terrain(map_size, cut_off)


func regenerate_terrain(size:int, the_cut_off:float):
	$VoxelMap.set_map_size(Vector3(size, size, size))
	$VoxelMap.set_cut_off(the_cut_off)
	$VoxelMap.regenerate_terrain()


func _on_text_edit_text_changed(new_text: String, variable_to_change: String) -> void:
	match variable_to_change:
		"map_size":
			map_size = int(new_text)
		"cut_off":
			cut_off = float(new_text)
