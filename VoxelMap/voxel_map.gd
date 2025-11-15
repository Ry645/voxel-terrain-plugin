extends Node3D

var _starter_cube:MeshInstance3D

func _ready() -> void:
	_init_starter_cube()


func _init_starter_cube():
	_starter_cube = MeshInstance3D.new()
	_starter_cube.mesh = BoxMesh.new()
	_starter_cube.mesh.material = StandardMaterial3D.new()
	_starter_cube.mesh.material.albedo_color = Color(0.080566406, 0.859375, 0.3665352, 1)
	
	add_child(_starter_cube)
