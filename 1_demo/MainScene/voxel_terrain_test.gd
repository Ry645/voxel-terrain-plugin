@tool
extends "res://addons/voxel_terrain/VoxelTerrain/voxel_terrain.gd"

#region TESTING FUNCTIONS
## regenerates the terrain,
## cleaning up all existing chunks and adding in new ones.
func regenerate_terrain():
	# end generation early
	stop_generation()
	
	remove_terrain()
	generate_terrain()

## removes and frees all chunks.
func remove_terrain():
	for chunk in _chunks:
		chunk.queue_free()
	_chunks.clear()
#endregion
