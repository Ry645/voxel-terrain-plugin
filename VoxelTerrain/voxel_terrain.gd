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
var _loading_threads:Array[Thread] = []
var _players:Array = []
var _is_generating:bool = true

#var _map_size:Vector3 = Vector3(128, 128, 128)
var _render_distance:float = 256
var _cut_off:float = -0.75
var _terrain_scope:float = 1.0
var _colors:Array[Color]

#region Setup

func _ready() -> void:
	_players = get_tree().get_nodes_in_group("player")
	# setting up separate chunk loading threads for each player
	for player in _players:
		_loading_threads.append(Thread.new())

#endregion Setup

#region Process

func _process(delta: float) -> void:
	pass



#endregion

#region Terrain Generation

## generates the terrain, forgoing freeing of existing chunks.
func generate_terrain():
	_is_generating = true
	
	for i in range(_players.size()):
		_loading_threads[i].start(_thread_generate_terrain.bind(_players[i] as Node3D))

## to be called as a thread, in generate_terrain().
## CONTINUE: since getting player.global_position is NOT thread safe, move most of this code to a _process() loop
## so it can be thread safe and actually work.
func _thread_generate_terrain(player:Node3D):
	# determine what chunks to generate and remove inside of the _process() loop using chunks_to_generate and _chunks
	# generate and remove the chunks in their own separate threads
	const _CHUNK_ZONE_FACTOR = 0.25
	
	while _is_generating:
		var last_player_position:Vector3 = player.global_position
		# ****************************** CONTINUE MAKE THIS A DICTIONARY (to find chunks)
		var chunks_to_generate:Array[Vector3] = _find_surrounding_chunks(last_player_position, _render_distance)
		
		for chunk in chunks_to_generate:
			# cut it early
			if !_is_generating:
				return
			
			var chunk_position:Vector3 = chunk * _chunk_size
			_generate_chunk(chunk_position)
			
			# checks if player is outside radius
			if last_player_position.distance_to(player.global_position) > _render_distance * _CHUNK_ZONE_FACTOR:
				break # to go to while loop
		
		# checks if player is outside radius, but with -1 so they can't break it
		# meant to pause generation until the player exits the radius
		while !(last_player_position.distance_to(player.global_position) > _render_distance * _CHUNK_ZONE_FACTOR - 1):
			if !_is_generating:
				return
			# WARNING: might crash since interacting with the scene tree
			await get_tree().create_timer(1.0).timeout
		
		# the while loop exiting means that the player exited the radius,
		# so restart the process of finding chunks to generate back at the top of the loop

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
	chunk.set_voxel(voxel_position, _colors[0])
	#if rand < _cut_off:
		#if voxel_position.y >= _map_size.y - 4:
			#chunk.set_voxel(voxel_position, _colors[0])
		#else:
			#chunk.set_voxel(voxel_position, _colors[1])

## returns an array of chunks (Vector3s) that surround a certain point
func _find_surrounding_chunks(point: Vector3, radius: float) -> Array[Vector3]:
	var surrounding_chunks:Array[Vector3] = []
	var chunk_range:int = int(radius) / _chunk_size
	
	# finds the chunks in the bounding sphere of a radius around the point
	for x in range(chunk_range):
		for y in range(chunk_range):
			for z in range(chunk_range):
				var chunk_to_test = Vector3(x, y, z)
				if chunk_to_test.distance_to(point) < radius:
					surrounding_chunks.append(chunk_to_test)
	
	# sorts based on distance to point
	surrounding_chunks.sort_custom(func(vec1:Vector3, vec2:Vector3): return vec1.distance_to(point) < vec2.distance_to(point))
	
	return surrounding_chunks

## sets the cut off value for world generation.
## this value determines the thickness of the voxels present in the terrain.
## clamps between -1.0 and 1.0.
func set_cut_off(cut_off:float) -> void:
	_cut_off = clampf(cut_off, -1.0, 1.0)

## sets the total size of the world for generation of voxels.
## this is the bounding box for the creation of terrain.
## clamps between Vector3.ZERO and infinity.
#func set_map_size(map_size:Vector3) -> void:
	#_map_size = map_size.max(Vector3.ZERO)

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

## stops world generation.
## sets whether the generation threads should end the generation of chunks and wait_to_finish().
func stop_generation():
	_is_generating = false

#endregion

func _exit_tree() -> void:
	# cleanup of threads, common courtesy
	for thread in _loading_threads:
		thread.wait_to_finish()
