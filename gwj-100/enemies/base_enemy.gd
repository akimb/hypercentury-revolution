class_name BaseEnemy extends CharacterBody3D

@export var max_health := 100.0

@onready var damage_number_spawnpoint: Marker3D = $"Damage Number Spawnpoint"

static var _damage_number_pool: Array = []
const DAMAGE_NUMBER = preload("uid://c830anl422bor")

var current_health : float = max_health:
	set(value):
		current_health = value
		
		if current_health <= 0.0:
			print("DEATH")

func _ready() -> void:
	current_health = max_health

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	
	move_and_slide()

func calculate_damage(damage : float) -> void:
	current_health -= damage
	spawn_damage_number(damage)

func spawn_damage_number(damage_value : float) -> void:
	var number := _get_damage_number()
	get_tree().current_scene.add_child(number)
	number.set_values_and_animate(
		str(roundi(damage_value)),
		damage_number_spawnpoint.global_position,
		1.0
	)

# Default state: Chase Player
# if within specified distance, 
# switch to attack state
 
static func _get_damage_number() -> DamageNumber:
	while not _damage_number_pool.is_empty():
		var pooled = _damage_number_pool.pop_back()
		if is_instance_valid(pooled):
			return pooled
 	
	var number := DAMAGE_NUMBER.instantiate() as DamageNumber
	number.tree_exiting.connect(func(): _damage_number_pool.append(number))
	return number
