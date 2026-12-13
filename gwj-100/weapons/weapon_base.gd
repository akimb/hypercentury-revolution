extends Node3D

enum WEAPON_TYPE {
	SEMI_AUTO,
	FULL_AUTO,
}

@export var weapon_mesh : Node3D
@export var weapon_type : WEAPON_TYPE
@export var rate_of_fire := 4.0
@export var recoil_knockback := 1.0

@onready var weapon_raycast: RayCast3D = $"Weapon Raycast"
@onready var cooldown_timer: Timer = $"Cooldown Timer"

var shooting := false
var player : Player

func _ready() -> void:
	cooldown_timer.one_shot = true
	player = get_tree().get_first_node_in_group("player")

func _physics_process(_delta: float) -> void:
	match weapon_type:
		
		WEAPON_TYPE.SEMI_AUTO:
			shooting = Input.is_action_just_pressed("shoot")
		
		WEAPON_TYPE.FULL_AUTO:
			shooting = Input.is_action_pressed("shoot")
	
	if shooting and cooldown_timer.is_stopped():
		cooldown_timer.start(1.0 / rate_of_fire)
		shoot()

func shoot() -> void:
	weapon_raycast.force_raycast_update()
	
	if weapon_raycast.is_colliding():
		var collider := weapon_raycast.get_collider()
		
		if collider:
			print("hit object")
		#if collider is BaseEnemy:
		#	pass

func _reload() -> void:
	pass

func _animate_shooting() -> void:
	pass

func _animate_reload() -> void:
	pass
