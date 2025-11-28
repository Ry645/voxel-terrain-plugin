@tool
extends EditorPlugin


func _enter_tree() -> void:
	# Initialization of the plugin goes here.
	add_custom_type("VoxelTerrain", "Node3D", preload("VoxelTerrain/voxel_terrain.gd"), preload("VoxelTerrain/VoxelTerrain.svg"))


func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	for type in ["VoxelTerrain"]:
		remove_custom_type(type)
