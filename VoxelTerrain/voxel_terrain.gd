## Handles terrain generation with voxels. 
"""
TODO issues:
	lag spike when each chunk loads in
	world generation needs to finish before restart (crashes otherwise)
	not player centered
	slow with larger world sizes
	terrain gen not very controllable with input parameters
"""
extends Node3D
class_name VoxelTerrain

var _chunk_size:int = 32
var _chunks:Array[VoxelChunk] = []
var _noise = FastNoiseLite.new()
var _loading_threads:Array[Thread] = [Thread.new()]

var _map_size:Vector3 = Vector3(128, 128, 128)
var _cut_off:float = -0.75
var _terrain_scope:float = 1.0
var _colors:Array[Color]

#region Terrain Generation

## generates the terrain, forgoing freeing of existing chunks.
func generate_terrain():
	_loading_threads[0].start(_thread_generate_terrain)

## to be used in a thread, in generate_terrain().
func _thread_generate_terrain():
	var chunk_amount:Vector3 = _map_size / _chunk_size
	
	# loops through each chunk
	# TODO: make player position dependent, WARNING MAKE IT THREAD SAFE
	for x in range(chunk_amount.x):
		for y in range(chunk_amount.y):
			for z in range(chunk_amount.z):
				var chunk_position:Vector3 = Vector3(x, y, z) * _chunk_size
				_generate_chunk(chunk_position)

## generates and loads in a chunk.
func _generate_chunk(chunk_position:Vector3):
	var chunk = VoxelChunk.new()
	_chunks.append(chunk)
	
	# loops through all voxels in the chunk
	for x in range(_chunk_size):
		for y in range(_chunk_size):
			for z in range(_chunk_size):
				var voxel_position:Vector3 = Vector3(x, y, z) + chunk_position
				_generate_voxel(chunk, voxel_position)
	
	# after voxels added, generates the mesh and adds it to the scene tree (thread safe)
	chunk.generate_mesh()
	add_child.call_deferred(chunk)

## the logic behind generating a single voxel inside of a chunk of terrain.
## OVERRIDE this function in an inherited script to change its behavior.
## otherwise, this function performs default behavior.
func _generate_voxel(chunk:VoxelChunk, voxel_position:Vector3):
	# TODO: temporary generation calculation, will improve later
	var noise_sample_location:Vector3 = voxel_position * _terrain_scope
	var rand = _noise.get_noise_3dv(noise_sample_location)
	if rand < _cut_off:
		if voxel_position.y >= _map_size.y - 4:
			chunk.set_voxel(voxel_position, _colors[0])
		else:
			chunk.set_voxel(voxel_position, _colors[1])

## sets the cut off value for world generation.
## this value determines the thickness of the voxels present in the terrain.
## clamps between -1.0 and 1.0.
func set_cut_off(cut_off:float) -> void:
	_cut_off = clampf(cut_off, -1.0, 1.0)

## sets the total size of the world for generation of voxels.
## this is the bounding box for the creation of terrain.
## clamps between Vector3.ZERO and infinity.
func set_map_size(map_size:Vector3) -> void:
	_map_size = map_size.max(Vector3.ZERO)

## sets the zoom amount of the world terrain.
## this value determines how large a voxel is in relation to the noise map it generates from.
## ie, a higher zoom value means the surrounding world looks larger and has more detail.
## terrain_scope should be between 0 and infinity. not clamped tho.
func set_terrain_scope(terrain_scope:float):
	_terrain_scope = terrain_scope

## sets the possible colors this voxel map can use.
## TODO: currently determined by height, but subject to customization in the future 
func set_colors(colors:Array[Color]):
	_colors = colors

#endregion

func _exit_tree() -> void:
	# cleanup of threads, common courtesy
	for thread in _loading_threads:
		thread.wait_to_finish()
