
#include "voxel_terrain.hpp"

#include <godot_cpp/core/object.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/classes/camera3d.hpp>
#include <godot_cpp/classes/sphere_shape3d.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <godot_cpp/classes/node.hpp>

VoxelTerrain::PlayerData::PlayerData() {
    
}

VoxelTerrain::PlayerData::~PlayerData() {
    memdelete<Dictionary>(chunks_to_load);
    memdelete<Dictionary>(chunks_to_remove);
}

void VoxelTerrain::PlayerData::_init() {
    
}

void VoxelTerrain::PlayerData::init_threads(Ref<Thread> loading_thread, Ref<Thread> removal_thread) {
	chunk_loading_thread = loading_thread;
	chunk_removal_thread = removal_thread;
}

void VoxelTerrain::PlayerData::init_chunks_to_load_and_remove(Dictionary * load, Dictionary * remove) {
    memdelete<Dictionary>(chunks_to_load);
    memdelete<Dictionary>(chunks_to_remove);
    
	chunks_to_load = load;
	chunks_to_remove = remove;
}

VoxelTerrain::VoxelTerrain() {
    _chunk_size = 32;
	_chunks = memnew(Array);
	_noise = memnew(FastNoiseLite);
	_player_data = memnew(Dictionary);
	_is_generating = true;

	_render_distance = 256;
	_cut_off = -0.75;
	_terrain_scope = 1.0;
	_colors = memnew(Array);
}

VoxelTerrain::~VoxelTerrain() {
    memdelete<Array>(_chunks);
    memdelete<FastNoiseLite>(_noise);
    memdelete<Dictionary>(_player_data);
	_is_generating = true;

	_render_distance = 256;
	_cut_off = -0.75;
	_terrain_scope = 1.0;
    memdelete<Array>(_colors);
}


void VoxelTerrain::_ready() {
	_setup_player_data();
}

void VoxelTerrain::_setup_player_data() {
	TypedArray<Node> players = get_tree()->get_nodes_in_group("player");

	// setting up players
	for(int i = 0; i < players.size(); i++) {
		Ref<VoxelTerrain::PlayerData> new_player_data(memnew(VoxelTerrain::PlayerData));
        Ref<Thread> loading_thread(memnew(Thread));
        Ref<Thread> removal_thread(memnew(Thread));
		new_player_data->init_threads(loading_thread, removal_thread);
		(*_player_data)[players[i]] = new_player_data;
	}
}

VoxelTerrain::PlayerData * VoxelTerrain::_get_player_data(Variant player) {
    return cast_to<PlayerData>((*_player_data)[player]);
}


void VoxelTerrain::_trigger_chunk_loading(Node3D * player) {
    PlayerData * player_data = _get_player_data(player);
	player_data->last_loading_position = player->get_global_position();
	Dictionary * surrounding_chunks = _find_surrounding_chunks(player_data->last_loading_position, _render_distance);
	Dictionary * chunks_to_load = _find_chunks_to_load(surrounding_chunks);
	Dictionary * chunks_to_remove = _find_chunks_to_remove(surrounding_chunks);
	player_data->init_chunks_to_load_and_remove(chunks_to_load, chunks_to_remove);
    
    memdelete<Dictionary>(surrounding_chunks);

	_update_loading_threshold(player);
	_start_chunk_threads(player);
}

void VoxelTerrain::_on_loading_threshold_exited(Node3D * possible_player, Area3D * threshold_area) {
    Camera3D * player = cast_to<Camera3D>(possible_player->get_parent());
	if(player) { // if parent is Camera3D
		// HACK TEST
		_trigger_chunk_loading(player);
	}
}

Dictionary * VoxelTerrain::_find_surrounding_chunks(Vector3 point, double radius) {
	Dictionary * surrounding_chunks = memnew(Dictionary);
	int render_diameter = int(radius * 2) / _chunk_size;
	int chunk_range_start = (render_diameter / 2) * -1;
	int chunk_range_end = render_diameter + chunk_range_start;

	// finds the chunks in the bounding sphere of a radius around the point
	for(int x = chunk_range_start; x < chunk_range_end; x += 1) {
		for(int y = chunk_range_start; y < chunk_range_end; y += 1) {
			for(int z = chunk_range_start; z < chunk_range_end; z += 1) {
				Vector3 chunk_possibly_in_radius = Vector3(x, y, z) + _get_chunk_from_point(point, _chunk_size);
				Vector3 chunk_location = chunk_possibly_in_radius * _chunk_size;
				if(chunk_location.distance_to(point) < radius) {
					(*surrounding_chunks)[chunk_possibly_in_radius] = 0;
				}
			} // for z
		} // for y
	} // for x

	return surrounding_chunks;
}

Vector3 VoxelTerrain::_get_chunk_from_point(Vector3 point, double chunk_size) {
	Vector3 chunk = Vector3(Vector3i(point / chunk_size));
	return chunk;
}

Dictionary * VoxelTerrain::_find_chunks_to_load(Dictionary * surrounding_chunks) {
	// find chunks that haven't loaded yet inside the render distance
	Dictionary * vec_chunks = _get_vec_chunks();
	// get anything in surrounding_chunks that is not in vec_chunks
    Dictionary * result = _find_chunks_in_a_not_in_b(surrounding_chunks, vec_chunks);
    // deallocate vec_chunks
    memdelete<Dictionary>(vec_chunks);
	return result;
}

Dictionary * VoxelTerrain::_find_chunks_to_remove(Dictionary * surrounding_chunks) {
	// removing chunks outside of render distance
	// format _chunks as dictionary of vectors
	Dictionary * vec_chunks = _get_vec_chunks();
	// get anything in vec_chunks that is not in surrounding_chunks
    Dictionary * result = _find_chunks_in_a_not_in_b(vec_chunks, surrounding_chunks);
    // deallocate vec_chunks
    memdelete<Dictionary>(vec_chunks);
	return result;
}

Dictionary * VoxelTerrain::_find_chunks_in_a_not_in_b(Dictionary * a, Dictionary * b) {
	Dictionary * result = memnew(Dictionary);
	// get anything in a that is not in b
	for(Vector3 chunk : a->keys()) {
		if(!b->has(chunk)) {
			(*result)[chunk] = 0;
		}
	}
	return result;
}

Dictionary * VoxelTerrain::_get_vec_chunks() {

	// format _chunks as dictionary of vectors
	Dictionary * vec_chunks = memnew(Dictionary);
	for(Object * chunk_object : (*_chunks)) {
        VoxelChunk * voxel_chunk = cast_to<VoxelChunk>(chunk_object);
		if(voxel_chunk->is_inside_tree()) {
			// HACK getting the chunk index shouldn't be in _get_vec_chunks() and should instead be in
            // the VoxelChunk object itself, but oh whatever
			Vector3 vec_chunk = voxel_chunk->get_global_position() / _chunk_size;
			(*vec_chunks)[vec_chunk] = 0;
		}
	}
	return vec_chunks;
}

void VoxelTerrain::_update_loading_threshold(Node3D * player) {
	Area3D * loading_threshold = _get_player_data(player)->loading_threshold;
	if(loading_threshold == NULL) {
		// creates the threshold and connects its area_exited signal to _on_loading_threshold_exited()
		// creation part
		loading_threshold = memnew(Area3D);
		CollisionShape3D * collision_shape = memnew(CollisionShape3D);
        Ref<SphereShape3D> sphere_shape(memnew(SphereShape3D));
		collision_shape->set_shape(sphere_shape);
		loading_threshold->add_child(collision_shape);

		// connect signal
        Callable signal_callable = Callable(this, "_on_loading_threshold_exited");
		loading_threshold->connect("body_exited", signal_callable.bind(loading_threshold));

		// put into scene tree
		add_child(loading_threshold);

		// store in player_data->loading_threshold
        _get_player_data(player)->loading_threshold = loading_threshold;
	}

    // sets the radius
	// what the f**k is this piece of sh**
	cast_to<SphereShape3D>(*cast_to<CollisionShape3D>(loading_threshold->get_child(0))->get_shape())->set_radius(_render_distance * _CHUNK_ZONE_FACTOR);

	// brings to player
	loading_threshold->set_global_position(player->get_global_position());
}

void VoxelTerrain::_start_chunk_threads(Node3D * player) {
	Ref<Thread> chunk_loading_thread = _get_player_data(player)->chunk_loading_thread;

	// store last player position to check later (FIXED if the player is going really fast)
	Vector3 last_player_position = _get_player_data(player)->last_loading_position;

	// wait for threads with first start check
	if(chunk_loading_thread->is_started()) {
		chunk_loading_thread->wait_to_finish();
	}
	// start the threads
    Callable thread = Callable(this, "_thread_generate_terrain");
	_get_player_data(player)->chunk_loading_thread->start(thread.bind(_get_player_data(player)));

	//_player_data[player].chunk_removal_thread.start() # CONTINUE, implement unloading of chunks
}

void VoxelTerrain::generate_terrain() {
	_is_generating = true;

	// triggers loading for all players
	for(Object * player_object : _player_data->keys()) {
        Node3D * player = cast_to<Node3D>(player_object);
		_trigger_chunk_loading(player);
	}
}

bool VoxelTerrain::_sort_by_distance(Vector3 vec1, Vector3 vec2, Vector3 player_chunk) {
    return vec1.distance_to(player_chunk) < vec2.distance_to(player_chunk);
}

void VoxelTerrain::_thread_generate_terrain(PlayerData * player_data) {
	Vector3 current_loading_position = player_data->last_loading_position;
	Array chunks_to_generate = player_data->chunks_to_load->keys();

	// sorts based on distance to player_chunk
	Vector3 player_chunk = _get_chunk_from_point(player_data->last_loading_position, _chunk_size);
    Callable sort_method = Callable(this, "_sort_by_distance");
	chunks_to_generate.sort_custom(sort_method.bind(player_chunk));
    // loops through chunks to generate
	for(Vector3 chunk : chunks_to_generate) {
		// should abort if the loading position changes since that's a new set of chunks to generate
		bool loading_position_changed = player_data->last_loading_position != current_loading_position;
		bool should_exit = !_is_generating || loading_position_changed;

		// abort if needed
		if(should_exit) {
			return ;
		}

		Vector3 chunk_position = chunk * _chunk_size;
		_generate_chunk(chunk_position);
	}
}

void VoxelTerrain::_generate_chunk(Vector3 chunk_position) {
	VoxelChunk * chunk = memnew(VoxelChunk);
	_chunks->append(chunk);

	// loops through all voxels in the chunk
	for(int x = 0; x < _chunk_size; x++) {
		for(int y = 0; y < _chunk_size; y++) {
			for(int z = 0; z < _chunk_size; z++) {
				Vector3 voxel_position = Vector3(x, y, z) + chunk_position;
				_generate_voxel(chunk, voxel_position);
			}
		}
	}

	// after voxels added, generates the mesh and lazily adds it to the scene tree (thread safe)
	chunk->generate_mesh();
    call_deferred("add_child", chunk);

	// the logic behind generating a single voxel inside of a chunk of terrain.
	// OVERRIDE this function in an inherited script to change its behavior.

}

void VoxelTerrain::_generate_voxel(VoxelChunk * chunk, Vector3 voxel_position) {

	// TODO: temporary generation calculation, will improve later
	Vector3 noise_sample_location = voxel_position * _terrain_scope;
	float rand = _noise->get_noise_3dv(noise_sample_location);
	if(rand < _cut_off) {
		chunk->set_voxel(voxel_position, _colors[0]);

		//if rand < _cut_off:
		//if voxel_position.y >= _map_size.y - 4:
		//chunk.set_voxel(voxel_position, _colors[0])
		//else:

		//chunk.set_voxel(voxel_position, _colors[1])
		// sets the cut off value for world generation.
		// this value determines the thickness of the voxels present in the terrain.

	}
}

void VoxelTerrain::set_cut_off(double cut_off) {
	_cut_off = Math::clamp(cut_off, -1.0, 1.0);

	// sets the total size of the world for generation of voxels.
	// this is the bounding box for the creation of terrain.
	// clamps between Vector3.ZERO and infinity.
	//func set_map_size(map_size:Vector3) -> void:

	//_map_size = map_size.max(Vector3.ZERO)
	// sets the zoom amount of the world terrain.
	// this value determines how large a voxel is in relation to the noise map it generates from.
	// ie, a higher zoom value means the surrounding world looks larger and has more detail.

}

void VoxelTerrain::set_terrain_scope(double terrain_scope) {
	_terrain_scope = terrain_scope;

	// sets the possible colors this voxel map can use.

}

void VoxelTerrain::set_colors(Array colors) {
	_colors = &colors;

	// stops world generation.

}

void VoxelTerrain::stop_generation() {
	_is_generating = false;
}

void VoxelTerrain::_exit_tree() {

	// cleanup of threads, common courtesy
	for(Ref<VoxelTerrain::PlayerData> player_data : _player_data->values()) {
		player_data->chunk_loading_thread->wait_to_finish();
		player_data->chunk_removal_thread->wait_to_finish();
	}
}

void VoxelTerrain::_bind_methods() {
	ClassDB::bind_method(D_METHOD("generate_terrain"), &VoxelTerrain::generate_terrain);
	ClassDB::bind_method(D_METHOD("set_cut_off", "cut_off"), &VoxelTerrain::set_cut_off);
	ClassDB::bind_method(D_METHOD("set_terrain_scope", "terrain_scope"), &VoxelTerrain::set_terrain_scope);
	ClassDB::bind_method(D_METHOD("set_colors", "colors"), &VoxelTerrain::set_colors);
	ClassDB::bind_method(D_METHOD("stop_generation"), &VoxelTerrain::stop_generation);
    
    ClassDB::bind_method(D_METHOD("_on_loading_threshold_exited", "possible_player", "threshold_area"), &VoxelTerrain::_on_loading_threshold_exited);
    ClassDB::bind_method(D_METHOD("_thread_generate_terrain", "player_data"), &VoxelTerrain::_thread_generate_terrain);
    ClassDB::bind_method(D_METHOD("_sort_by_distance", "vec1", "vec2", "player_chunk"), &VoxelTerrain::_sort_by_distance);
}

