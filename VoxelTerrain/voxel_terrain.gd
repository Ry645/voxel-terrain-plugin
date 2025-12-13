## Handles terrain generation with voxels. 
"""
TODO issues:
	lag spike when each chunk loads in
	world generation needs to finish before restart (crashes otherwise)
	not player centered
	slow with larger world sizes
	terrain gen not very controllable with input parameters
"""
# CONTINUE BUG bugs: terrain generates away from the camera and waiting for the thread to finish doesn't work as intended
extends Node3D
class_name VoxelTerrain

var _chunk_size:int = 32
var _chunks:Array[VoxelChunk] = []
var _noise = FastNoiseLite.new()
var _player_data:Dictionary[Node3D, PlayerData] = {}
var _is_generating:bool = true

#var _map_size:Vector3 = Vector3(128, 128, 128)
var _render_distance:float = 256
var _cut_off:float = -0.75
var _terrain_scope:float = 1.0
var _colors:Array[Color]

## data structure meant to contain chunks
class PlayerData:
	## if the player leaves this area, the chunks will update to follow the player.
	var loading_threshold:Area3D
	## important so the threads can understand if their chunks to load have changed.
	## REFACTOR NOTICE: On the surface, this member could be replaced by loading_threshold.global_position.
	## However, last_loading_position is used by threads.
	## Replacing it with loading_threshold.global_position is NOT thread safe.
	## Do not repurpose last_loading_position with loading_threshold.global_position. It WILL cause an ERROR.
	var last_loading_position:Vector3
	## the chunks to load within the player's render distance.
	var chunks_to_load:Dictionary[Vector3, Variant]
	## the chunks to remove outside the player's render distance.
	var chunks_to_remove:Dictionary[Vector3, Variant]
	var chunk_loading_thread:Thread
	var chunk_removal_thread:Thread
	
	func init_threads(loading_thread:Thread, removal_thread:Thread):
		chunk_loading_thread = loading_thread
		chunk_removal_thread = removal_thread
	
	func init_chunks_to_load_and_remove(load:Dictionary[Vector3, Variant], remove:Dictionary[Vector3, Variant]):
		chunks_to_load = load
		chunks_to_remove = remove

#region Setup

func _ready() -> void:
	_setup_player_data()

## sets up threading for players and puts them in _player_data
func _setup_player_data():
	var players:Array = get_tree().get_nodes_in_group("player")
	# setting up players
	for player in players:
		var new_player:PlayerData = PlayerData.new()
		new_player.init_threads(Thread.new(), Thread.new())
		_player_data[player] = new_player

#endregion Setup

#region Find Chunks

## triggers chunk loading for a specific player in the player's location.
## should happen when a player leaves the loading threshold area,
## or when terrain generation starts.
func _trigger_chunk_loading(player:Node3D):
	_player_data[player].last_loading_position = player.global_position
	var surrounding_chunks:Dictionary[Vector3, Variant] = _find_surrounding_chunks(_player_data[player].last_loading_position, _render_distance)
	var chunks_to_load:Dictionary[Vector3, Variant] = _find_chunks_to_load(surrounding_chunks)
	var chunks_to_remove:Dictionary[Vector3, Variant] = _find_chunks_to_remove(surrounding_chunks)
	_player_data[player].init_chunks_to_load_and_remove(chunks_to_load, chunks_to_remove)
	
	_update_loading_threshold(player)
	_start_chunk_threads(player)

func _on_loading_threshold_exited(possible_player:Node3D, threshold_area:Area3D):
	#if node.is_in_group("player"):
	if possible_player.get_parent() is Camera3D: # HACK TEST
		var player:Node3D = possible_player.get_parent() # HACK TEST
		_trigger_chunk_loading(player)

## returns an array of chunks (Vector3s) that surround a certain point
func _find_surrounding_chunks(point: Vector3, radius: float) -> Dictionary[Vector3, Variant]:
	var surrounding_chunks:Array[Vector3] = []
	var render_diameter:int = int(radius * 2) / _chunk_size
	var chunk_range_start:int = (render_diameter / 2) * -1
	var chunk_range_end:int = render_diameter + chunk_range_start
	
	# finds the chunks in the bounding sphere of a radius around the point
	for x in range(chunk_range_start, chunk_range_end):
		for y in range(chunk_range_start, chunk_range_end):
			for z in range(chunk_range_start, chunk_range_end):
				var chunk_possibly_in_radius = Vector3(x, y, z) + _get_chunk_from_point(point, _chunk_size)
				var chunk_location:Vector3 = chunk_possibly_in_radius * _chunk_size
				if chunk_location.distance_to(point) < radius:
					surrounding_chunks.append(chunk_possibly_in_radius)
	
	# converts to dictionary TODO just start as dictionary
	var result:Dictionary[Vector3, Variant] = {}
	for chunk in surrounding_chunks:
		result[chunk] = 0
	
	#print(surrounding_chunks)
	_test_y_values(surrounding_chunks)
	
	return result

static func _test_y_values(chunks_to_test):
	if chunks_to_test is Dictionary:
		chunks_to_test = chunks_to_test.keys()
	var y_values:Dictionary[float, int] = {}
	for chunk in chunks_to_test:
		if y_values.has(chunk.y):
			y_values[chunk.y] += 1
		else:
			y_values[chunk.y] = 1
	print(y_values)

static func _get_chunk_from_point(point:Vector3, chunk_size:float) -> Vector3:
	var chunk:Vector3 = Vector3(Vector3i(point / chunk_size))
	return chunk

## finds previous chunks to queue for loading.
func _find_chunks_to_load(surrounding_chunks:Dictionary) -> Dictionary[Vector3, Variant]:
	# find chunks that haven't loaded yet inside the render distance
	var result:Dictionary[Vector3, Variant]
	var vec_chunks:Dictionary[Vector3, Variant] = _get_vec_chunks()
	
	# get anything in surrounding_chunks that is not in vec_chunks
	for chunk in surrounding_chunks.keys():
		if !vec_chunks.has(chunk):
			result[chunk] = 0
	return result

## finds previous chunks to queue for removal.
func _find_chunks_to_remove(surrounding_chunks:Dictionary) -> Dictionary[Vector3, Variant]:
	# removing chunks outside of render distance
	var result:Dictionary[Vector3, Variant]
	# format _chunks as dictionary of vectors
	var vec_chunks:Dictionary[Vector3, Variant] = _get_vec_chunks()
	
	# get anything in vec_chunks that is not in surrounding_chunks
	for chunk in vec_chunks:
		if !surrounding_chunks.has(chunk):
			result[chunk] = 0
	return result

func _get_vec_chunks() -> Dictionary[Vector3, Variant]:
	# format _chunks as dictionary of vectors
	var vec_chunks:Dictionary[Vector3, Variant]
	for chunk_object in _chunks:
		if chunk_object.is_inside_tree(): # HACK shouldn't be in _get_vec_chunks(), but oh whatever
			var vec_chunk:Vector3 = chunk_object.global_position / _chunk_size
			vec_chunks[vec_chunk] = 0
	return vec_chunks

## dictates how far the player must move to make a new set of chunks to load.
## based on the render distance.
const _CHUNK_ZONE_FACTOR = 0.25
## updates the location of the loading threshold or creates a new one if not created.
## resets its size to the player's render distance.
func _update_loading_threshold(player:Node3D):
	var loading_threshold = _player_data[player].loading_threshold
	if loading_threshold == null:
		# creates the threshold and connects its area_exited signal to _on_loading_threshold_exited()
		# creation part
		loading_threshold = Area3D.new()
		var collision_shape:CollisionShape3D = CollisionShape3D.new()
		collision_shape.shape = SphereShape3D.new()
		loading_threshold.add_child(collision_shape)
		
		# connect signal part
		(loading_threshold.body_exited as Signal).connect(_on_loading_threshold_exited.bind(loading_threshold))
		# put into scene tree
		add_child(loading_threshold)
		# just in case the top line doesn't store a reference
		_player_data[player].loading_threshold = loading_threshold
	
	# sets radius
	loading_threshold.get_child(0).shape.radius = _render_distance * _CHUNK_ZONE_FACTOR
	# brings to player
	loading_threshold.global_position = player.global_position

## starts threads with the purpose of loading and removing chunks.
func _start_chunk_threads(player:Node3D):
	var chunk_loading_thread:Thread = _player_data[player].chunk_loading_thread
	#var chunk_removal_thread:Thread = _player_data[player].chunk_removal_thread
	# store last player position to check later (FIXED if the player is going really fast)
	var last_player_position:Vector3 = _player_data[player].last_loading_position
	# wait for threads with first start check
	if chunk_loading_thread.is_started():
		for i in range(10): #HACK crashes if i don't wait this way, not sure why
			if !chunk_loading_thread.is_alive():
				break
			else:
				await get_tree().process_frame
		chunk_loading_thread.wait_to_finish()
	if last_player_position != _player_data[player].last_loading_position:
		return # this only happens if the player is going so fast that they keep triggering this function over and over again
	# start the threads
	_player_data[player].chunk_loading_thread.start(_thread_generate_terrain.bind(_player_data[player]))
	#_player_data[player].chunk_removal_thread.start() # CONTINUE, implement unloading of chunks

#endregion

#region Terrain Generation

## generates the terrain, forgoing freeing of existing chunks.
func generate_terrain():
	_is_generating = true
	# triggers loading for all players
	for player in _player_data.keys():
		_trigger_chunk_loading(player)

## to be called as a thread, in generate_terrain().
func _thread_generate_terrain(player_data:PlayerData):
	var current_loading_position:Vector3 = player_data.last_loading_position
	var chunks_to_generate:Array = player_data.chunks_to_load.keys()
	# sorts based on distance to player_chunk
	var player_chunk:Vector3 = _get_chunk_from_point(player_data.last_loading_position, _chunk_size)
	chunks_to_generate.sort_custom(func(vec1:Vector3, vec2:Vector3): return vec1.distance_to(player_chunk) < vec2.distance_to(player_chunk))
	for chunk in chunks_to_generate:
		#print(player_data.last_loading_position)
		# should abort if the loading position changes since that's a new set of chunks to generate
		var loading_position_changed:bool = player_data.last_loading_position != current_loading_position
		var should_exit:bool = !_is_generating || loading_position_changed
		# abort if needed
		if should_exit:
			return
		
		var chunk_position:Vector3 = chunk * _chunk_size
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
		chunk.set_voxel(voxel_position, _colors[0])
	#if rand < _cut_off:
		#if voxel_position.y >= _map_size.y - 4:
			#chunk.set_voxel(voxel_position, _colors[0])
		#else:
			#chunk.set_voxel(voxel_position, _colors[1])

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
	for player_data:PlayerData in _player_data.values():
		player_data.chunk_loading_thread.wait_to_finish()
		player_data.chunk_removal_thread.wait_to_finish()
