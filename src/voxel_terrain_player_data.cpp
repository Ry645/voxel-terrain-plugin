#include "voxel_terrain_player_data.hpp"

VoxelTerrainPlayerData::VoxelTerrainPlayerData() {
    
}

VoxelTerrainPlayerData::~VoxelTerrainPlayerData() {
    
}

void VoxelTerrainPlayerData::_init() {
    
}

void VoxelTerrainPlayerData::set_threads(Ref<Thread> loading_thread, Ref<Thread> removal_thread) {
	chunk_loading_thread = loading_thread;
	chunk_removal_thread = removal_thread;
}

void VoxelTerrainPlayerData::_bind_methods() {
    
}
