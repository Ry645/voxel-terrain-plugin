extends VoxelChunkGD
class_name TestVoxelChunk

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

## commits surface array data into the array mesh
func _commit_array_mesh():
	_voxel_surface_data[Mesh.ARRAY_VERTEX] = _voxel_vertices
	_voxel_surface_data[Mesh.ARRAY_NORMAL] = _voxel_normals
	_voxel_surface_data[Mesh.ARRAY_COLOR] = _voxel_colors
	
	(_voxel_mesh_instance.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _voxel_surface_data)
	_voxel_mesh_instance.set_surface_override_material(0, _voxel_material)
	
	# collision
	_voxel_collision_shape.shape = _voxel_mesh_instance.mesh.create_trimesh_shape()
