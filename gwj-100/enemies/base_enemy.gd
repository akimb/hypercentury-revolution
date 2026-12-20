class_name BaseEnemy extends CharacterBody3D

signal died

@export var max_health := 100.0
@export var enemy_speed := 6.0
@export var enemy_projectile : PackedScene
@export var coins_given := 5
@export var death_meter_value := 2.0
@export var shooting_delay_time := 1.0
@export var stun_time := 1.0
@export var anim_player : AnimationPlayer

@export var lag := 0.4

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
@onready var on_hit_sound: AudioStreamPlayer3D = $OnHitSound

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

const LEAD_TIME := 1.5
const TOL := 0.3
const JUKE := 0.5
const STEP := 0.2
const MIN_SPD := 1.0

var conf := 0.0
var spd := 0.0
var head := 0.0
var raw_head := 0.0
var has_head := false
var yaw := 0.0
var vy := 0.0
var guess := Vector3.ZERO
var guess_t := 0.0

var original_layer : int
var original_mask : int

const DAMAGE_NUMBER := preload("uid://c830anl422bor")
const HIT_FX := preload("res://vfx/particles/electric_hit.tscn")
var no_turning_states : Array[LimboState]
var current_health : float = max_health:
	set(value):
		current_health = value

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	no_turning_states = [climb, death]
	original_layer = collision_layer
	original_mask = collision_mask
	
	#previous_state = chase
	state_machine.initial_state = chase
	
	state_machine.initialize(self)
	#state_machine.set_active(true)
	
	#current_health = max_health
	reset()

func reset() -> void:
	state_machine.set_active(false)
	current_health = max_health
	velocity = Vector3.ZERO
	knockback = Vector3.ZERO
	scaling_wall = false
	player_in_range = false
	previous_state = chase
	
	collision_layer = original_layer
	collision_mask = original_mask
	#look_at_modifier_3d.active = true
	get_node("Hitbox/CollisionShape3D").set_deferred("disabled", false)
	
	conf = 0.0
	spd = 0.0
	head = 0.0
	raw_head = 0.0
	has_head = false
	yaw = 0.0
	vy = 0.0
	guess = Vector3.ZERO
	guess_t = 0.0
	
	anim_player.stop()
	nav_agent.set_velocity(Vector3.ZERO)
	nav_agent.target_position = global_position
	
	reset_physics_interpolation()
	state_machine.set_active(true)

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

	if player:
		var vel := player.velocity
		var flat := Vector2(vel.x, vel.z).length()
		var k := 1.0 - exp(-delta / lag)
		if flat > MIN_SPD:
			var raw := atan2(vel.z, vel.x)
			if not has_head:
				has_head = true
				raw_head = raw
				head = raw
			var d := wrapf(raw - raw_head, -PI, PI)
			raw_head += d
			head = lerpf(head, raw_head, k)
			yaw = lerpf(yaw, d / delta, k)
		spd = lerpf(spd, flat, k)
		vy = lerpf(vy, 0.0 if player.is_on_floor() else vel.y, k)

		guess_t -= delta
		if guess_t <= 0.0:
			guess_t += STEP
			var moved := vel.length() * STEP
			if moved > 1.0:
				if player.global_position.distance_to(guess) < moved * TOL:
					conf = minf(conf + STEP / LEAD_TIME, 1.0)
				else:
					conf = maxf(conf - JUKE, 0.0)
			guess = predict(STEP)
	
	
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

func predict(t: float) -> Vector3:
	var pos := player.global_position
	if not has_head or t <= 0.0:
		return pos
	var h := head + yaw * lag
	var off := Vector3(cos(h), 0.0, sin(h)) * spd * t
	if absf(yaw) > 0.05:
		off = Vector3(sin(h + yaw * t) - sin(h), 0.0, cos(h) - cos(h + yaw * t)) * spd / yaw
	off.y = vy * t
	return pos + off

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

	SoundBus.on_hit_sound.play()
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

func hit_fx(pos: Vector3, n := Vector3.ZERO) -> void:
	if n.is_zero_approx():
		n = (pos - global_position.lerp(damage_number_spawnpoint.global_position, 0.5)).normalized()
		if n.is_zero_approx():
			n = Vector3.UP
	var side := Vector3.RIGHT if absf(n.dot(Vector3.RIGHT)) < 0.99 else Vector3.FORWARD
	var x := side.cross(n).normalized()
	var fx := HIT_FX.instantiate() as Node3D
	fx.transform = Transform3D(Basis(x, n, x.cross(n)), pos)
	get_tree().current_scene.add_child(fx)
	fx.reset_physics_interpolation()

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
