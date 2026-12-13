class_name BaseEnemy extends CharacterBody3D

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = get_gravity().y * delta
	
	move_and_slide()
