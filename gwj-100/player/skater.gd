class_name Player extends CharacterBody3D

signal current_velocity
signal ground_pounded(combo: int)
const GRAVITY := 9.8
@onready var spin_combo_sound: AudioStreamPlayer3D = $SpinComboSound
@onready var player_ui: Control = $"CameraRig/SpringArm3D/Main Camera/Player UI"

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

@export_group("Hover")
@export var hover_stiffness := 300.0
@export var hover_damping := 18.0
@export_range(0.0, 2.0) var hover_landing_impact := 0.3
@export var hover_min_height := 0.03
@export var hover_bob_amount := 0.008
@export var hover_bob_speed := 1.2
@export_group("")

@export var stick_angle_slow := 35.0
@export var stick_angle_fast := 8.0

@export_group("Landing Assist")
@export var landing_lookahead := 1.0
@export var landing_steps := 10
@export var land_align_time := 0.45
@export var land_align_buffer := 0.05
@export var air_level_speed := 1.5
@export_range(0.0, 1.0) var land_min_up_dot := 0.25
@export_flags_3d_physics var landing_mask := 1
@export_range(45.0, 90.0) var vert_angle_deg := 85.0
@export_range(-1.0, 1.0) var crash_min_up_dot := 0.5
@export var vert_release_drop := 0.1
@export_range(0.0, 1.0) var vert_exit_min_up := 0.7
@export_group("")

@onready var rays: Array[RayCast3D] = [
	$RayCastBack, 
	$RayCastFront, 
	$RayCastBack2, 
	$RayCastFront2
]
@onready var forward_corrector: RayCast3D = $ForwardCorrector
@onready var booster_trail: Trail3D = $skateboard/Trail3D
@onready var crosshair: TextureRect = $"CameraRig/SpringArm3D/Main Camera/Player UI/Crosshair"
@onready var main_camera: Camera3D = $"CameraRig/SpringArm3D/Main Camera"
@onready var weapon_holder: Marker3D = $"Weapon Holder"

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
var ui_tween : Tween
var launch_y := 0.0
var vert_hold := false
var hover_vel := 0.0
var hover_time := 0.0
var _landing_query: PhysicsRayQueryParameters3D
enum SpinState { NONE, SPINNING, POUNDING }
var spin_state := SpinState.NONE
var is_spinning_attack: bool:
	get: return spin_state != SpinState.NONE
var can_spin := true
var pre_spin_velocity := Vector3.ZERO
var spin_drift := Vector3.ZERO
var spin_combo := 1
var spin_combo_progress := 0.0
var _spin_angle := 0.0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_bar.value = 0.0
	meter_bar.value = 0.0
	
	player_ui.show()
	
	_landing_query = PhysicsRayQueryParameters3D.new()
	_landing_query.exclude = [get_rid()]
	$SpinComboTimer.one_shot = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		mouse_vis_toggle = !mouse_vis_toggle
		
		if mouse_vis_toggle:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta):
	current_velocity.emit(velocity.length())
	_update_board_pitch(delta)

	# no trail when riding backwards or it drags through the board, air spins are fine
	booster_trail.emitting = not is_grounded or velocity.dot(-global_basis.z) > 0.5
	if not is_spinning_attack and reset_orientation():
		return
	
	handle_front_crash()
	
	var sum := Vector3.ZERO
	var hits := 0
	var vert_launching := steep_timer > 0.0 and velocity.y > 0.0
	
	not_all_rays_colliding = false
	for ray in rays:
		if ray.is_colliding():
			var n := ray.get_collision_normal()
			if (vert_launching or _vert_holding()) and n.y > 0.5:
				continue
			if n.dot(global_basis.y) > 0.4:
				var weight = 1.0 / maxf(_ray_height(ray), 0.05)
				sum += n * weight
				hits += 1
		else:
			not_all_rays_colliding = true
				
	var forward := -global_basis.z
	jump_timer -= delta
	steep_timer -= delta
	
	var grounded = hits > 0 and jump_timer <= 0.0

	if grounded:
		var speed := velocity.length()
		if speed > 1.0:
			var away := velocity.dot(sum.normalized()) / speed
			var max_bend := 3.0
			if was_grounded:
				var speed_t := clampf(speed / top_speed, 0.0, 1.0)
				max_bend = lerpf(stick_angle_slow, stick_angle_fast, speed_t)
			if away > sin(deg_to_rad(max_bend)):
				grounded = false

	if is_spinning_attack:
		_process_spin_attack(delta, grounded)
		return

	if grounded:
		var just_landed: bool = not was_grounded
		was_grounded = true
		can_spin = true
		var target := sum.normalized()
		last_raw_normal = target
		if target.y < cos(deg_to_rad(vert_angle_deg)):
			last_steep_normal = target
			steep_timer = 0.25
		if just_landed:
			ground_normal = target
			hover_vel = velocity.dot(ground_normal) * hover_landing_impact
		else:
			ground_normal = ground_normal.lerp(target, 1.0 - exp(-15.0 * delta)).normalized()
		forward = (forward - ground_normal * forward.dot(ground_normal)).normalized()
		global_basis = Basis.looking_at(forward, ground_normal)
		vert_air = false
		vert_hold = false
		launch_y = global_position.y

	elif was_grounded:
		was_grounded = false
		if steep_timer > 0.0 and velocity.y > 0.0:
			vert_air = true
			vert_dir = Vector3(last_steep_normal.x, 0.0, last_steep_normal.z).normalized()
			global_position += vert_dir * 0.01
		vert_hold = vert_air
	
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
			determine_hypercombo()
	
	if not grounded:
		velocity.y -= GRAVITY * delta
	else:
		velocity -= last_raw_normal * velocity.dot(last_raw_normal)

		var g := Vector3.DOWN * GRAVITY
		velocity += (g - last_raw_normal * g.dot(last_raw_normal)) * delta
	

	
	is_grounded = grounded
	steer(delta, grounded)
	if not grounded and not is_spinning_attack:
		align_for_landing(delta)

	move_and_slide()
	snap_to_ground(grounded, delta)
	
	velocity *= 1.0 - 0.1 * delta

@export_group("Air Spin")
@export var air_spin_speed_deg := 360.0
@export var air_spin_up_time := 0.05
@export var air_spin_stop_time := 0.04
@export_group("Skid")
@export var skid_angle_deg := 25.0
@export var skid_friction := 18.0
@export_group("Handbrake")
@export var handbrake_turn_mult := 2.2
@export_range(0.0, 1.0) var handbrake_follow := 0.6
@export var handbrake_grip := 3.0
@export_group("Spin Attack")
@export var spin_attack_tilt_deg := 15.0
@export var spin_attack_upright_speed := 8.0
@export var spin_hop := 2.0
@export_range(0.0, 1.0) var spin_drift_keep := 0.5
@export var spin_gravity_scale := 0.15
@export var spin_max_fall := 1.5
@export var spin_combo_window := 0.9
@export var spin_presses_base := 2.0
@export var spin_presses_per_combo := 0.5
@export var spin_max_combo := 8
@export var spin_visual_speed_deg := 900.0
@export var spin_visual_speed_per_combo := 180.0
@export var pound_speed := 25.0
@export var pound_speed_per_combo := 4.0
@export var pound_bounce := 6.0
@export var pound_bounce_per_combo := 1.5
@export_range(0.0, 1.0) var pound_keep_speed := 0.25
@export var pound_explosion_data:ExplosionData
@export_group("")

var air_spin_vel := 0.0
var skidding := false
var handbraking := false
var is_grounded := false

func steer(delta: float, grounded: bool) -> void:
	if is_spinning_attack:
		return
		
	var input := Input.get_axis("right", "left")
	lean = lerpf(lean, input, 1.0 - exp(-lean_speed * delta))

	if grounded:
		var forward := -global_basis.z
		var flat_vel := velocity - ground_normal * velocity.dot(ground_normal)
		var flat_speed := flat_vel.length()

		skidding = false
		if flat_speed > 0.5:
			var roll := absf(flat_vel.dot(forward)) / flat_speed
			skidding = rad_to_deg(acos(clampf(roll, 0.0, 1.0))) > skid_angle_deg

		var speed := flat_speed if skidding else absf(velocity.dot(forward))
		var speed_t := clampf(speed / top_speed, 0.0, 1.0)
		var turn_rate := lerpf(turn_rate_slow, turn_rate_fast, speed_t)
		var can_turn := clampf(speed / 1.5, 0.0, 1.0)
		handbraking = Input.is_action_pressed("backward") and input != 0.0
		if handbraking:
			turn_rate *= handbrake_turn_mult
		var angle := lean * turn_rate * can_turn * delta

		var rot := Basis(ground_normal.normalized(), angle)
		global_basis = (rot * global_basis).orthonormalized()

		var side := global_basis.x
		var side_speed := velocity.dot(side)
		if skidding:
			velocity -= side * (side_speed - move_toward(side_speed, 0.0, skid_friction * delta))
		else:
			var follow := handbrake_follow if handbraking else 1.0
			velocity = Basis(ground_normal.normalized(), angle * follow) * velocity
			side_speed = velocity.dot(side)
			var g := handbrake_grip if handbraking else grip
			velocity -= side * side_speed * (1.0 - exp(-g * delta))
		air_spin_vel = 0.0
	else:
		skidding = false
		handbraking = false
		var max_spin := deg_to_rad(air_spin_speed_deg)
		var target_spin := input * max_spin
		var ramp_time := air_spin_up_time if input != 0.0 else air_spin_stop_time
		if ramp_time <= 0.0:
			air_spin_vel = target_spin
		else:
			air_spin_vel = move_toward(air_spin_vel, target_spin, max_spin / ramp_time * delta)
		var rot := Basis(global_basis.y.normalized(), air_spin_vel * delta)
		global_basis = (rot * global_basis).orthonormalized()

	skateboard_mesh.rotation.z = lean * deg_to_rad(visual_lean_deg)


func snap_to_ground(grounded: bool, delta: float) -> void:
	if not grounded:
		hover_vel = 0.0
		return
	if velocity.dot(ground_normal) > 0.5:
		return
	if steep_timer > 0.0 and velocity.y > 0.0:
		return

	var closest := INF
	var new_normal := ground_normal
	var reach := INF
	for ray in rays:
		ray.force_raycast_update()
		reach = minf(reach, _ray_reach(ray))
		if ray.is_colliding():
			var d := _ray_height(ray)
			if d < closest:
				closest = d
				new_normal = ray.get_collision_normal()
	if closest == INF:
		return

	hover_time += delta
	var target_h := ride_height + sin(hover_time * hover_bob_speed * TAU) * hover_bob_amount
	var offset := closest - target_h

	if offset > 0.0:
		var bend := rad_to_deg(ground_normal.angle_to(new_normal))
		var speed_t := clampf(velocity.length() / top_speed, 0.0, 1.0)
		var max_bend := lerpf(stick_angle_slow, stick_angle_fast, speed_t)
		if bend > max_bend:
			return

	hover_vel += (-hover_stiffness * offset - hover_damping * hover_vel) * delta

	var new_dist := closest + hover_vel * delta
	var clamped := clampf(new_dist, hover_min_height, reach - 0.02)
	if clamped != new_dist:
		hover_vel = 0.0
	move_and_collide(global_basis.y * (clamped - closest))

func _ray_height(ray: RayCast3D) -> float:
	return (global_position - ray.get_collision_point()).dot(global_basis.y)

func _ray_reach(ray: RayCast3D) -> float:
	return -(ray.position.y + ray.target_position.y)

func get_current_weapon() -> WeaponBase:
	return weapon_holder.get_active_weapon()

#region Landing assist

func align_for_landing(delta: float) -> void:
	var hit := predict_landing()

	if vert_hold or vert_air:
		if global_position.y > launch_y - vert_release_drop:
			return
		if hit.is_empty() or velocity.y > 0.0 or hit.normal.y < vert_exit_min_up:
			return
		var remaining_v := maxf(float(hit.time) - land_align_buffer, delta)
		_rotate_board_toward(hit.normal, clampf(delta / remaining_v, 0.0, 1.0))
		return

	if not hit.is_empty() and hit.normal.y < land_min_up_dot:
		hit = {}

	if hit.is_empty():
		_rotate_board_toward(Vector3.UP, 1.0 - exp(-air_level_speed * delta))
		return

	var time_to_impact: float = hit.time

	if time_to_impact > land_align_time:
		_rotate_board_toward(hit.normal, 1.0 - exp(-air_level_speed * delta))
		return

	var remaining := maxf(time_to_impact - land_align_buffer, delta)
	_rotate_board_toward(hit.normal, clampf(delta / remaining, 0.0, 1.0))


func predict_landing() -> Dictionary:
	var space := get_world_3d().direct_space_state
	_landing_query.collision_mask = landing_mask

	var step := landing_lookahead / float(maxi(landing_steps, 1))
	var g := Vector3.DOWN * GRAVITY
	var from := global_position
	var vel := velocity

	for i in landing_steps:
		var to := from + vel * step + 0.5 * g * step * step
		_landing_query.from = from
		_landing_query.to = to
		var hit := space.intersect_ray(_landing_query)
		if not hit.is_empty():
			var seg_len := maxf(from.distance_to(to), 0.0001)
			var frac := from.distance_to(hit.position) / seg_len
			return {
				"normal": hit.normal,
				"position": hit.position,
				"time": (float(i) + frac) * step,
			}
		from = to
		vel += g * step

	return {}


func _vert_holding() -> bool:
	return vert_hold and global_position.y > launch_y - vert_release_drop


func _rotate_board_toward(target_up: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	target_up = target_up.normalized()
	var up := global_basis.y
	var fwd := -global_basis.z

	var target_fwd := fwd - target_up * fwd.dot(target_up)

	if target_fwd.length() < 0.05:
		var axis := up.cross(target_up)
		if axis.length() < 0.001:
			axis = global_basis.x
		var angle := up.angle_to(target_up) * weight
		global_basis = (Basis(axis.normalized(), angle) * global_basis).orthonormalized()
		return

	var target := Basis.looking_at(target_fwd.normalized(), target_up)
	var q := global_basis.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), weight)
	global_basis = Basis(q)

#endregion

func calculate_damage(dmg):
	return

func reset_orientation() -> bool:
	
	if not not_all_rays_colliding or global_basis.y.dot(Vector3.UP) > 0.99:
		return false
	if _vert_holding():
		return false
	
	for ray in ray_correctors:
		ray.force_raycast_update()
		if ray.is_colliding():
			if ray.get_collision_normal().dot(global_basis.y) > crash_min_up_dot:
				continue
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
			vert_hold = false
			was_grounded = false
			steep_timer = 0.0
			jump_timer = 0.0
			lean = 0.0
			return true
	
	return false

func handle_front_crash() -> void:
	if velocity.length() < 5.0:
		return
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

func start_spin_trick() -> void:
	if is_spinning_attack or not can_spin or (spin_tween and spin_tween.is_running()):
		return
	can_spin = false
	spin_combo_progress = 0.0
	spin_combo = 1
	pre_spin_velocity = velocity
	spin_drift = Vector3(velocity.x, 0.0, velocity.z) * spin_drift_keep
	velocity = spin_drift + Vector3.UP * spin_hop
	air_spin_vel = 0.0
	hover_vel = 0.0
	spin_state = SpinState.SPINNING
	_play_combo_sound()
	$SpinComboTimer.start(spin_combo_window)
	#spin_tween = create_tween()
	#spin_tween.tween_property(skateboard_mesh, "rotation_degrees:y", 360.0, 0.5).from(0.0).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_IN_OUT)

func pose_spin_attack(delta: float) -> void:
	var flat := -global_basis.z
	flat.y = 0.0
	if flat.length_squared() < 0.01:
		flat = global_basis.y
		flat.y = 0.0
		if flat.length_squared() < 0.01:
			return
	var target := Basis.looking_at(flat.normalized(), Vector3.UP)
	var w := 1.0 - exp(-spin_attack_upright_speed * delta)
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), w))

func _update_board_pitch(delta: float) -> void:
	var target := deg_to_rad(spin_attack_tilt_deg) if spin_state == SpinState.SPINNING else 0.0
	skateboard_mesh.rotation.x = lerpf(skateboard_mesh.rotation.x, target, 1.0 - exp(-spin_attack_upright_speed * delta))

	var spin_speed := deg_to_rad(spin_visual_speed_deg + spin_visual_speed_per_combo * maxi(spin_combo - 1, 0))
	if spin_state == SpinState.SPINNING:
		_spin_angle = fmod(_spin_angle + spin_speed * delta, TAU)
	elif _spin_angle > 0.0:
		_spin_angle = move_toward(_spin_angle, TAU, spin_speed * delta)
		if _spin_angle >= TAU:
			_spin_angle = 0.0
	skateboard_mesh.rotation.y = _spin_angle

func _process_spin_attack(delta: float, grounded: bool) -> void:
	is_grounded = false
	hover_vel = 0.0
	if grounded:
		_pound_impact(true)
		return

	pose_spin_attack(delta)
	if spin_state == SpinState.SPINNING:
		if Input.is_action_just_pressed("jump"):
			_add_spin_progress()
		velocity.x = spin_drift.x
		velocity.z = spin_drift.z
		velocity.y = maxf(velocity.y - GRAVITY * spin_gravity_scale * delta, -spin_max_fall)
	else:
		velocity = Vector3.DOWN * (pound_speed + pound_speed_per_combo * (spin_combo - 1))

	move_and_slide()
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().y > 0.5:
			_pound_impact(false)
			return

func _add_spin_progress() -> void:
	if spin_combo >= spin_max_combo:
		return
	spin_combo_progress += 1.0
	if spin_combo_progress >= roundf(spin_presses_base + spin_presses_per_combo * (spin_combo - 1)):
		spin_combo_progress = 0.0
		spin_combo += 1
		$SpinComboTimer.start(spin_combo_window)
		_play_combo_sound()

const COMBO_PITCHES: Array[float] = [1.0, 1.1225, 1.2599, 1.3348, 1.4983, 1.6818, 1.8877, 2.0]

func _play_combo_sound() -> void:
	spin_combo_sound.pitch_scale = COMBO_PITCHES[clampi(spin_combo - 1, 0, COMBO_PITCHES.size() - 1)]
	spin_combo_sound.play()

func _start_pound() -> void:
	if spin_state == SpinState.SPINNING:
		spin_state = SpinState.POUNDING

func _pound_impact(snap: bool) -> void:
	if snap:
		var closest := INF
		for ray in rays:
			if ray.is_colliding():
				closest = minf(closest, _ray_height(ray))
		if closest < INF and closest > ride_height:
			move_and_collide(-global_basis.y * (closest - ride_height))

	var combo := spin_combo
	spin_state = SpinState.NONE
	calculate_pound_explosion(pound_explosion_data,combo)
	pound_explosion_data.spawn(get_parent(), global_position - Vector3(0,1,0))

	$SpinComboTimer.stop()
	spin_combo = 0
	spin_combo_progress = 0.0

	var keep := Vector3(pre_spin_velocity.x, 0.0, pre_spin_velocity.z) * pound_keep_speed
	velocity = keep + Vector3.UP * (pound_bounce + pound_bounce_per_combo * (combo - 1))
	jump_timer = maximum_air_time
	was_grounded = false
	ground_normal = Vector3.UP
	can_spin = false
	main_camera.shake(minf(1.5 + combo * 0.5, 5.0), 0.2 + combo * 0.03)
	ground_pounded.emit(combo)

func determine_hypercombo() -> void:
	if meter_bar.value >= 100.0:
		start_hypercombo()
	else:
		start_spin_trick()

func start_hypercombo() -> void:
	pass

func heal(heal_value: float) -> void:
	if health_bar.value >= player_max_health:
		return
	health_bar.value += heal_value

func build_meter(meter_value: float) -> void:
	if meter_bar.value >= 100.0:
		return
	meter_bar.value += meter_value
	
func _on_head_hitter_body_entered(body: Node3D) -> void:
	if body is BaseEnemy:
		body.switch_to(body.previous_state, body.stun)


func _on_spin_combo_timer_timeout() -> void:
	_start_pound()


func calculate_pound_explosion(explosion_data:ExplosionData, combo:float) -> ExplosionData:
	var radius = 2 + combo * 0.75
	var damage = explosion_data.min_damage * combo
	var duration = 0.2 + 0.1 * combo
	explosion_data.radius = radius
	explosion_data.min_damage = damage
	explosion_data.max_damage = damage
	explosion_data.duration = duration
	return explosion_data

#region UI
func animate_max_ammo() -> void:
	player_ui.animate_scale(player_ui.ammo.max_ammo, 0.2, 0.4, true, Color.GOLD)

#endregion
