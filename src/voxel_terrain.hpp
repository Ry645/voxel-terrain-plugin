#ifndef VOXEL_TERRAIN_H
#define VOXEL_TERRAIN_H

#include "voxel_chunk.hpp"
#include "voxel_terrain_player_data.hpp"

#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/classes/area3d.hpp>
#include <godot_cpp/classes/collision_shape3d.hpp>
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/classes/thread.hpp>
#include <godot_cpp/classes/fast_noise_lite.hpp>

using namespace godot;

// Handles terrain generation with voxels. 

class VoxelTerrain : public Node3D {
	GDCLASS(VoxelTerrain, Node3D);
protected:
	int _chunk_size = 32;
	Array _chunks = Array();
	Ref<FastNoiseLite> _noise = Ref<FastNoiseLite>();
	Dictionary _player_data = Dictionary();
	bool _is_generating = false;

	double _render_distance = 256;
	double _cut_off =  - 0.75;
	double _terrain_scope = 1.0;
	Array _colors = Array();

// data structure meant to contain chunks

// sets up threading for players and puts them in _player_data

public:
    VoxelTerrain();
    ~VoxelTerrain();

	void _ready() override;
// or when terrain generation starts.
	void _setup_player_data();
    
    Ref<VoxelTerrainPlayerData> _get_player_data(Variant player);
    
	void _trigger_chunk_loading(Node3D * player);

// returns an array of chunks (Vector3s) that surround a certain point
	void _on_loading_threshold_exited(Node3D * possible_player, Area3D * threshold_area);

	void _find_surrounding_chunks(Vector3 point, double radius, Dictionary result);

// finds previous chunks to queue for loading.
	static Vector3 _get_chunk_from_point(Vector3 point, double chunk_size);

// finds previous chunks to queue for removal.
	void _find_chunks_to_load(Dictionary surrounding_chunks, Dictionary result);

	void _find_chunks_to_remove(Dictionary surrounding_chunks, Dictionary result);
    
    void _find_chunks_in_a_not_in_b(Dictionary a, Dictionary b, Dictionary result);
    
// based on the render distance.
	void _convert_to_vec_chunks(Dictionary result);

	const double _CHUNK_ZONE_FACTOR = 0.25;
// updates the location of the loading threshold or creates a new one if not created.
// resets its size to the player's render distance.

// starts threads with the purpose of loading and removing chunks.

public:
	void _update_loading_threshold(Node3D * player);
// generates the terrain, forgoing freeing of existing chunks.
	void _start_chunk_threads(Node3D * player);

// to be called as a thread, in generate_terrain().
	void generate_terrain();

    bool _sort_by_distance(Vector3 vec1, Vector3 vec2, Vector3 player_chunk);
    
// generates and loads in a chunk.
	void _thread_generate_terrain(Ref<VoxelTerrainPlayerData> player_data);
// otherwise, this function performs default behavior.
	void _generate_chunk(Vector3 chunk_position);
// clamps between -1.0 and 1.0.
	void _generate_voxel(VoxelChunk * chunk, Vector3 voxel_position);
// terrain_scope should be between 0 and infinity. not clamped tho.
	void set_cut_off(double cut_off);
// TODO: currently determined by height, but subject to customization in the future 
	void set_terrain_scope(double terrain_scope);
// sets whether the generation threads should end the generation of chunks and wait_to_finish().
	void set_colors(Array colors);

//endregion
	void stop_generation();

	void _exit_tree() override;
    
	static void _bind_methods();
};

#endif // VOXEL_TERRAIN_H
