extends Node3D

var _map_size:Vector3 = Vector3(32, 32, 32)
var _cut_off:float = -0.75
var _starter_cube:CSGBox3D

func _ready() -> void:
	_init_starter_cube()
	_generate_terrain()

## initializes the starter cube to duplicate for voxel creation.
## TODO: change to an ArrayMesh
func _init_starter_cube():
	_starter_cube = CSGBox3D.new()
	_starter_cube.material = StandardMaterial3D.new()
	_starter_cube.material.albedo_color = Color(0.080566406, 0.859375, 0.3665352, 1)

## TODO: refactor to VoxelTerrainGenerator
## generates the terrain, forgoing freeing of previous voxels.
func _generate_terrain():
	var noise = FastNoiseLite.new()
	
	for x in range(_map_size.x):
		for z in range(_map_size.z):
			for y in range(_map_size.y):
				var rand = noise.get_noise_3d(x, y, z)
				if rand < _cut_off:
					var new_cube = _starter_cube.duplicate()
					new_cube.position = Vector3(x, y, z)
					add_child(new_cube)

## regenerates the terrain,
## cleaning up all previous voxels and adding in new ones.
func regenerate_terrain():
	for child in get_children():
		child.queue_free()
	_generate_terrain()

## sets _cut_off value for world generation.
## this value determines the thickness of the voxels present in the terrain
## clamps between -1.0 and 1.0.
func set_cut_off(cut_off:float) -> void:
	_cut_off = clampf(cut_off, -1.0, 1.0)

## sets _map_size value for world generation.
## this is the bounding box for the creation of terrain.
## clamps between Vector3.ZERO and infinity.
func set_map_size(map_size:Vector3) -> void:
	_map_size = map_size.max(Vector3.ZERO)
