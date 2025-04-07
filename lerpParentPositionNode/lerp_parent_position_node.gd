extends Node2D

@export var moveTimeArr:Array[float]
@export var positionArr:Array[Vector2]
@export var positionIndex:int = 0
@export var moveCurve:Curve

var targetPosition:Vector2
var beginPosition:Vector2

var isLerping:bool

signal done(index:int)

func _ready() -> void:
	$moveTimer.wait_time = moveTimeArr[positionIndex]
	get_parent().position = positionArr[positionIndex]
	targetPosition = positionArr[positionIndex]

func _physics_process(delta: float) -> void:
	if $moveTimer.is_stopped():
		get_parent().position = targetPosition
		return
	var weight:float = moveCurve.sample(($moveTimer.wait_time - $moveTimer.time_left) / $moveTimer.wait_time)
	get_parent().position = lerp(beginPosition, targetPosition, weight)

func setPositionToLerp(index:int):
	positionIndex = index
	$moveTimer.start(moveTimeArr[index % moveTimeArr.size()])
	if index >= 1:
		beginPosition = positionArr[index - 1]
	else:
		beginPosition = get_parent().global_position
	
	targetPosition = positionArr[index]

func advancePosition():
	if positionIndex + 1 >= positionArr.size():
		print(self, "reached end of positionArr")
		return
	
	setPositionToLerp(positionIndex + 1)


func _on_move_timer_timeout() -> void:
	done.emit(positionIndex)
