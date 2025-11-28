@tool
extends "res://addons/voxel_terrain/VoxelTerrain/voxel_terrain.gd"

## override to prevent lag spikes
func _ready() -> void:
	_init_mesh()
	# don't generate terrain
