extends Node3D

var _map_size:Vector3 = Vector3(32, 32, 32)
var _cut_off:float = -0.75
var _terrain_zoom:float = 1.0
var _colors:Array[Color] = []
var _voxel_multi_mesh_instance:MultiMeshInstance3D
var _voxel_position_data:Array[Vector3] = []

func _ready() -> void:
	_init_multi_mesh()
	_generate_terrain()

## initializes the multi mesh instance 3d for placement of voxels.
## TODO: change to an ArrayMesh
func _init_multi_mesh():
	_voxel_multi_mesh_instance = MultiMeshInstance3D.new()
	_voxel_multi_mesh_instance.multimesh = MultiMesh.new()
	_voxel_multi_mesh_instance.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_voxel_multi_mesh_instance.multimesh.mesh = BoxMesh.new()
	_voxel_multi_mesh_instance.multimesh.mesh.material = StandardMaterial3D.new()
	
	# colors
	_voxel_multi_mesh_instance.multimesh.use_colors = true
	#_voxel_multi_mesh_instance.multimesh.mesh.material.albedo_color = Color(0.080566406, 0.859375, 0.3665352, 1)
	_voxel_multi_mesh_instance.multimesh.mesh.material.vertex_color_use_as_albedo = true
	
	add_child(_voxel_multi_mesh_instance)

## TODO: refactor to VoxelTerrainGenerator
## generates the terrain, forgoing freeing of existing voxels.
func _generate_terrain():
	var noise = FastNoiseLite.new()
	
	# adds the positions to the _voxel_position_data array
	for x in range(_map_size.x):
		for z in range(_map_size.z):
			for y in range(_map_size.y):
				var rand = noise.get_noise_3d(x * _terrain_zoom, y * _terrain_zoom, z * _terrain_zoom)
				if rand < _cut_off:
					_voxel_position_data.append(Vector3(x, y, z))
	
	# inserts _voxel_position_data array data into multimesh instance
	_voxel_multi_mesh_instance.multimesh.instance_count = _voxel_position_data.size()
	print(_voxel_multi_mesh_instance.multimesh.instance_count)
	for i in range(_voxel_multi_mesh_instance.multimesh.instance_count):
		_voxel_multi_mesh_instance.multimesh.set_instance_transform(i, Transform3D(Basis(), _voxel_position_data[i]))
		
		## TEST
		_stupid_test_colors(i)

func _stupid_test_colors(i):
	if _voxel_position_data[i].y >= _map_size.y - 4:
		_voxel_multi_mesh_instance.multimesh.set_instance_color(i, _colors[0])
	else:
		_voxel_multi_mesh_instance.multimesh.set_instance_color(i, _colors[1])

## regenerates the terrain,
## cleaning up all existing voxels and adding in new ones.
func regenerate_terrain():
	_remove_terrain()
	_generate_terrain()

## removes all voxel terrain.
func _remove_terrain():
	_voxel_multi_mesh_instance.multimesh.instance_count = 0
	_voxel_position_data.clear()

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
## terrain_zoom should be between 0 and infinity. not clamped tho.
func set_terrain_zoom(terrain_zoom:float):
	_terrain_zoom = terrain_zoom

## sets the possible colors this voxel map can use.
## TODO: currently determined by height, but subject to customization in the future 
func set_colors(colors:Array[Color]):
	_colors = colors
