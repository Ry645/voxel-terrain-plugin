#pragma once

#include <godot_cpp/classes/node3d.hpp>

namespace godot {

class VoxelTerrain : public Node3D {
	GDCLASS(VoxelTerrain, Node3D)

private:
	double time_passed;

protected:
	static void _bind_methods();

public:
	VoxelTerrain();
	~VoxelTerrain();
};

} // namespace godot
