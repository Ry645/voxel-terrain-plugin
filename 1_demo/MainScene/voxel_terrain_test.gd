@tool
extends "res://addons/voxel_terrain/VoxelTerrain/voxel_terrain.gd"

#region TESTING FUNCTIONS
## regenerates the terrain,
## cleaning up all existing chunks and adding in new ones.
func regenerate_terrain():
	# prevent crash
	if _loading_threads[0].is_alive():
		print("ERROR: Terrain generation needs to finish before generating again.")
		return
	
	# prevent possible crash, prevents unnecessary wait for first generate
	if _loading_threads[0].is_started():
		_loading_threads[0].wait_to_finish()
	
	remove_terrain()
	generate_terrain()

## removes and frees all chunks.
func remove_terrain():
	for chunk in _chunks:
		chunk.queue_free()
	_chunks.clear()
#endregion
