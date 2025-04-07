extends CharacterBody2D
class_name Player

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

@onready var health_stat: StatNode = %healthStat
@onready var interacting_area: InteractingArea = %interactingArea



func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
	
	inputProcess()
	
	move_and_slide()

func inputProcess():
	if Input.is_action_just_pressed("interact"):
		interacting_area.tryInteract()


func _on_health_stat_reached_zero() -> void:
	print("ow")
