
#ifndef VOXEL_CHUNK_H
#define VOXEL_CHUNK_H

#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/classes/collision_shape3d.hpp>
#include <godot_cpp/classes/material.hpp>
#include <godot_cpp/classes/standard_material3d.hpp>
#include <godot_cpp/classes/mesh_instance3d.hpp>
#include <godot_cpp/classes/static_body3d.hpp>

#include <unordered_map>

using namespace godot;

// a chunk of voxels.

class VoxelChunk : public StaticBody3D {
	GDCLASS(VoxelChunk, StaticBody3D);

protected:
	Dictionary _voxel_data = Dictionary();

	Ref<MeshInstance3D> _voxel_mesh_instance = Ref<MeshInstance3D>();
	Ref<Material> _voxel_material = Ref<Material>();
	Ref<CollisionShape3D> _voxel_collision_shape = Ref<CollisionShape3D>();
	Array _voxel_surface_data = Array();
	PackedVector3Array _voxel_vertices = PackedVector3Array();
	PackedVector3Array _voxel_normals = PackedVector3Array();
	PackedColorArray _voxel_colors = PackedColorArray();

public:
    enum Face {RIGHT, LEFT, TOP, BOTTOM, FRONT, BACK};

	const TypedArray<Vector3> VOXEL_VERTEX_LOCATIONS = TypedArray<Vector3> {
		Vector3(-0.5, -0.5, 0.5), 
		Vector3(0.5, -0.5, 0.5), 
		Vector3(0.5, -0.5, -0.5), 
		Vector3(-0.5, -0.5, -0.5), 
		Vector3(-0.5, 0.5, 0.5), 
		Vector3(0.5, 0.5, 0.5), 
		Vector3(0.5, 0.5, -0.5), 
		Vector3(-0.5, 0.5, -0.5),
    };

	const std::unordered_map<Face, Array> VOXEL_FACE_VERTEX_INDICES = {
		{Face::LEFT, Array {Array {3, 7, 4}, Array {3, 4, 0}}},
		{Face::RIGHT, Array {Array {1, 5, 6}, Array {1, 6, 2}}},
		{Face::BOTTOM, Array {Array {3, 0, 1}, Array {3, 1, 2}}},
		{Face::TOP, Array {Array {4, 7, 6}, Array {4, 6, 5}}},
		{Face::BACK, Array {Array {2, 6, 7}, Array {2, 7, 3}}},
		{Face::FRONT, Array {Array {0, 4, 5}, Array {0, 5, 1}}},
	};

	const std::unordered_map<Face, Vector3> VOXEL_FACE_NORMALS = {
		{Face::LEFT, Vector3(-1, 0, 0)},
		{Face::RIGHT, Vector3(1, 0, 0)},
		{Face::BOTTOM, Vector3(0, -1, 0)},
		{Face::TOP, Vector3(0, 1, 0)},
		{Face::BACK, Vector3(0, 0, -1)},
		{Face::FRONT, Vector3(0, 0, 1)},
	};

	const std::unordered_map<Face, Color> VOXEL_DEBUG_FACE_COLORS = {
        {Face::LEFT, Color(0, 1, 1, 1)}, // CYAN
        {Face::RIGHT, Color(1, 0, 0, 1)}, // RED
        {Face::BOTTOM, Color(1, 0, 1, 1)}, // MAGENTA
        {Face::TOP, Color(0, 1, 0, 1)}, // GREEN
        {Face::BACK, Color(1, 1, 0, 1)}, // YELLOW
        {Face::FRONT, Color(0, 0, 1, 1)}, // BLUE
    };

    VoxelChunk();
    
    ~VoxelChunk();
    
    // sets a voxel in this chunk to the associated data.
	void set_voxel(Vector3 voxel_position, Variant data);

    // generates this chunk's mesh.
    void generate_mesh();

    Ref<ArrayMesh> _get_voxel_array_mesh();
    
    // clears voxels and stored voxel data.
	void clear_voxels();

    // initializes all needed objects for rendering this chunk's mesh.
	void _init_mesh();

    // commits surface array data into the array mesh
	void _commit_array_mesh();

    // adds a voxel face to the members of the voxel surface data array to commit to the array mesh.
	void _add_voxel_face(Face face, Vector3 face_position, Color color);

    // returns whether or not face with voxel_position has the same location as another face
	bool _face_has_neighbor(Dictionary data, Face face, Vector3 voxel_position);

	static void _bind_methods();
};

// exposes enum to godot editor
VARIANT_ENUM_CAST(VoxelChunk::Face)

#endif // VOXEL_CHUNK_H
