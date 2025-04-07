## inherit this script to override methods
extends Area2D
class_name InteractableArea

## the user this area will affect.
## if null, defaults to parent.
@export var user:Node2D

## if true, the user is force auto assigned to be the parent instead of the owner
## useful for adding into a level
@export var userIsParent:bool = true

## the path of the shader applied when hovered
## if an empty string, no shader is applied
@export var hoverShaderPath:StringName = "res://shaders/outline/outlineShader.tres"

signal hovered()
signal interacted()

#TEST test all of this

## if the user doesn't have a shader material, give it an outline shader on runtime
## make all of its children use user material as well
func _ready() -> void:
	findUser()
	setOutlineShader()
	#_testMethods() #don't uncomment this unless troubleshooting

func findUser():
	# if only user is null, then default to owner
	# if both user and owner is null, then default to parent
	if user == null:
		user = owner
		if owner == null || userIsParent:
			user = get_parent()

func setOutlineShader():
	# setting default material
	if user.material == null && hoverShaderPath != "":
		user.material = load(hoverShaderPath)
		
		Util.setPropertyForChildren(user, "use_parent_material", true)

## emits hovered, also shows and hides a default outline
func hover(args:Array = []):
	if canHover(args):
		hovered.emit()
		
		# default behavior unless overriden
		showOutline()
		await get_tree().physics_frame
		hideOutline()

## emits interacted, NEEDS TO BE CONNECTED
func interact(args:Array = []):
	if canInteract(args):
		interacted.emit()

## defaults to true
func canHover(args:Array = []) -> bool:
	return true

## defaults to true
func canInteract(args:Array = []) -> bool:
	return true

## only works if shader is specific path, otherwise needs an override
func showOutline():
	if hoverShaderPath == "res://shaders/outline/outlineShader.tres":
		user.material.set_instance_shader_parameter("process", true)

## only works if shader is specific path, otherwise needs an override
func hideOutline():
	if hoverShaderPath == "res://shaders/outline/outlineShader.tres":
		user.material.set_instance_shader_parameter("process", false)


func _testMethods():
	hover()
	canHover()
	interact()
	canInteract()
	showOutline()
	hideOutline()
	Util.setPropertyForChildren(self, "modulate", Color(0,0,0))
