## FOR TESTING ONLY
@tool
extends Node3D

@export_tool_button("Generate") var regenerate_action:Callable = _on_generate_button_pressed
@export var map_size:int = 128
@export_range(-1.0, 1.0) var cut_off:float = -0.2
@export var terrain_scope:float = 1.0
@export var colors:Array[Color] = [Color(0.080566406, 0.859375, 0.3665352, 1), Color(0.29, 0.27762666, 0.2668, 1)]

func _ready() -> void:
	setWorldParamText()

func _on_generate_button_pressed() -> void:
	setWorldParamText()
	regenerate_terrain()


func regenerate_terrain():
	$VoxelTerrainGenerator.set_map_size(Vector3(map_size, map_size, map_size))
	$VoxelTerrainGenerator.set_cut_off(cut_off)
	$VoxelTerrainGenerator.set_terrain_scope(terrain_scope)
	$VoxelTerrainGenerator.set_colors(colors)
	
	$VoxelTerrainGenerator.regenerate_terrain()


func _on_text_edit_text_changed(new_text: String, variable_to_change: String) -> void:
	match variable_to_change:
		"map_size":
			map_size = int(new_text)
		"cut_off":
			cut_off = float(new_text)
		"terrain_scope":
			terrain_scope = float(new_text)


func _on_unfocus_text_edit_gui_input(event: InputEvent, source: Control) -> void:
	if event is InputEventMouseButton && event.button_index == 2:
		source.grab_focus()

func setWorldParamText():
	$WorldParams/Size/TextEdit.text = str(map_size)
	$WorldParams/CutOff/TextEdit.text = str(cut_off)
	$WorldParams/TerrainScope/TextEdit.text = str(terrain_scope)
