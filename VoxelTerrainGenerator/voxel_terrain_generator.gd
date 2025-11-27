extends Node3D

@export var _voxel_map:VoxelMap
var _voxel_data: Dictionary[Vector3, Variant] = {}
var _map_size:Vector3 = Vector3(32, 32, 32)
var _cut_off:float = -0.75
var _terrain_scope:float = 1.0
var _colors:Array[Color]

## generates the terrain, forgoing freeing of existing voxels.
func _generate_terrain():
	var noise = FastNoiseLite.new()
	
	# adds the positions to the _voxel_data array
	for x in range(_map_size.x):
		for z in range(_map_size.z):
			for y in range(_map_size.y):
				var rand = noise.get_noise_3d(x * _terrain_scope, y * _terrain_scope, z * _terrain_scope)
				if rand < _cut_off:
					_stupid_test_colors(Vector3(x, y, z))
	
	# commits these positions to _generate_mesh()
	_voxel_map.generate_mesh(_voxel_data)

## regenerates the terrain,
## cleaning up all existing voxels and adding in new ones.
func regenerate_terrain():
	_remove_terrain()
	_generate_terrain()

## removes all voxel terrain.
func _remove_terrain():
	_voxel_map.clear_voxels()
	_voxel_data.clear()

# TEST
func _stupid_test_colors(voxel_position:Vector3):
	if voxel_position.y >= _map_size.y - 4:
		_voxel_data[voxel_position] = _colors[0]
	else:
		_voxel_data[voxel_position] = _colors[1]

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
