@tool

extends Node
class_name LayerSoundNode

@export var playing:bool = false
@export var includeDelays:bool = false
@export var soundDelays:Array[float]

func _process(delta: float) -> void:
	if Engine.is_editor_hint() && playing:
		playSounds()
		playing = false

func playSounds():
	var children = get_children()
	for i in range(children.size()):
		var child = children[i]
		if child is AudioStreamPlayer:
			child.play()
			if includeDelays:
				await get_tree().create_timer(soundDelays[i]).timeout
