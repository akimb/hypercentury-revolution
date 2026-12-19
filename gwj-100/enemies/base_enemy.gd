class_name BaseEnemy extends CharacterBody3D

@export var max_health := 100.0
@export var enemy_speed := 6.0
@export var enemy_projectile : PackedScene
@export var coins_given := 5
@export var death_meter_value := 2.0
@export var shooting_delay_time := 1.0
@export var stun_time := 1.0
@export var anim_player : AnimationPlayer

@onready var damage_number_spawnpoint: Marker3D = $"Damage Number Spawnpoint"
@onready var attack_range: Area3D = $"Attack Range"
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@export var top_checker : RayCast3D
@onready var wall_checker: RayCast3D = $"Wall Checker"
@onready var wall_checker_2: RayCast3D = $"Wall Checker2"
@onready var bullet_spawner: Marker3D = $"Bullet Spawner"

@onready var state_machine: LimboHSM = $"State Machine"
@onready var chase: LimboState = $"State Machine/Chase"
@onready var climb: LimboState = $"State Machine/Climb"
@onready var attack: LimboState = $"State Machine/Attack"
@onready var hurt: LimboState = $"State Machine/Hurt"
@onready var stun: LimboState = $"State Machine/Stun"
@onready var death: LimboState = $"State Machine/Death"
@onready var target_tracker: Marker3D = $"Target Tracker"
@onready var look_at_modifier_3d: LookAtModifier3D = $enemy_robot2/Armature/Skeleton3D/LookAtModifier3D

var knockback := Vector3.ZERO
const KNOCKBACK_DECAY := 30.0
const WALL_SLAM_MIN_SPEED := 6.0
# damage per m/s over the min speed
const WALL_SLAM_DAMAGE := 4.0

static var _damage_number_pool: Array = []
var player : Player
var target : Vector3
var scaling_wall := false
var player_in_range := false

var previous_state : LimboState
const DAMAGE_NUMBER := preload("uid://c830anl422bor")
var no_turning_states : Array[LimboState]
var current_health : float = max_health:
	set(value):
		current_health = value

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	no_turning_states = [climb, death]
	previous_state = chase
	state_machine.initial_state = chase
	
	state_machine.initialize(self)
	state_machine.set_active(true)
	
	current_health = max_health

func switch_to(prev_state : LimboState, state: LimboState) -> void:
	previous_state = prev_state
	state_machine.change_active_state(state)

func apply_knockback(force: Vector3):
	knockback += Vector3(force.x, 0.0, force.z)
	velocity.y += force.y

func _physics_process(delta: float) -> void:
	if not scaling_wall and not is_on_floor():
		velocity.y += get_gravity().y * delta
	
	if player:
		target_tracker.global_position = player.global_position
	look_at_player()
	
	
	velocity += knockback
	move_and_slide()
	check_wall_slam()
	velocity -= knockback
	knockback = knockback.move_toward(Vector3.ZERO, KNOCKBACK_DECAY * delta)

func check_wall_slam() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var normal := hit.get_normal()
		# skip floors, ceilings and the player
		if abs(normal.y) > 0.5 or hit.get_collider() is Player:
			continue
		var impact := -knockback.dot(normal)
		if impact <= 0.0:
			continue
		# wall ate this part of the knockback, take it out so it doesn't come back as a bounce
		knockback += normal * impact
		if impact > WALL_SLAM_MIN_SPEED:
			calculate_damage((impact - WALL_SLAM_MIN_SPEED) * WALL_SLAM_DAMAGE)

func look_at_player() -> void:
	if not player:
		return
	
	if state_machine.get_active_state() in no_turning_states:
		return
	
	target = player.global_position
	
	if global_position.distance_to(target) > 0.01:
		look_at(target, Vector3.UP, true)

func calculate_damage(damage : float, show_number := true) -> void:
	if state_machine.get_active_state() == death:
		return

	current_health -= damage
	if show_number:
		spawn_damage_number(damage)
	
	## TODO Implement states
	if current_health <= 0.0:
		switch_to(previous_state, death)
		return

	var current := state_machine.get_active_state() as LimboState
	if current == stun:
		return
	
	if current != hurt:
		previous_state = current
	
	state_machine.change_active_state(hurt)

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

# if shot at, pause its movement and be stunned 
# if its head is landed on, stun for a while

# 
 
static func _get_damage_number() -> DamageNumber:
	while not _damage_number_pool.is_empty():
		var pooled = _damage_number_pool.pop_back()
		if is_instance_valid(pooled):
			return pooled
 	
	var number := DAMAGE_NUMBER.instantiate() as DamageNumber
	number.tree_exiting.connect(func() -> void: _damage_number_pool.append(number))
	return number


func _on_attack_range_body_entered(body: Node3D) -> void:
	if body is Player:
		player_in_range = true


func _on_attack_range_body_exited(body: Node3D) -> void:
	if body is Player:
		player_in_range = false
