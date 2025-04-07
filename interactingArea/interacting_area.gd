## inherit this script to override methods
extends Area2D
class_name InteractingArea

## the user this area will affect.
## if null, defaults to parent.
@export var user:Node2D

## if true, the user is force auto assigned to be the parent instead of the owner
## useful for adding into a level
@export var userIsParent:bool = true

var storedArea:InteractableArea

func _ready() -> void:
	findUser()

func findUser():
	# if only user is null, then default to owner
	# if both user and owner is null, then default to parent
	if user == null:
		user = owner
		if owner == null || userIsParent:
			user = get_parent()

func _physics_process(delta: float) -> void:
	tryHover()

func tryHover(args:Array = []):
	# default logic
	var closestArea:InteractableArea
	for area:Area2D in get_overlapping_areas():
		if area is InteractableArea && area.canHover(args): # empty args
			if !closestArea:
				closestArea = area
			
			closestArea = returnFavoredArea(area, closestArea)
	if closestArea:
		closestArea.hover(args)
		storedArea = closestArea
	else:
		storedArea = null

## default: closest interactableArea is returned
func returnFavoredArea(area1:InteractableArea, area2:InteractableArea) -> InteractableArea:
	var returnArea1:bool = area1.global_position.distance_to(global_position) < area2.global_position.distance_to(global_position)
	return area1 if returnArea1 else area2

## default, just interact
func tryInteract(args:Array = []):
	if storedArea != null:
		storedArea.interact(args)
