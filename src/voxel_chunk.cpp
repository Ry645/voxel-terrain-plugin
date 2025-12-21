#include "voxel_chunk.h"
#include <godot_cpp/core/class_db.hpp>

#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/collision_shape3d.hpp>

#include <unordered_map>
#include <vector>

using namespace godot;

std::unordered_map<Vector3, Variant> _voxel_data;

MeshInstance3D _voxel_mesh_instance;
Material _voxel_material;
CollisionShape3D _voxel_collision_shape;
Array _voxel_surface_data;
PackedVector3Array _voxel_vertices;
PackedVector3Array _voxel_normals;
PackedColorArray _voxel_colors;

//region Constants
enum Face {RIGHT, LEFT, TOP, BOTTOM, FRONT, BACK};

const std::vector<Vector3> VOXEL_VERTEX_LOCATIONS = {
	Vector3(-0.5, -0.5, 0.5),
	Vector3(0.5, -0.5, 0.5),
	Vector3(0.5, -0.5, -0.5),
	Vector3(-0.5, -0.5, -0.5),
	Vector3(-0.5, 0.5, 0.5),
	Vector3(0.5, 0.5, 0.5),
	Vector3(0.5, 0.5, -0.5),
	Vector3(-0.5, 0.5, -0.5),
};

// peak coding
const std::unordered_map<Face, std::vector<std::vector<int>>> VOXEL_FACE_VERTEX_INDICES = {
	{LEFT, {{3, 7, 4},{3, 4, 0}}},
	{RIGHT, {{1, 5, 6},{1, 6, 2}}},
	{BOTTOM, {{3, 0, 1},{3, 1, 2}}},
	{TOP, {{4, 7, 6},{4, 6, 5}}},
	{BACK, {{2, 6, 7},{2, 7, 3}}},
	{FRONT, {{0, 4, 5},{0, 5, 1}}},
};

const std::unordered_map<Face, Vector3> VOXEL_FACE_NORMALS = {
	{LEFT, Vector3(-1, 0, 0)},
	{RIGHT, Vector3(1, 0, 0)},
	{BOTTOM, Vector3(0, -1, 0)},
	{TOP, Vector3(0, 1, 0)},
	{BACK, Vector3(0, 0, -1)},
	{FRONT, Vector3(0, 0, 1)},
};

const std::unordered_map<Face, Color> VOXEL_DEBUG_FACE_COLORS = {
	{LEFT, Color(0, 1, 1, 1)}, // CYAN
	{RIGHT, Color(1, 0, 0, 1)}, // RED
	{BOTTOM, Color(1, 0, 1, 1)}, // MAGENTA
	{TOP, Color(0, 1, 0, 1)}, // GREEN
	{BACK, Color(1, 1, 0, 1)}, // YELLOW
	{FRONT, Color(0, 0, 1, 1)}, // BLUE
};
//endregion Constants


void VoxelChunk::_bind_methods() {
}

VoxelChunk::VoxelChunk() {
	// Initialize any variables here.
}

VoxelChunk::~VoxelChunk() {
	// Add your cleanup here.
}

/**
 * sets a voxel in this chunk to the associated data.
 */
void VoxelChunk::set_voxel(voxel_position:Vector3, data) {
	_voxel_data[voxel_position] = data
}

/**
 * generates this chunk's mesh.
 */
void VoxelChunk::generate_mesh() {
	// init in this method instead of _ready() to avoid interacting with the scene tree for threading purposes
	_init_mesh()
	
	// cut short if no voxels exist, avoids error
	if _voxel_data.size() <= 0:
		return
	
	// prevent size = 0
	_voxel_surface_data.resize(Mesh.ARRAY_MAX)
	
	var face_list:Array[Face] = [LEFT, RIGHT, BOTTOM, TOP, BACK, FRONT]
	for voxel_position in _voxel_data.keys():
		// checks if faces are covered based on what is in the _voxel_data array
		for face in face_list:
			if !_face_has_neighbor(_voxel_data, face, voxel_position):
				_add_voxel_face(face, voxel_position, _voxel_data[voxel_position])
	
	_commit_array_mesh()
}

/**
 * clears voxels and stored voxel data.
 */
void VoxelChunk::clear_voxels() {
	(_voxel_mesh_instance.mesh as ArrayMesh).clear_surfaces()
	
	// clear all arrays
	for data_arr in [_voxel_data, _voxel_surface_data, _voxel_vertices, _voxel_normals, _voxel_colors]:
		data_arr.clear()
}

/**
 * initializes all needed objects for rendering this chunk's mesh.
 */
void VoxelChunk::_init_mesh() {
	_voxel_mesh_instance = MeshInstance3D.new()
	_voxel_mesh_instance.mesh = ArrayMesh.new()
	
	// collision
	_voxel_collision_shape = CollisionShape3D.new()
	add_child(_voxel_collision_shape)
	
	// colors TEMP
	_voxel_material = StandardMaterial3D.new()
	_voxel_material.vertex_color_use_as_albedo = true
	
	add_child(_voxel_mesh_instance)
}

/**
 * commits surface array data into the array mesh
 */
void VoxelChunk::_commit_array_mesh() {
	_voxel_surface_data[Mesh.ARRAY_VERTEX] = _voxel_vertices
	_voxel_surface_data[Mesh.ARRAY_NORMAL] = _voxel_normals
	_voxel_surface_data[Mesh.ARRAY_COLOR] = _voxel_colors
	
	(_voxel_mesh_instance.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _voxel_surface_data)
	_voxel_mesh_instance.set_surface_override_material(0, _voxel_material)
	
	// collision
	_voxel_collision_shape.shape = _voxel_mesh_instance.mesh.create_trimesh_shape()
}

/**
 * adds a voxel face to the members of the voxel surface data array to commit to the array mesh.
 */
void VoxelChunk::_add_voxel_face(face: Face, face_position: Vector3, color:Color) {
	var face_vertex_indices = VOXEL_FACE_VERTEX_INDICES[face]
	for triangle in face_vertex_indices:
		for face_index in triangle:
			_voxel_vertices.append(VOXEL_VERTEX_LOCATIONS[face_index] + face_position)
			_voxel_normals.append(VOXEL_FACE_NORMALS[face])
			_voxel_colors.append(color)
}

/**
 * returns whether or not face with voxel_position has the same location as another face
 */
std::bool VoxelChunk::_face_has_neighbor(data: Dictionary[Vector3, Variant], face:Face, voxel_position:Vector3) {
	// the function of adding the face normal is checking if there is a voxel adjacent to it
	var neighbor_position = voxel_position + VOXEL_FACE_NORMALS[face]
	if data.has(neighbor_position):
		return true
	else:
		return false
}
