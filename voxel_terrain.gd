@tool
extends EditorPlugin


func _enter_tree() -> void:
	# Initialization of the plugin goes here.
	add_custom_type("VoxelMap", "Node3D", preload("VoxelMap/voxel_map.gd"), preload("VoxelMap/VoxelMap.svg"))
	add_custom_type("VoxelTerrainGenerator", "Node3D", preload("VoxelTerrainGenerator/voxel_terrain_generator.gd"), preload("VoxelSaveLoad/VoxelSaveLoad.svg"))
	add_custom_type("VoxelSaveLoad", "Node3D", preload("VoxelSaveLoad/voxel_save_load.gd"), preload("VoxelTerrainGenerator/VoxelTerrainGenerator.svg"))


func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	for type in ["VoxelMap", "VoxelTerrainGenerator", "VoxelSaveLoad"]:
		remove_custom_type(type)
