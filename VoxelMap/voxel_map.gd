extends Node3D

@export var map_size:Vector3 = Vector3(32, 32, 32)
@export var random_threshold:float = 0.5
var _starter_cube:MeshInstance3D

func _ready() -> void:
	_init_starter_cube()
	_generate_terrain()


func _init_starter_cube():
	_starter_cube = MeshInstance3D.new()
	_starter_cube.mesh = BoxMesh.new()
	_starter_cube.mesh.material = StandardMaterial3D.new()
	_starter_cube.mesh.material.albedo_color = Color(0.080566406, 0.859375, 0.3665352, 1)

## TODO refactor to VoxelTerrainGenerator
func _generate_terrain():
	var rng = RandomNumberGenerator.new()
	
	for x in range(map_size.x):
		for z in range(map_size.z):
			for y in range(map_size.y):
				var rand = rng.randf()
				if rand < random_threshold:
					var new_cube = _starter_cube.duplicate()
					new_cube.position = Vector3(x, y, z)
					add_child(new_cube)


func regenerate_terrain():
	for child in get_children():
		child.queue_free()
	_generate_terrain()
