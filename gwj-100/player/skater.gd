class_name Player extends CharacterBody3D

signal current_velocity
const GRAVITY := 9.8

@export var player_max_health := 100.0

@export var skateboard_mesh: Node3D
@export var ray_correctors: Array[RayCast3D] = []

@export var jump_velocity := 5.0
@export var maximum_air_time := 0.25
@export var lean_speed := 6.0
@export var turn_rate_slow := 2.5
@export var turn_rate_fast := 1.0
@export var top_speed := 15.0
@export var decelerate_speed := 25.0
@export var bump_speed := 5.0
@export var grip := 10.0
@export var visual_lean_deg := 20.0

@export var vert_pull := 0 

@export var ride_height := 0.1 
@export var snap_distance := 0.3

@export var stick_angle_slow := 35.0
@export var stick_angle_fast := 8.0

@onready var rays: Array[RayCast3D] = [
	$RayCastBack, 
	$RayCastFront, 
	$RayCastBack2, 
	$RayCastFront2
]
@onready var forward_corrector: RayCast3D = $ForwardCorrector
@onready var crosshair: TextureRect = $"CameraRig/SpringArm3D/Main Camera/Player UI/Crosshair"
@onready var main_camera: Camera3D = $"CameraRig/SpringArm3D/Main Camera"

@onready var health_bar: ProgressBar = $"CameraRig/SpringArm3D/Main Camera/Player UI/Player Healthbar/Health Bar"
@onready var meter_bar: ProgressBar = $"CameraRig/SpringArm3D/Main Camera/Player UI/Meter Progressbar/Meter Bar"

var vert_air := false
var vert_dir := Vector3.ZERO      
var lean := 0.0
var ground_normal := Vector3.UP
var was_grounded = true
var last_steep_normal := Vector3.ZERO
var steep_timer := 0.0
var not_all_rays_colliding : bool = false
var last_raw_normal := Vector3.UP
var jump_timer := 0.0
var reset_basis = Basis.IDENTITY
var mouse_vis_toggle := false
var left_perspective : bool = false
var swap_tween: Tween
var spin_tween : Tween


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_bar.value = player_max_health
	meter_bar.value = 0.0

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		mouse_vis_toggle = !mouse_vis_toggle
		
		if mouse_vis_toggle:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	current_velocity.emit(velocity.length())
	if reset_orientation():
		return
	
	handle_front_crash()
	
	var sum := Vector3.ZERO
	var hits := 0
	var vert_launching := steep_timer > 0.0 and velocity.y > 0.0
	
	not_all_rays_colliding = false
	for ray in rays:
		if ray.is_colliding():
			var n := ray.get_collision_normal()
			if (vert_launching or vert_air) and n.y > 0.5:
				continue
			if n.dot(global_basis.y) > 0.4:
				var dist := ray.global_position.distance_to(ray.get_collision_point())
				var weight = 1.0 / max(dist, 0.05)
				sum += n * weight
				hits += 1
		else:
			not_all_rays_colliding = true
				
	var forward := -global_basis.z
	jump_timer -= delta
	steep_timer -= delta
	
	var grounded = hits > 0 and jump_timer <= 0.0
	
	if grounded:
		was_grounded = true
		var target := sum.normalized()
		last_raw_normal = target
		if target.y < 0.25:
			last_steep_normal = target
			steep_timer = 0.25
		ground_normal = ground_normal.lerp(target, 1.0 - exp(-15.0 * delta)).normalized()
		forward = (forward - ground_normal * forward.dot(ground_normal)).normalized()
		global_basis = Basis.looking_at(forward, ground_normal)
		vert_air = false

	elif was_grounded:
		was_grounded = false
		if steep_timer > 0.0 and velocity.y > 0.0:
			vert_air = true
			vert_dir = Vector3(last_steep_normal.x, 0.0, last_steep_normal.z).normalized()
			global_position += vert_dir * 0.01
	
	if vert_air:
		velocity -= vert_dir * velocity.dot(vert_dir)
	
	if grounded:
		if Input.is_action_pressed("forward"):
			velocity += forward * delta * 3.0
		if Input.is_action_pressed("backward"):
			velocity -= forward * delta * 3.0
	
	if Input.is_action_just_pressed("jump"):
		if grounded:
			velocity.y = maxf(velocity.y, 0.0) + jump_velocity
			grounded = false
			jump_timer = maximum_air_time
		else:
			spin_trick()
	
	if not grounded:
		velocity.y -= GRAVITY * delta
	else:
		velocity -= ground_normal * velocity.dot(ground_normal)

		var g := Vector3.DOWN * GRAVITY
		velocity += (g - ground_normal * g.dot(ground_normal)) * delta
	

	
	steer(delta)
	move_and_slide()
	snap_to_ground(grounded)
	
	velocity *= 1.0 - 0.1 * delta

func steer(delta: float) -> void:

	var input := Input.get_axis("right", "left")
	lean = lerp(lean, input, 1.0 - exp(-lean_speed * delta))


	var forward := -global_basis.z
	var speed := absf(velocity.dot(forward))
	var speed_t := clampf(speed / top_speed, 0.0, 1.0)
	var turn_rate := lerpf(turn_rate_slow, turn_rate_fast, speed_t)
	var can_turn := clampf(speed / 1.5, 0.0, 1.0)
	var angle := lean * turn_rate * can_turn * delta

	var rot := Basis(ground_normal.normalized(), angle)
	global_basis = rot * global_basis
	velocity = rot * velocity


	var side := global_basis.x
	velocity -= side * velocity.dot(side) * (1.0 - exp(-grip * delta))

	skateboard_mesh.rotation.z = lean * deg_to_rad(visual_lean_deg)

func snap_to_ground(grounded:bool) -> void:
	if not grounded or velocity.dot(ground_normal) > 0.5:
		return

	if steep_timer > 0.0 and velocity.y > 0.0:
		return 
	var closest := INF
	var new_normal := ground_normal
	for ray in rays:
		ray.force_raycast_update()
		if ray.is_colliding():
			var d := ray.global_position.distance_to(ray.get_collision_point())
			if d < closest:
				closest = d
				new_normal = ray.get_collision_normal()

	var gap := closest - ride_height
	if gap <= 0.001 or gap >= snap_distance:
		return


	var bend := rad_to_deg(ground_normal.angle_to(new_normal))
	var speed_t := clampf(velocity.length() / top_speed, 0.0, 1.0)
	var max_bend := lerpf(stick_angle_slow, stick_angle_fast, speed_t)
	if bend > max_bend:
		return

	move_and_collide(-global_basis.y * gap)

func calculate_damage(dmg):
	return

func reset_orientation() -> bool:
	
	if not not_all_rays_colliding or global_basis.y.dot(Vector3.UP) > 0.99:
		return false
	
	for ray in ray_correctors:
		ray.force_raycast_update()
		if ray.is_colliding():
			velocity.x = move_toward(velocity.x, 0, decelerate_speed)
			velocity.z = move_toward(velocity.z, 0, decelerate_speed)
			
			var flat := -global_basis.z
			flat.y = 0.0
			if flat.length() > 0.1:
				global_basis = Basis.looking_at(flat.normalized(), Vector3.UP)
			else:
				global_basis = reset_basis
			
			ground_normal = Vector3.UP
			vert_air = false
			was_grounded = false
			steep_timer = 0.0
			jump_timer = 0.0
			lean = 0.0
			return true
	
	return false

func handle_front_crash() -> void:
	var forward := -global_basis.z
	
	forward_corrector.force_raycast_update()
	if not forward_corrector.is_colliding():
		return
	
	var n := forward_corrector.get_collision_normal()
	if n.dot(global_basis.y) > 0.3:
		return
	if velocity.dot(forward) <= 0.1:
		return
	main_camera.shake()
	velocity = -forward * bump_speed

func spin_trick() -> void:
	if spin_tween and spin_tween.is_running():
		return
	
	spin_tween = create_tween()
	spin_tween.tween_property(skateboard_mesh, "rotation_degrees:y", 360.0, 0.5).from(0.0)

func build_meter(meter_value: float) -> void:
	if meter_bar.value >= 100.0:
		return
	meter_bar.value += meter_value
	
func _on_head_hitter_body_entered(body: Node3D) -> void:
	if body is BaseEnemy:
		body.switch_to(body.previous_state, body.stun)
