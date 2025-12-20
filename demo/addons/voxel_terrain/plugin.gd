@tool
extends EditorPlugin


func _enter_tree() -> void:
	# Initialization of the plugin goes here.
	add_custom_type("VoxelTerrain", "Node3D", preload("VoxelTerrain/voxel_terrain.gd"), preload("VoxelTerrain/VoxelTerrain.svg"))
	add_custom_type("VoxelChunk", "StaticBody3D", preload("VoxelChunk/voxel_chunk.gd"), preload("VoxelChunk/VoxelChunk.svg"))


func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	for type in ["VoxelTerrain", "VoxelChunk"]:
		remove_custom_type(type)
