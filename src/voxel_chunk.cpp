
#include "voxel_chunk.hpp"

#include <godot_cpp/core/object.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/classes/shape3d.hpp>
#include <godot_cpp/classes/concave_polygon_shape3d.hpp>

VoxelChunk::VoxelChunk() {
    _voxel_data = memnew(Dictionary);
    
    _voxel_surface_data = memnew(Array);
    _voxel_vertices = memnew(PackedVector3Array);
    _voxel_normals = memnew(PackedVector3Array);
    _voxel_colors = memnew(PackedColorArray);
}

VoxelChunk::~VoxelChunk() {
    memdelete<Dictionary>(_voxel_data);
    
    _voxel_material.unref();
    memdelete<Array>(_voxel_surface_data);
    memdelete<PackedVector3Array>(_voxel_vertices);
    memdelete<PackedVector3Array>(_voxel_normals);
    memdelete<PackedColorArray>(_voxel_colors);
}

void VoxelChunk::set_voxel(Vector3 voxel_position, Variant data) {
    (*_voxel_data)[voxel_position] = data;
}

void VoxelChunk::generate_mesh() {
    // init in this method instead of _ready() to avoid interacting with the scene tree for threading purposes
    _init_mesh();

    // cut short if no voxels exist, avoids error
    if(_voxel_data->size() <= 0) {
        return;
    }

    // prevent size = 0
    _voxel_surface_data->resize(Mesh::ArrayType::ARRAY_MAX);

    Face face_list[] = {Face::LEFT, Face::RIGHT, Face::BOTTOM, Face::TOP, Face::BACK, Face::FRONT};
    for(Vector3 voxel_position : _voxel_data->keys()) {
        // checks if faces are covered based on what is in the _voxel_data array
        for(Face face : face_list) {
            if(!_face_has_neighbor(_voxel_data, face, voxel_position)) {
                _add_voxel_face(face, voxel_position, (*_voxel_data)[voxel_position]);
            }
        }
    }

    _commit_array_mesh();
}

ArrayMesh * VoxelChunk::_get_voxel_array_mesh() {
    return cast_to<ArrayMesh>(*_voxel_mesh_instance->get_mesh());
}

void VoxelChunk::clear_voxels() {
    ArrayMesh * voxel_array_mesh = _get_voxel_array_mesh();
    voxel_array_mesh->clear_surfaces();

    // clear all arrays
    
    for(Variant data_arr : Array {_voxel_data, _voxel_surface_data, _voxel_vertices, _voxel_normals, _voxel_colors}) {
        data_arr.clear();
    }
}

void VoxelChunk::_init_mesh() {
    _voxel_mesh_instance = memnew(MeshInstance3D);
    _voxel_mesh_instance->set_mesh(memnew(ArrayMesh));

    // collision
    _voxel_collision_shape = memnew(CollisionShape3D);
    add_child(_voxel_collision_shape);

    // colors TEMP
    Ref<StandardMaterial3D> voxel_standard_material_3d(memnew(StandardMaterial3D));
    voxel_standard_material_3d->set_flag(BaseMaterial3D::Flags::FLAG_ALBEDO_FROM_VERTEX_COLOR, true);
    _voxel_material = voxel_standard_material_3d;

    add_child(_voxel_mesh_instance);
}

void VoxelChunk::_commit_array_mesh() {
    (*_voxel_surface_data)[Mesh::ArrayType::ARRAY_VERTEX] = _voxel_vertices;
    (*_voxel_surface_data)[Mesh::ArrayType::ARRAY_NORMAL] = _voxel_normals;
    (*_voxel_surface_data)[Mesh::ArrayType::ARRAY_COLOR] = _voxel_colors;

    ArrayMesh * voxel_array_mesh = _get_voxel_array_mesh();
    voxel_array_mesh->add_surface_from_arrays(Mesh::PrimitiveType::PRIMITIVE_TRIANGLES, *_voxel_surface_data);
    _voxel_mesh_instance->set_surface_override_material(0, _voxel_material);

    // collision
    _voxel_collision_shape->set_shape(_voxel_mesh_instance->get_mesh()->create_trimesh_shape());
}

void VoxelChunk::_add_voxel_face(Face face, Vector3 face_position, Color color) {
    
    Array face_vertex_indices = VOXEL_FACE_VERTEX_INDICES.at(face);
    for(Array triangle : face_vertex_indices) {
        for(int face_index : triangle) {
            Vector3 face_location = VOXEL_VERTEX_LOCATIONS[face_index];
            (*_voxel_vertices).append(face_location + face_position);
            (*_voxel_normals).append(VOXEL_FACE_NORMALS.at(face));
            (*_voxel_colors).append(color);
        }
    }
}

bool VoxelChunk::_face_has_neighbor(Dictionary * data, Face face, Vector3 voxel_position) {
    // the function of adding the face normal is checking if there is a voxel adjacent to it
    Vector3 neighbor_position = voxel_position + VOXEL_FACE_NORMALS.at(face);
    if(data->has(neighbor_position)) {
        return true;
    } else {
        return false;
    }
}

void VoxelChunk::_bind_methods() {
    ClassDB::bind_method(D_METHOD("set_voxel", "voxel_position", "data"), &VoxelChunk::set_voxel);
    ClassDB::bind_method(D_METHOD("generate_mesh"), &VoxelChunk::generate_mesh);
    ClassDB::bind_method(D_METHOD("clear_voxels"), &VoxelChunk::clear_voxels);
    
    // enum exposing
    ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(RIGHT, "RIGHT"), "RIGHT", RIGHT);
    ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(LEFT, "LEFT"), "LEFT", LEFT);
    ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(TOP, "TOP"), "TOP", TOP);
    ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(BOTTOM, "BOTTOM"), "BOTTOM", BOTTOM);
    ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(FRONT, "FRONT"), "FRONT", FRONT);
    ClassDB::bind_integer_constant(get_class_static(), _gde_constant_get_enum_name(BACK, "BACK"), "BACK", BACK);
}

