#pragma once

#include <godot_cpp/classes/static_body3d.hpp>

namespace godot {

/**
 * a chunk of voxels.
 */
class VoxelChunk : public StaticBody3D {
	GDCLASS(VoxelChunk, StaticBody3D)

private:
	double time_passed;

protected:
	static void _bind_methods();

public:
	VoxelChunk();
	~VoxelChunk();
};

} // namespace godot
