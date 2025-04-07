extends Node
class_name AdvanceNode

@export var index:int = 0
@export var minIndex:int = 0
## non-inclusive
@export var maxIndex:int = 10

signal advanced(i:int)

func advance(amount:int = 1):
	setIndex(index + amount)

func setIndex(i:int):
	if i > maxIndex - 1 || i < minIndex:
		print(self, "no")
		return
	
	index = i
	advanced.emit(i)
