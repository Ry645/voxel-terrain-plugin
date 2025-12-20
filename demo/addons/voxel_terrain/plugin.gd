@tool
extends EditorPlugin


func _enter_tree() -> void:
	# Initialization of the plugin goes here.
	add_custom_type("VoxelTerrainGD", "Node3D", preload("VoxelTerrain/voxel_terrain.gd"), preload("VoxelTerrain/VoxelTerrain.svg"))
	add_custom_type("VoxelChunkGD", "StaticBody3D", preload("VoxelChunk/voxel_chunk.gd"), preload("VoxelChunk/VoxelChunk.svg"))


func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	for type in ["VoxelTerrainGD", "VoxelChunkGD"]:
		remove_custom_type(type)
