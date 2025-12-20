## a chunk of voxels.
extends StaticBody3D
class_name VoxelChunkGD

var _voxel_data: Dictionary[Vector3, Variant] = {}

var _voxel_mesh_instance:MeshInstance3D
var _voxel_material:Material
var _voxel_collision_shape:CollisionShape3D
var _voxel_surface_data:Array = []
var _voxel_vertices:PackedVector3Array = PackedVector3Array()
var _voxel_normals:PackedVector3Array = PackedVector3Array()
var _voxel_colors:PackedColorArray = PackedColorArray()

#region Constants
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
#endregion Constants

## sets a voxel in this chunk to the associated data.
func set_voxel(voxel_position:Vector3, data):
	_voxel_data[voxel_position] = data

## generates this chunk's mesh.
func generate_mesh():
	# init in this method instead of _ready() to avoid interacting with the scene tree for threading purposes
	_init_mesh()
	
	# cut short if no voxels exist, avoids error
	if _voxel_data.size() <= 0:
		return
	
	# prevent size = 0
	_voxel_surface_data.resize(Mesh.ARRAY_MAX)
	
	var face_list:Array[Face] = [Face.LEFT, Face.RIGHT, Face.BOTTOM, Face.TOP, Face.BACK, Face.FRONT]
	for voxel_position in _voxel_data.keys():
		# checks if faces are covered based on what is in the _voxel_data array
		for face in face_list:
			if !_face_has_neighbor(_voxel_data, face, voxel_position):
				_add_voxel_face(face, voxel_position, _voxel_data[voxel_position])
	
	_commit_array_mesh()

## clears voxels and stored voxel data.
func clear_voxels():
	(_voxel_mesh_instance.mesh as ArrayMesh).clear_surfaces()
	
	# clear all arrays
	for data_arr in [_voxel_data, _voxel_surface_data, _voxel_vertices, _voxel_normals, _voxel_colors]:
		data_arr.clear()

## initializes all needed objects for rendering this chunk's mesh.
func _init_mesh():
	_voxel_mesh_instance = MeshInstance3D.new()
	_voxel_mesh_instance.mesh = ArrayMesh.new()
	
	# collision
	_voxel_collision_shape = CollisionShape3D.new()
	add_child(_voxel_collision_shape)
	
	# colors TEMP
	_voxel_material = StandardMaterial3D.new()
	_voxel_material.vertex_color_use_as_albedo = true
	
	add_child(_voxel_mesh_instance)

## commits surface array data into the array mesh
func _commit_array_mesh():
	_voxel_surface_data[Mesh.ARRAY_VERTEX] = _voxel_vertices
	_voxel_surface_data[Mesh.ARRAY_NORMAL] = _voxel_normals
	_voxel_surface_data[Mesh.ARRAY_COLOR] = _voxel_colors
	
	(_voxel_mesh_instance.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _voxel_surface_data)
	_voxel_mesh_instance.set_surface_override_material(0, _voxel_material)
	
	# collision
	_voxel_collision_shape.shape = _voxel_mesh_instance.mesh.create_trimesh_shape()

## adds a voxel face to the members of the voxel surface data array to commit to the array mesh.
func _add_voxel_face(face: Face, face_position: Vector3, color:Color) -> void:
	var face_vertex_indices = VOXEL_FACE_VERTEX_INDICES[face]
	for triangle in face_vertex_indices:
		for face_index in triangle:
			_voxel_vertices.append(VOXEL_VERTEX_LOCATIONS[face_index] + face_position)
			_voxel_normals.append(VOXEL_FACE_NORMALS[face])
			_voxel_colors.append(color)

## returns whether or not face with voxel_position has the same location as another face
func _face_has_neighbor(data: Dictionary[Vector3, Variant], face:Face, voxel_position:Vector3) -> bool:
	# the function of adding the face normal is checking if there is a voxel adjacent to it
	var neighbor_position = voxel_position + VOXEL_FACE_NORMALS[face]
	if data.has(neighbor_position):
		return true
	else:
		return false
