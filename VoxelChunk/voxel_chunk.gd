extends StaticBody3D
class_name VoxelChunk

var _voxel_mesh_instance:MeshInstance3D
var _voxel_material:Material
var _voxel_static_body:StaticBody3D
var _voxel_collision_shape:CollisionShape3D
var _voxel_data: Dictionary[Vector3, Variant] = {}
var _voxel_surface_data:Array = []
var _voxel_vertices:PackedVector3Array = PackedVector3Array()
var _voxel_normals:PackedVector3Array = PackedVector3Array()
var _voxel_colors:PackedColorArray = PackedColorArray()

var _map_size:Vector3 = Vector3(32, 32, 32)
var _cut_off:float = -0.75
var _terrain_scope:float = 1.0
var _colors:Array[Color]

enum Face {RIGHT, LEFT, TOP, BOTTOM, FRONT, BACK}

const VOXEL_VERTEX_LOCATIONS:Array[Vector3] = [
	Vector3(-0.5, -0.5, 0.5),
	Vector3(0.5, -0.5, 0.5),
	Vector3(0.5, -0.5, -0.5),
	Vector3(-0.5, -0.5, -0.5),
	Vector3(-0.5, 0.5, 0.5),
	Vector3(0.5, 0.5, 0.5),
	Vector3(0.5, 0.5, -0.5),
	Vector3(-0.5, 0.5, -0.5),
] 

const VOXEL_FACE_VERTEX_INDICES:Dictionary[Face, Array] = {
	Face.LEFT: [[3, 7, 4],[3, 4, 0]],
	Face.RIGHT: [[1, 5, 6],[1, 6, 2]],
	Face.BOTTOM: [[3, 0, 1],[3, 1, 2]],
	Face.TOP: [[4, 7, 6],[4, 6, 5]],
	Face.BACK: [[2, 6, 7],[2, 7, 3]],
	Face.FRONT: [[0, 4, 5],[0, 5, 1]],
}

const VOXEL_FACE_NORMALS:Dictionary[Face, Vector3] = {
	Face.LEFT: Vector3(-1, 0, 0),
	Face.RIGHT: Vector3(1, 0, 0),
	Face.BOTTOM: Vector3(0, -1, 0),
	Face.TOP: Vector3(0, 1, 0),
	Face.BACK: Vector3(0, 0, -1),
	Face.FRONT: Vector3(0, 0, 1),
}

const VOXEL_DEBUG_FACE_COLORS:Dictionary[Face, Color] = {
	Face.LEFT: Color.CYAN,
	Face.RIGHT: Color.RED,
	Face.BOTTOM: Color.MAGENTA,
	Face.TOP: Color.GREEN,
	Face.BACK: Color.YELLOW,
	Face.FRONT: Color.BLUE,
}

func _ready() -> void:
	_init_mesh()

## generates the mesh
func generate_mesh(voxel_data: Dictionary[Vector3, Variant]):
	# cut short if no voxels exist, avoids error
	if voxel_data.size() <= 0:
		return
	
	# prevent size = 0
	_voxel_surface_data.resize(Mesh.ARRAY_MAX)
	
	var face_list:Array[Face] = [Face.LEFT, Face.RIGHT, Face.BOTTOM, Face.TOP, Face.BACK, Face.FRONT]
	for voxel_position in voxel_data.keys():
		for face in face_list:
			if !_face_has_neighbor(voxel_data, face, voxel_position):
				_add_voxel_face(face, voxel_position, voxel_data[voxel_position])
	
	_commit_array_mesh()

## clears voxels and stored voxel data
func clear_voxels():
	(_voxel_mesh_instance.mesh as ArrayMesh).clear_surfaces()
	
	# clear all arrays
	for data_arr in [_voxel_surface_data, _voxel_vertices, _voxel_normals, _voxel_colors]:
		data_arr.clear()

## initializes the mesh instance 3d and array mesh for placement of voxels.
func _init_mesh():
	_voxel_mesh_instance = MeshInstance3D.new()
	_voxel_mesh_instance.mesh = ArrayMesh.new()
	
	# collision
	_voxel_static_body = StaticBody3D.new()
	_voxel_collision_shape = CollisionShape3D.new()
	_voxel_static_body.add_child(_voxel_collision_shape)
	
	# colors
	_voxel_material = StandardMaterial3D.new()
	_voxel_material.vertex_color_use_as_albedo = true
	
	add_child(_voxel_mesh_instance)
	add_child(_voxel_static_body)

## commits array data into the array mesh
func _commit_array_mesh():
	_voxel_surface_data[Mesh.ARRAY_VERTEX] = _voxel_vertices
	_voxel_surface_data[Mesh.ARRAY_NORMAL] = _voxel_normals
	_voxel_surface_data[Mesh.ARRAY_COLOR] = _voxel_colors
	
	(_voxel_mesh_instance.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _voxel_surface_data)
	_voxel_mesh_instance.set_surface_override_material(0, _voxel_material)
	
	# collision
	_voxel_collision_shape.shape = _voxel_mesh_instance.mesh.create_trimesh_shape()

func _add_voxel_face(face: Face, face_position: Vector3, color:Color) -> void:
	var face_vertex_indices = VOXEL_FACE_VERTEX_INDICES[face]
	for triangle in face_vertex_indices:
		for face_index in triangle:
			_voxel_vertices.append(VOXEL_VERTEX_LOCATIONS[face_index] + face_position)
			_voxel_normals.append(VOXEL_FACE_NORMALS[face])
			_voxel_colors.append(color)

func _face_has_neighbor(data: Dictionary[Vector3, Variant], face:Face, voxel_position:Vector3) -> bool:
	var neighbor_position = voxel_position + VOXEL_FACE_NORMALS[face]
	if data.has(neighbor_position):
		return true
	else:
		return false

#region Terrain Generation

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
	generate_mesh(_voxel_data)

## regenerates the terrain,
## cleaning up all existing voxels and adding in new ones.
func regenerate_terrain():
	_remove_terrain()
	_generate_terrain()

## removes all voxel terrain.
func _remove_terrain():
	clear_voxels()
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

#endregion
