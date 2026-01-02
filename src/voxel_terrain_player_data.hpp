#pragma once

#include <godot_cpp/godot.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/area3d.hpp>
#include <godot_cpp/classes/shape3d.hpp>
#include <godot_cpp/classes/thread.hpp>

using namespace godot;

class VoxelTerrainPlayerData : public RefCounted {
    GDCLASS(VoxelTerrainPlayerData, RefCounted);
    
public:
    // if the player leaves this area, the chunks will update to follow the player.
    Area3D * loading_threshold;
    Ref<Shape3D> loading_threshold_shape = Ref<Shape3D>();
    

    // important so the threads can understand if their chunks to load have changed.
    // REFACTOR NOTICE: On the surface, this member could be replaced by loading_threshold.global_position.
    // However, last_loading_position is used by threads.
    // Replacing it with loading_threshold.global_position is NOT thread safe.
    // Do not repurpose last_loading_position using loading_threshold.global_position. It WILL cause an ERROR.
    Vector3 last_loading_position;

    // the chunks to load within the player's render distance.
    Dictionary chunks_to_load = Dictionary();
    // the chunks to remove outside the player's render distance.
    Dictionary chunks_to_remove = Dictionary();
    
    Ref<Thread> chunk_loading_thread = Ref<Thread>();
    Ref<Thread> chunk_removal_thread = Ref<Thread>();
    
    VoxelTerrainPlayerData();
    ~VoxelTerrainPlayerData();
    void _init();

    void set_threads(Ref<Thread> loading_thread, Ref<Thread> removal_thread);
    
    static void _bind_methods();
};
