
#include "voxel_terrain.hpp"

#include <godot_cpp/core/object.hpp>
#include <godot_cpp/classes/scene_tree.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

void VoxelTerrainGD::PlayerData::init_threads(Ref<Thread> loading_thread, Ref<Thread> removal_thread)
{
	chunk_loading_thread = loading_thread;
	chunk_removal_thread = removal_thread;
}

void VoxelTerrainGD::PlayerData::init_chunks_to_load_and_remove(Ref<Dictionary> load, Ref<Dictionary> remove)
{
	chunks_to_load = load;
	chunks_to_remove = remove;
}

void VoxelTerrainGD::PlayerData::_bind_methods() {
	ClassDB::bind_method(D_METHOD("init_threads", "loading_thread", "removal_thread"), &VoxelTerrainGD::PlayerData::init_threads);
	ClassDB::bind_method(D_METHOD("init_chunks_to_load_and_remove", "load", "remove"), &VoxelTerrainGD::PlayerData::init_chunks_to_load_and_remove);
}

void VoxelTerrainGD::_ready()
{
	_setup_player_data();
}

void VoxelTerrainGD::_setup_player_data()
{
	Array players = get_tree()->get_nodes_in_group("player");

	// setting up players
	for(Variant player : players)
	{
		Ref<VoxelTerrainGD::PlayerData> new_player = new Ref<VoxelTerrainGD::PlayerData>();
        new_player.instantiate();
        Ref<Thread> loading_thread = new Ref<Thread>;
        Ref<Thread> removal_thread = new Ref<Thread>;
        loading_thread.instantiate();
        removal_thread.instantiate();
		new_player->init_threads(loading_thread, removal_thread);
		_player_data->get(player, 0) = new_player;

		//endregion Setup

		//region Find Chunks
		// triggers chunk loading for a specific player in the player's location.
		// should happen when a player leaves the loading threshold area,

	}
}

void VoxelTerrainGD::_trigger_chunk_loading(Ref<Node3D> player)
{
    PlayerData * player_data = dynamic_cast<PlayerData *>(_player_data->get(player, 0));
	player_data->last_loading_position = player->get_global_position();
	Ref<Dictionary> surrounding_chunks = _find_surrounding_chunks(player_data->last_loading_position, _render_distance);
	Ref<Dictionary> chunks_to_load = _find_chunks_to_load(surrounding_chunks);
	Ref<Dictionary> chunks_to_remove = _find_chunks_to_remove(surrounding_chunks);
	_player_data[player]->init_chunks_to_load_and_remove(chunks_to_load, chunks_to_remove);

	_update_loading_threshold(player);
	_start_chunk_threads(player);
}

void VoxelTerrainGD::_on_loading_threshold_exited(Ref<Node3D> possible_player, Ref<Area3D> threshold_area)
{

	//if node.is_in_group("player"):
	if((bool)dynamic_cast<Camera3D*>(&possible_player->get_parent()))
	{
		// HACK TEST
		Ref<Node3D> player = possible_player->get_parent();
		// HACK TEST
		_trigger_chunk_loading(player);
	}
}

Ref<Dictionary> VoxelTerrainGD::_find_surrounding_chunks(Vector3 point, double radius)
{
	Array surrounding_chunks = Array();
	int render_diameter = int(radius * 2) / _chunk_size;
	int chunk_range_start = (render_diameter / 2) *  - 1;
	int chunk_range_end = render_diameter + chunk_range_start;

	// finds the chunks in the bounding sphere of a radius around the point
	for(int x=chunk_range_start; x< chunk_range_end; x+=1)
	{
		for(int y=chunk_range_start; y< chunk_range_end; y+=1)
		{
			for(int z=chunk_range_start; z< chunk_range_end; z+=1)
			{
				Vector3 chunk_possibly_in_radius = Vector3(x, y, z) + _get_chunk_from_point(point, _chunk_size);
				Vector3 chunk_location = chunk_possibly_in_radius * _chunk_size;
				if(chunk_location.distance_to(point) < radius)
				{
					surrounding_chunks.append(chunk_possibly_in_radius);
				}
			}
		}
	}

	// converts to dictionary TODO just start as dictionary
	Ref<Dictionary> result = Dictionary();
	for(Vector3 chunk : surrounding_chunks)
	{
		result[chunk] = 0;
	}

	return result;
}

Vector3 VoxelTerrainGD::_get_chunk_from_point(Vector3 point, double chunk_size)
{
	Vector3 chunk = Vector3(Vector3i(point / chunk_size));
	return chunk;
}

Ref<Dictionary> VoxelTerrainGD::_find_chunks_to_load(Ref<Dictionary> surrounding_chunks)
{

	// find chunks that haven't loaded yet inside the render distance
	Ref<Dictionary> result;
	Ref<Dictionary> vec_chunks = _get_vec_chunks();

	// get anything in surrounding_chunks that is not in vec_chunks
	for(Variant chunk : surrounding_chunks.keys())
	{
		if(!vec_chunks->has(chunk))
		{
			result[chunk] = 0;
		}
	}
	return result;
}

Ref<Dictionary> VoxelTerrainGD::_find_chunks_to_remove(Ref<Dictionary> surrounding_chunks)
{

	// removing chunks outside of render distance
	Ref<Dictionary> result;

	// format _chunks as dictionary of vectors
	Ref<Dictionary> vec_chunks = _get_vec_chunks();

	// get anything in vec_chunks that is not in surrounding_chunks
	for(Ref<Dictionary> chunk : vec_chunks)
	{
		if(!surrounding_chunks.has(chunk))
		{
			result[chunk] = 0;
		}
	}
	return result;
}

Ref<Dictionary> VoxelTerrainGD::_get_vec_chunks()
{

	// format _chunks as dictionary of vectors
	Ref<Dictionary> vec_chunks;
	for(Ref<VoxelChunkGD> chunk_object : _chunks)
	{
		if(chunk_object->is_inside_tree())
		{
			// HACK shouldn't be in _get_vec_chunks(), but oh whatever
			Vector3 vec_chunk = chunk_object->global_position / _chunk_size;
			vec_chunks[vec_chunk] = 0;
		}
	}
	return vec_chunks;

	// dictates how far the player must move to make a new set of chunks to load.

}

void VoxelTerrainGD::_update_loading_threshold(Ref<Node3D> player)
{
	Ref<Area3D> loading_threshold = _player_data[player]->get_loading_threshold();
	if(loading_threshold == null)
	{

		// creates the threshold and connects its area_exited signal to _on_loading_threshold_exited()
		// creation part
		loading_threshold = Area3D->new();
		Ref<CollisionShape3D> collision_shape = CollisionShape3D->new();
		collision_shape->set_shape(SphereShape3D->new());
		loading_threshold->add_child(collision_shape);

		// connect signal part
		(loading_threshold->get_body_exited()).connect(_on_loading_threshold_exited.bind(loading_threshold));

		// put into scene tree
		add_child(loading_threshold);

		// just in case the top line doesn't store a reference
		_player_data[player]->set_loading_threshold(loading_threshold);
	}

	// sets radius
	loading_threshold->get_child(0)->shape.radius = _render_distance * _CHUNK_ZONE_FACTOR;

	// brings to player
	loading_threshold->set_global_position(player->get_global_position());
}

void VoxelTerrainGD::_start_chunk_threads(Ref<Node3D> player)
{
	Ref<Thread> chunk_loading_thread = _player_data[player]->get_chunk_loading_thread();

	//var chunk_removal_thread:Thread = _player_data[player].chunk_removal_thread
	// store last player position to check later (FIXED if the player is going really fast)
	Vector3 last_player_position = _player_data[player]->get_last_loading_position();

	// wait for threads with first start check
	if(chunk_loading_thread->is_started())
	{
		for(int i=0; i<10; i+=1)
		{
			//HACK crashes if i don't wait this way, not sure why
			if(!chunk_loading_thread->is_alive())
			{
				break;
			}
			else
			{
				/* await this->get_tree()->process_frame; */ // no equivalent to await in c++ !
			}
		}
		chunk_loading_thread->wait_to_finish();
	}
	if(last_player_position != _player_data[player]->get_last_loading_position())
	{
		return ;
		// this only happens if the player is going so fast that they keep triggering this function over and over again

	}// start the threads
	_player_data[player]->get_chunk_loading_thread()->start(_thread_generate_terrain.bind(_player_data[player]));

	//_player_data[player].chunk_removal_thread.start() # CONTINUE, implement unloading of chunks

	//endregion

	//region Terrain Generation

}

void VoxelTerrainGD::generate_terrain()
{
	_is_generating = true;

	// triggers loading for all players
	for(Variant player : _player_data->keys())
	{
		_trigger_chunk_loading(player);
	}
}

void VoxelTerrainGD::_thread_generate_terrain(Ref<VoxelTerrainGD::PlayerData> player_data)
{
	Vector3 current_loading_position = player_data->get_last_loading_position();
	Array chunks_to_generate = player_data->get_chunks_to_load()->keys();

	// sorts based on distance to player_chunk
	Vector3 player_chunk = _get_chunk_from_point(player_data->get_last_loading_position(), _chunk_size);
	chunks_to_generate.sort_custom([](Vector3 vec1, Vector3 vec2) 
	{	return vec1.distance_to(player_chunk) < vec2.distance_to(player_chunk);;);
	}
	for(Variant chunk : chunks_to_generate)
	{

		//print(player_data.last_loading_position)
		// should abort if the loading position changes since that's a new set of chunks to generate
		bool loading_position_changed = player_data->get_last_loading_position() != current_loading_position;
		bool should_exit = !_is_generating |  | loading_position_changed;

		// abort if needed
		if(should_exit)
		{
			return ;
		}

		Vector3 chunk_position = chunk * _chunk_size;
		_generate_chunk(chunk_position);
	}
}

void VoxelTerrainGD::_generate_chunk(Vector3 chunk_position)
{
	Variant chunk = VoxelChunkGD->new();
	_chunks.append(chunk);

	// loops through all voxels in the chunk
	for(int x=0; x<_chunk_size; x+=1)
	{
		for(int y=0; y<_chunk_size; y+=1)
		{
			for(int z=0; z<_chunk_size; z+=1)
			{
				Vector3 voxel_position = Vector3(x, y, z) + chunk_position;
				_generate_voxel(chunk, voxel_position);
			}
		}
	}

	// after voxels added, generates the mesh and adds it to the scene tree (thread safe)
	chunk->generate_mesh();
	add_child.call_deferred(chunk);

	// the logic behind generating a single voxel inside of a chunk of terrain.
	// OVERRIDE this function in an inherited script to change its behavior.

}

void VoxelTerrainGD::_generate_voxel(Ref<VoxelChunkGD> chunk, Vector3 voxel_position)
{

	// TODO: temporary generation calculation, will improve later
	Vector3 noise_sample_location = voxel_position * _terrain_scope;
	Variant rand = _noise->get_noise_3dv(noise_sample_location);
	if(rand < _cut_off)
	{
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

void VoxelTerrainGD::set_cut_off(double cut_off)
{
	_cut_off = Math::clamp(cut_off,  - 1.0, 1.0);

	// sets the total size of the world for generation of voxels.
	// this is the bounding box for the creation of terrain.
	// clamps between Vector3.ZERO and infinity.
	//func set_map_size(map_size:Vector3) -> void:

	//_map_size = map_size.max(Vector3.ZERO)
	// sets the zoom amount of the world terrain.
	// this value determines how large a voxel is in relation to the noise map it generates from.
	// ie, a higher zoom value means the surrounding world looks larger and has more detail.

}

void VoxelTerrainGD::set_terrain_scope(double terrain_scope)
{
	_terrain_scope = terrain_scope;

	// sets the possible colors this voxel map can use.

}

void VoxelTerrainGD::set_colors(Array colors)
{
	_colors = colors;

	// stops world generation.

}

void VoxelTerrainGD::stop_generation()
{
	_is_generating = false;
}

void VoxelTerrainGD::_exit_tree()
{

	// cleanup of threads, common courtesy
	for(Ref<VoxelTerrainGD::PlayerData> player_data : _player_data->values())
	{
		player_data->get_chunk_loading_thread()->wait_to_finish();
		player_data->get_chunk_removal_thread()->wait_to_finish();
	}
}

void VoxelTerrainGD::_bind_methods() {
	ClassDB::bind_method(D_METHOD("generate_terrain"), &VoxelTerrainGD::generate_terrain);
	ClassDB::bind_method(D_METHOD("set_cut_off", "cut_off"), &VoxelTerrainGD::set_cut_off);
	ClassDB::bind_method(D_METHOD("set_terrain_scope", "terrain_scope"), &VoxelTerrainGD::set_terrain_scope);
	ClassDB::bind_method(D_METHOD("set_colors", "colors"), &VoxelTerrainGD::set_colors);
	ClassDB::bind_method(D_METHOD("stop_generation"), &VoxelTerrainGD::stop_generation);

}

