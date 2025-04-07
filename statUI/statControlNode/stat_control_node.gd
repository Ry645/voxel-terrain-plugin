extends Control
class_name StatControlNode

@export var statNodeRef:StatNode

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	findStatNode()
	
	statNodeRef.updated.connect(Callable(self, "_onUpdate"))
	statNodeRef.reachedZero.connect(Callable(self, "_onZero"))

func findStatNode():
	# first find in children
	for child in get_children():
		if child is StatNode:
			statNodeRef = child
			#return if found
			return
	
	
	# atuomatic assign statnode reference based on parent children
	# continues until it finds both
	# if there is more than one stat node, it should be right above the stat bar in the hierarchy
	if statNodeRef == null:
		var children = get_parent().get_children()
		var foundSelf:bool = false
		for child in children:
			
			if child is StatNode:
				statNodeRef = child
			
			if child == self: # will always happen somewhere
				foundSelf = true
			
			if foundSelf && statNodeRef != null:
				break
		
		if statNodeRef == null:
			assert(false, "couldn't find StatNode in parent")

func _onUpdate(_currentVal, _minVal, _maxVal):
	pass

func _onZero():
	pass
