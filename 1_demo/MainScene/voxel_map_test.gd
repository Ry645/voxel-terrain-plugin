@tool
extends "res://addons/voxel_terrain/VoxelMap/voxel_map.gd"

## override to prevent lag spikes
func _ready() -> void:
	_init_starter_cube()
	# don't generate terrain
