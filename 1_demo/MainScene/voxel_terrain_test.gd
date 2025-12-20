@tool
extends "res://addons/voxel_terrain/VoxelTerrain/voxel_terrain.gd"

#region Generation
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

#region Chunk Performance Profiling

var chunks_generated:int = 0
var seconds:float = 0
## generates and loads in a chunk.
func _generate_chunk(chunk_position:Vector3):
	#var chunk = TestVoxelChunk.new()
	#_chunks.append(chunk)
	#
	## loops through all voxels in the chunk
	#for x in range(_chunk_size):
		#for y in range(_chunk_size):
			#for z in range(_chunk_size):
				#var voxel_position:Vector3 = Vector3(x, y, z) + chunk_position
				#_generate_voxel(chunk, voxel_position)
	#
	## after voxels added, generates the mesh and adds it to the scene tree (thread safe)
	#chunk.generate_mesh()
	#add_child.call_deferred(chunk)
	super._generate_chunk(chunk_position)
	chunks_generated += 1

func _process(delta: float) -> void:
	seconds += delta

func _ready() -> void:
	super._ready()
	Performance.add_custom_monitor("time/chunks_per_second", func(): return chunks_generated / seconds)

#endregion
