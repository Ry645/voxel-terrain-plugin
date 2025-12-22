
#include "voxel_chunk.hpp"

#include <godot_cpp/core/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

void VoxelChunkGD::set_voxel(Vector3 voxel_position, Variant data) {
    _voxel_data->set(voxel_position, data);
}

void VoxelChunkGD::generate_mesh() {
	// init in this method instead of _ready() to avoid interacting with the scene tree for threading purposes
	_init_mesh();

	// cut short if no voxels exist, avoids error
	if(_voxel_data->size() <= 0) {
		return;
	}

	// prevent size = 0
	_voxel_surface_data.resize(Mesh::ArrayType::ARRAY_MAX);

	Array face_list = Array { Face::LEFT, Face::RIGHT, Face::BOTTOM, Face::TOP, Face::BACK, Face::FRONT,  };
	for(Variant voxel_position : _voxel_data->keys()) {
		// checks if faces are covered based on what is in the _voxel_data array
		for(Ref<Face> face : face_list) {
			if(!_face_has_neighbor(_voxel_data, face, voxel_position)) {
				_add_voxel_face(face, voxel_position, _voxel_data->get(voxel_position, 0));
			}
		}
	}

	_commit_array_mesh();
}

void VoxelChunkGD::clear_voxels() {
	ArrayMesh * voxel_array_mesh = dynamic_cast<ArrayMesh *> (*_voxel_mesh_instance->get_mesh());
    voxel_array_mesh->clear_surfaces();

	// clear all arrays
	for(Variant data_arr : Array {_voxel_data, _voxel_surface_data, _voxel_vertices, _voxel_normals, _voxel_colors}) {
		data_arr.clear();
	}
}

void VoxelChunkGD::_init_mesh() {
	_voxel_mesh_instance.instantiate();
    Ref<ArrayMesh> array_mesh; // instantiate array mesh
    array_mesh.instantiate();
	_voxel_mesh_instance->set_mesh(array_mesh);

	// collision
	_voxel_collision_shape.instantiate();
	add_child(*_voxel_collision_shape);

	// colors TEMP
    Ref<StandardMaterial3D> voxel_standard_material_3d;
    voxel_standard_material_3d.instantiate();
    voxel_standard_material_3d->set("vertex_color_use_as_albedo", true); // HACK
	_voxel_material = voxel_standard_material_3d;

	add_child(*_voxel_mesh_instance);
}

void VoxelChunkGD::_commit_array_mesh() {
	_voxel_surface_data[Mesh::ArrayType::ARRAY_VERTEX] = _voxel_vertices;
	_voxel_surface_data[Mesh::ArrayType::ARRAY_NORMAL] = _voxel_normals;
	_voxel_surface_data[Mesh::ArrayType::ARRAY_COLOR] = _voxel_colors;

    ArrayMesh * voxel_array_mesh = dynamic_cast<ArrayMesh *> (*_voxel_mesh_instance->get_mesh());
    voxel_array_mesh->add_surface_from_arrays(Mesh::PrimitiveType::PRIMITIVE_TRIANGLES, _voxel_surface_data);
	_voxel_mesh_instance->set_surface_override_material(0, _voxel_material);

	// collision
	_voxel_collision_shape->set_shape(_voxel_mesh_instance->get_mesh()->create_trimesh_shape());
}

void VoxelChunkGD::_add_voxel_face(Ref<Face> face, Vector3 face_position, Color color) {
	Array face_vertex_indices = VOXEL_FACE_VERTEX_INDICES.at(**face);
	for(Array triangle : face_vertex_indices) {
		for(int face_index : triangle) {
            Vector3 face_location = VOXEL_VERTEX_LOCATIONS[face_index];
			_voxel_vertices.append(face_location + face_position);
			_voxel_normals.append(VOXEL_FACE_NORMALS.at(**face));
			_voxel_colors.append(color);
		}
	}
}

bool VoxelChunkGD::_face_has_neighbor(Ref<Dictionary> data, Ref<Face> face, Vector3 voxel_position) {
	// the function of adding the face normal is checking if there is a voxel adjacent to it
	Vector3 neighbor_position = voxel_position + VOXEL_FACE_NORMALS.at(**face);
	if(data->has(neighbor_position)) {
		return true;
	} else {
		return false;
	}
}

void VoxelChunkGD::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_voxel", "voxel_position", "data"), &VoxelChunkGD::set_voxel);
	ClassDB::bind_method(D_METHOD("generate_mesh"), &VoxelChunkGD::generate_mesh);
	ClassDB::bind_method(D_METHOD("clear_voxels"), &VoxelChunkGD::clear_voxels);
    
    // enum exposing
	ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(RIGHT, "RIGHT"), "RIGHT", RIGHT);
	ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(LEFT, "LEFT"), "LEFT", LEFT);
	ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(TOP, "TOP"), "TOP", TOP);
	ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(BOTTOM, "BOTTOM"), "BOTTOM", BOTTOM);
	ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(FRONT, "FRONT"), "FRONT", FRONT);
	ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(BACK, "BACK"), "BACK", BACK);
}

