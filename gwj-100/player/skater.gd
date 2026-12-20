extends CharacterBody3D
class_name Player

signal current_velocity(speed:float)
signal ground_pounded(combo:int)
# combo 0 means it ended, window is how long until it ends
signal spin_combo_changed(combo:int, window:float)
# 0 to 1 towards the next combo
signal spin_progress_changed(progress:float)
signal died

const DAMAGE_NUMBER_COLOR := Color(1.0, 0.15, 0.15)
var dead:bool = false
const GRAVITY:float = 9.8
@onready var spin_combo_sound: AudioStreamPlayer3D = $SpinComboSound
@onready var player_ui: Control = $"CameraRig/SpringArm3D/Main Camera/Player UI"

@export var player_max_health:float = 100.0

@export var skateboard_mesh: Node3D
@export var ray_correctors: Array[RayCast3D] = []

@export var jump_velocity:float = 5.0
@export var maximum_air_time:float = 0.25
@export var lean_speed:float = 6.0
@export var turn_rate_slow:float = 3.0
@export var turn_rate_fast:float = 1.0
@export var top_speed:float = 15.0
@export var start_accel:float = 12.0
@export var cruise_accel:float = 3.0
@export var decelerate_speed:float = 25.0
var brake:float = 5.0
@export var bump_speed:float = 5.0
@export var grip:float = 12.0
## extra braking (m/s per second) when grounded and not holding forward/backward. 0 = normal coasting
@export var coast_friction:float = 0.0
@export var min_uphill_accel:float = 1.5
@export var visual_lean_deg:float = 20.0

@export var vert_pull:int = 0

@export var ride_height:float = 0.1

@export_group("Hover")
@export var hover_stiffness:float = 300.0
@export var hover_damping:float = 18.0
@export_range(0.0, 2.0) var hover_landing_impact:float = 0.3
@export var hover_min_height:float = 0.03
@export var hover_bob_amount:float = 0.008
@export var hover_bob_speed:float = 1.2
@export_group("")

@export var stick_angle_slow:float = 35.0
@export var stick_angle_fast:float = 8.0

@export_group("Landing Assist")
@export var landing_lookahead:float = 1.0
@export var landing_steps:int = 10
@export var land_align_time:float = 0.45
@export var land_align_buffer:float = 0.05
@export var air_level_speed:float = 1.5
@export_range(0.0, 1.0) var land_min_up_dot:float = 0.25
@export_flags_3d_physics var landing_mask:int = 1
@export_range(45.0, 90.0) var vert_angle_deg:float = 85.0
## steepest surface you can attach to when landing from regular air (vert air ignores this)
@export_range(0.0, 90.0) var land_max_angle_deg:float = 85.0
@export_range(-1.0, 1.0) var crash_min_up_dot:float = 0.5
@export var vert_release_drop:float = 0.1
@export_range(0.0, 1.0) var vert_exit_min_up:float = 0.7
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
@onready var weapon_holder: Marker3D = $"character/rig/Skeleton3D/BoneAttachment3D/Weapon Holder"

@onready var health_bar: ProgressBar = $"CameraRig/SpringArm3D/Main Camera/Player UI/Player Healthbar/Health Bar"
@onready var meter_bar: ProgressBar = $"CameraRig/SpringArm3D/Main Camera/Player UI/Meter Progressbar/Meter Bar"
@onready var animation_player: AnimationPlayer = $character/AnimationPlayer

var vert_air:bool = false
var vert_dir:Vector3 = Vector3.ZERO
var lean:float = 0.0
var ground_normal:Vector3 = Vector3.UP
var was_grounded:bool = true
var last_steep_normal:Vector3 = Vector3.ZERO
var steep_timer:float = 0.0
var not_all_rays_colliding : bool = false
var last_raw_normal:Vector3 = Vector3.UP
var jump_timer:float = 0.0
var reset_basis:Basis = Basis.IDENTITY
var left_perspective : bool = false
var swap_tween: Tween
var spin_tween : Tween
var camera_tween : Tween
var ui_tween : Tween
var launch_y:float = 0.0
var vert_hold:bool = false
var hover_vel:float = 0.0
var hover_time:float = 0.0
var landing_query:PhysicsRayQueryParameters3D
enum SpinState { NONE, SPINNING, POUNDING }
var spin_state:SpinState = SpinState.NONE
var is_spinning_attack:bool:
	get: return spin_state != SpinState.NONE
var can_spin:bool = true
var pre_spin_velocity:Vector3 = Vector3.ZERO
var spin_drift:Vector3 = Vector3.ZERO
var spin_combo:int = 1
var spin_combo_progress:float = 0.0
var spin_angle:float = 0.0
var air_time:float = 0.0
var air_spin_total:float = 0.0

const SPIN_TRICK_MONEY:int = 25
const BIG_AIR_TIME:float = 1.0
const BIG_AIR_MONEY_PER_SEC:int = 20
const DEATH_SCREEN = "uid://vj1lrybcu3"

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_bar.max_value = player_max_health
	refill()

	player_ui.show()

	landing_query = PhysicsRayQueryParameters3D.new()
	landing_query.exclude = [get_rid()]
	$SpinComboTimer.one_shot = true

func _physics_process(delta:float) -> void:
	current_velocity.emit(velocity.length())
	animate_board_spin(delta)

	booster_trail.emitting = !is_grounded || velocity.dot(-global_basis.z) > 0.5
	if !is_spinning_attack && reset_orientation():
		return

	handle_front_crash()

	var sum:Vector3 = Vector3.ZERO
	var hits:int = 0
	var vert_launching:bool = steep_timer > 0.0 && velocity.y > 0.0
	# landing from normal air: don't stick to walls (vert air is allowed back onto the ramp)
	var block_walls:bool = !was_grounded && !vert_hold && !vert_air
	var min_land_up:float = cos(deg_to_rad(land_max_angle_deg))

	not_all_rays_colliding = false
	for ray in rays:
		if ray.is_colliding():
			var n:Vector3 = ray.get_collision_normal()
			if (vert_launching || vert_holding()) && n.y > 0.5:
				continue
			if block_walls && n.y < min_land_up:
				continue
			if n.dot(global_basis.y) > 0.4:
				var weight:float = 1.0 / max(ray_height(ray), 0.05)
				sum += n * weight
				hits += 1
		else:
			not_all_rays_colliding = true

	var forward:Vector3 = -global_basis.z
	jump_timer -= delta
	steep_timer -= delta

	var grounded:bool = hits > 0 && jump_timer <= 0.0

	if grounded:
		var speed:float = velocity.length()
		if speed > 1.0:
			var away:float = velocity.dot(sum.normalized()) / speed
			var max_bend:float = 3.0
			if was_grounded:
				max_bend = lerp(stick_angle_slow, stick_angle_fast, clamp(speed / top_speed, 0.0, 1.0))
			if away > sin(deg_to_rad(max_bend)):
				grounded = false

	if is_spinning_attack:
		process_spin_attack(delta, grounded)
		return

	if grounded:
		var just_landed:bool = !was_grounded
		was_grounded = true
		can_spin = true
		var target:Vector3 = sum.normalized()
		last_raw_normal = target
		if target.y < cos(deg_to_rad(vert_angle_deg)):
			last_steep_normal = target
			steep_timer = 0.25
		if just_landed:
			#land_trick()
			ground_normal = target
			hover_vel = velocity.dot(ground_normal) * hover_landing_impact
		else:
			ground_normal = ground_normal.lerp(target, delta * 15.0).normalized()
		forward = (forward - ground_normal * forward.dot(ground_normal)).normalized()
		global_basis = Basis.looking_at(forward, ground_normal)
		vert_air = false
		vert_hold = false
		launch_y = global_position.y

	elif was_grounded:
		was_grounded = false
		air_time = 0.0
		air_spin_total = 0.0
		if steep_timer > 0.0 && velocity.y > 0.0:
			vert_air = true
			vert_dir = Vector3(last_steep_normal.x, 0.0, last_steep_normal.z).normalized()
			global_position += vert_dir * 0.01
		vert_hold = vert_air

	if vert_air:
		velocity -= vert_dir * velocity.dot(vert_dir)

	# strong push from a stop, drops to cruise_accel as you get near top speed
	var push_t:float = clamp(max(velocity.dot(forward), 0.0) / top_speed, 0.0, 1.0)
	var push:float = lerp(start_accel, cruise_accel, push_t)

	if grounded:
		if Input.is_action_pressed("forward"):
			velocity += forward * delta * push
		if Input.is_action_pressed("backward"):
			velocity -= forward * delta * brake

	if Input.is_action_just_pressed("jump"):
		if grounded:
			velocity.y = max(velocity.y, 0.0) + jump_velocity
			grounded = false
			jump_timer = maximum_air_time
		else:
			determine_hypercombo()

	if !grounded:
		velocity.y -= GRAVITY * delta
	else:
		velocity -= last_raw_normal * velocity.dot(last_raw_normal)

		var g:Vector3 = Vector3.DOWN * GRAVITY
		var slope_pull:Vector3 = g - last_raw_normal * g.dot(last_raw_normal)
		velocity += slope_pull * delta

		if Input.is_action_pressed("forward") && last_raw_normal.y > 0.75:
			var accel:float = push + slope_pull.dot(forward)
			if accel < min_uphill_accel:
				velocity += forward * (min_uphill_accel - accel) * delta

		if coast_friction > 0.0 && !Input.is_action_pressed("forward") && !Input.is_action_pressed("backward"):
			velocity = velocity.move_toward(Vector3.ZERO, coast_friction * delta)



	is_grounded = grounded
	steer(delta, grounded)
	if !grounded && !is_spinning_attack:
		align_for_landing(delta)
		air_time += delta
		air_spin_total += air_spin_vel * delta

	move_and_slide()
	snap_to_ground(grounded, delta)

	velocity *= 1.0 - 0.1 * delta

@export_group("Air Spin")
@export var air_spin_speed_deg:float = 360.0
@export var air_spin_up_time:float = 0.05
@export var air_spin_stop_time:float = 0.04
@export_group("Skid")
@export var skid_angle_deg:float = 25.0
@export var skid_friction:float = 18.0
@export_group("Handbrake")
@export var handbrake_turn_mult:float = 2.2
@export_range(0.0, 1.0) var handbrake_follow:float = 0.6
@export var handbrake_grip:float = 3.0
@export_group("Spin Attack")
@export var spin_attack_tilt_deg:float = 15.0
@export var spin_attack_upright_speed:float = 8.0
@export var spin_hop:float = 2.0
@export_range(0.0, 1.0) var spin_drift_keep:float = 0.5
@export var spin_gravity_scale:float = 0.15
@export var spin_max_fall:float = 1.5
@export var spin_combo_window:float = 0.9
@export var spin_presses_base:float = 2.0
@export var spin_presses_per_combo:float = 0.6
@export var spin_max_combo:int = 8
@export var spin_visual_speed_deg:float = 900.0
@export var spin_visual_speed_per_combo:float = 180.0
@export var pound_speed:float = 25.0
@export var pound_speed_per_combo:float = 4.0
@export var pound_bounce:float = 6.0
@export var pound_bounce_per_combo:float = 1.5
@export_range(0.0, 1.0) var pound_keep_speed:float = 0.25
@export var pound_explosion_data:ExplosionData
@export var pound_damage:float = 13.0
@export_group("")

const SPIN_DMG:float = 0.1
const MASH_RATE:float = 10.0
var mash_t:float = 0.0



var air_spin_vel:float = 0.0
var skidding:bool = false
var handbraking:bool = false
var is_grounded:bool = false

func steer(delta:float, grounded:bool) -> void:
	if is_spinning_attack:
		return

	var input:float = Input.get_axis("right", "left")
	lean = lerp(lean, input, delta * lean_speed)

	if grounded:
		var forward:Vector3 = -global_basis.z
		var flat_vel:Vector3 = velocity - ground_normal * velocity.dot(ground_normal)
		var flat_speed:float = flat_vel.length()

		skidding = false
		if flat_speed > 0.5:
			var roll:float = abs(flat_vel.dot(forward)) / flat_speed
			skidding = rad_to_deg(acos(clamp(roll, 0.0, 1.0))) > skid_angle_deg

		var speed:float = flat_speed if skidding else abs(velocity.dot(forward))
		var turn_rate:float = lerp(turn_rate_slow, turn_rate_fast, clamp(speed / top_speed, 0.0, 1.0))
		var can_turn:float = clamp(speed / 1.5, 0.0, 1.0)
		handbraking = Input.is_action_pressed("backward") && input != 0.0
		if handbraking:
			turn_rate *= handbrake_turn_mult
		var angle:float = lean * turn_rate * can_turn * delta

		var rot:Basis = Basis(ground_normal.normalized(), angle)
		global_basis = (rot * global_basis).orthonormalized()

		var side:Vector3 = global_basis.x
		var side_speed:float = velocity.dot(side)
		if skidding:
			velocity -= side * (side_speed - move_toward(side_speed, 0.0, skid_friction * delta))
		else:
			var follow:float = handbrake_follow if handbraking else 1.0
			velocity = Basis(ground_normal.normalized(), angle * follow) * velocity
			side_speed = velocity.dot(side)
			var g:float = handbrake_grip if handbraking else grip
			velocity -= side * side_speed * g * delta
		air_spin_vel = 0.0
	else:
		skidding = false
		handbraking = false
		var max_spin:float = deg_to_rad(air_spin_speed_deg)
		var target_spin:float = input * max_spin
		var ramp_time:float = air_spin_up_time if input != 0.0 else air_spin_stop_time
		air_spin_vel = move_toward(air_spin_vel, target_spin, max_spin / ramp_time * delta)
		var rot:Basis = Basis(global_basis.y.normalized(), air_spin_vel * delta)
		global_basis = (rot * global_basis).orthonormalized()

	skateboard_mesh.rotation.z = lean * deg_to_rad(visual_lean_deg)

func snap_to_ground(grounded:bool, delta:float) -> void:
	if !grounded:
		hover_vel = 0.0
		return
	if velocity.dot(ground_normal) > 0.5:
		return
	if steep_timer > 0.0 && velocity.y > 0.0:
		return

	var closest:float = INF
	var new_normal:Vector3 = ground_normal
	var reach:float = INF
	for ray in rays:
		ray.force_raycast_update()
		reach = min(reach, -(ray.position.y + ray.target_position.y))
		if ray.is_colliding():
			var d:float = ray_height(ray)
			if d < closest:
				closest = d
				new_normal = ray.get_collision_normal()
	if closest == INF:
		return

	hover_time += delta
	var target_h:float = ride_height + sin(hover_time * hover_bob_speed * TAU) * hover_bob_amount
	var offset:float = closest - target_h

	if offset > 0.0:
		var bend:float = rad_to_deg(ground_normal.angle_to(new_normal))
		var max_bend:float = lerp(stick_angle_slow, stick_angle_fast, clamp(velocity.length() / top_speed, 0.0, 1.0))
		if bend > max_bend:
			return

	hover_vel += (-hover_stiffness * offset - hover_damping * hover_vel) * delta

	var new_dist:float = closest + hover_vel * delta
	var clamped:float = clamp(new_dist, hover_min_height, reach - 0.02)
	if clamped != new_dist:
		hover_vel = 0.0
	move_and_collide(global_basis.y * (clamped - closest))

func ray_height(ray:RayCast3D) -> float:
	return (global_position - ray.get_collision_point()).dot(global_basis.y)

func refill() -> void:
	health_bar.value = player_max_health
	meter_bar.value = 0.0
	for w in weapon_holder.get_children():
		if w is WeaponBase:
			w.replenish_ammo()

func get_current_weapon() -> WeaponBase:
	return weapon_holder.get_active_weapon()

func align_for_landing(delta:float) -> void:
	var hit:Dictionary = predict_landing()

	if vert_hold || vert_air:
		if !hit || velocity.y > 0.0 || hit.normal.y < vert_exit_min_up:
			return
		vert_air = false
		vert_hold = false

	if hit && hit.normal.y < land_min_up_dot:
		hit = {}

	if !hit || hit.time > land_align_time:
		var up:Vector3 = hit.normal if hit else Vector3.UP
		rotate_board_toward(up, delta * air_level_speed)
		return

	rotate_board_toward(hit.normal, clamp(delta / max(hit.time - land_align_buffer, delta), 0.0, 1.0))


func predict_landing() -> Dictionary:
	var space:PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	landing_query.collision_mask = landing_mask

	var step:float = landing_lookahead / landing_steps
	var gravity:Vector3 = Vector3.DOWN * GRAVITY
	var from:Vector3 = global_position
	var vel:Vector3 = velocity

	for i in range(0, landing_steps):
		var to:Vector3 = from + vel*step + 0.5*gravity*step*step
		landing_query.from = from
		landing_query.to = to
		var hit:Dictionary = space.intersect_ray(landing_query)
		if hit:
			var frac:float = from.distance_to(hit.position) / from.distance_to(to)
			return {"normal": hit.normal, "position": hit.position, "time": (i + frac) * step}
		from = to
		vel += gravity*step

	return {}


func vert_holding() -> bool:
	return vert_hold && global_position.y > launch_y - vert_release_drop


func rotate_board_toward(target_up:Vector3, weight:float) -> void:
	target_up = target_up.normalized()
	var forwards:Vector3 = -global_basis.z
	var target_forward:Vector3 = forwards - target_up * forwards.dot(target_up)

	# board is pointing straight into the target so just tip it over
	if target_forward.length() < 0.05:
		var axis:Vector3 = global_basis.y.cross(target_up)
		if axis.length() < 0.001:
			axis = global_basis.x
		var angle:float = global_basis.y.angle_to(target_up) * weight
		global_basis = (Basis(axis.normalized(), angle) * global_basis).orthonormalized()
		return

	var target:Basis = Basis.looking_at(target_forward.normalized(), target_up)
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), weight))


func calculate_damage(dmg:float) -> void:
	if dead or dmg <= 0.0:
		return
	if is_spinning_attack:
		dmg *= SPIN_DMG
	health_bar.value = max(health_bar.value - dmg, 0.0)
	spawn_damage_number(dmg)
	if health_bar.value <= 0.0:
		die()

func die() -> void:
	dead = true
	died.emit()
	SoundBus.stop_all_music()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await Transition.play_transition_change_to_scene()
	get_tree().change_scene_to_file(DEATH_SCREEN)

func spawn_damage_number(dmg:float) -> void:
	if is_inside_tree():
		var number := BaseEnemy._get_damage_number()
		get_tree().current_scene.add_child(number)
		number.set_values_and_animate(str(roundi(dmg)), global_position + Vector3.UP * 1.2, 1.0, 1.0, Color.RED)

func reset_orientation() -> bool:

	if !not_all_rays_colliding || global_basis.y.dot(Vector3.UP) > 0.99:
		return false
	if vert_holding():
		return false

	for ray in ray_correctors:
		ray.force_raycast_update()
		if ray.is_colliding():
			if ray.get_collision_normal().dot(global_basis.y) > crash_min_up_dot:
				continue
			velocity.x = move_toward(velocity.x, 0, decelerate_speed)
			velocity.z = move_toward(velocity.z, 0, decelerate_speed)

			var flat:Vector3 = -global_basis.z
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
			# bailed, no trick
			air_time = 0.0
			air_spin_total = 0.0
			return true

	return false

func handle_front_crash() -> void:
	if velocity.length() < 5.0:
		return
	var forward:Vector3 = -global_basis.z

	forward_corrector.force_raycast_update()
	if !forward_corrector.is_colliding():
		return

	var n:Vector3 = forward_corrector.get_collision_normal()
	if n.dot(global_basis.y) > 0.3:
		return
	if velocity.dot(forward) <= 0.1:
		return
	main_camera.shake()
	velocity = -forward * bump_speed

func start_spin_trick() -> void:
	if is_spinning_attack || !can_spin || (spin_tween && spin_tween.is_running()):
		return
	_animate_camera_shift()
	weapon_holder.hide()
	can_spin = false
	spin_combo_progress = 0.0
	spin_combo = 1
	pre_spin_velocity = velocity
	spin_drift = Vector3(velocity.x, 0.0, velocity.z) * spin_drift_keep
	velocity = spin_drift + Vector3.UP * spin_hop
	air_spin_vel = 0.0
	hover_vel = 0.0
	spin_state = SpinState.SPINNING
	play_combo_sound()
	$SpinComboTimer.start(spin_combo_window)
	spin_combo_changed.emit(spin_combo, spin_combo_window)

func _animate_camera_shift() -> void:
	if camera_tween:
		camera_tween.kill()

func pose_spin_attack(delta:float) -> void:
	var flat:Vector3 = -global_basis.z
	flat.y = 0.0
	if flat.length_squared() < 0.01:
		flat = global_basis.y
		flat.y = 0.0
		if flat.length_squared() < 0.01:
			return
	var target:Basis = Basis.looking_at(flat.normalized(), Vector3.UP)
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(target.get_rotation_quaternion(), delta * spin_attack_upright_speed))

func animate_board_spin(delta:float) -> void:
	var spinning:bool = spin_state == SpinState.SPINNING

	var tilt:float = deg_to_rad(spin_attack_tilt_deg) if spinning else 0.0
	skateboard_mesh.rotation.x = lerp(skateboard_mesh.rotation.x, tilt, delta * spin_attack_upright_speed)

	var spin_speed:float = deg_to_rad(spin_visual_speed_deg + spin_visual_speed_per_combo * max(spin_combo - 1, 0))

	if spinning:
		spin_angle = wrapf(spin_angle + spin_speed * delta, 0.0, TAU)
	elif spin_angle > 0.0:
		spin_angle += spin_speed * delta
		if spin_angle >= TAU:
			spin_angle = 0.0

	skateboard_mesh.rotation.y = spin_angle

func process_spin_attack(delta:float, grounded:bool) -> void:
	is_grounded = false
	hover_vel = 0.0
	if grounded:
		pound_impact(true)
		return

	pose_spin_attack(delta)
	if spin_state == SpinState.SPINNING:
		var mash := Input.is_action_just_pressed("jump")
		if mash:
			mash_t = 1.0 / MASH_RATE
		elif Settings.auto_mash and Input.is_action_pressed("jump"):
			mash_t -= delta
			if mash_t <= 0.0:
				mash_t += 1.0 / MASH_RATE
				mash = true
		if mash:
			add_spin_progress()
		velocity.x = spin_drift.x
		velocity.z = spin_drift.z
		velocity.y = max(velocity.y - GRAVITY * spin_gravity_scale * delta, -spin_max_fall)
	else:
		velocity = Vector3.DOWN * (pound_speed + pound_speed_per_combo * (spin_combo - 1))

	move_and_slide()
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().y > 0.5:
			pound_impact(false)
			return

func add_spin_progress() -> void:
	if spin_combo >= spin_max_combo:
		return
	spin_combo_progress += 1.0
	if spin_combo_progress >= round(spin_presses_base + spin_presses_per_combo * (spin_combo - 1)):
		spin_combo_progress = 0.0
		spin_combo += 1
		$SpinComboTimer.start(spin_combo_window)
		play_combo_sound()
		spin_combo_changed.emit(spin_combo, spin_combo_window)
		# maxed out, no point waiting for the timer
		if spin_combo >= spin_max_combo:
			$SpinComboTimer.stop()
			spin_state = SpinState.POUNDING

	var needed:float = round(spin_presses_base + spin_presses_per_combo * (spin_combo - 1))
	spin_progress_changed.emit(1.0 if spin_combo >= spin_max_combo else spin_combo_progress / needed)

const COMBO_PITCHES:Array[float] = [1.0, 1.12, 1.26, 1.33, 1.5, 1.68, 1.89, 2.0]

func play_combo_sound() -> void:
	spin_combo_sound.pitch_scale = COMBO_PITCHES[min(spin_combo - 1, COMBO_PITCHES.size() - 1)]
	spin_combo_sound.play()

func pound_impact(snap:bool) -> void:
	if snap:
		var closest:float = INF
		for ray in rays:
			if ray.is_colliding():
				closest = min(closest, ray_height(ray))
		if closest < INF && closest > ride_height:
			move_and_collide(-global_basis.y * (closest - ride_height))

	var combo = spin_combo
	spin_state = SpinState.NONE
	
	pound_explosion_data.radius = 2 + combo * 0.75
	pound_explosion_data.duration = 0.2 + 0.1 * combo

	pound_explosion_data.spawn(get_parent(), global_position - Vector3(0,1,0), pound_damage * combo * GameManager.hard(4.0))

	$SpinComboTimer.stop()
	spin_combo = 0
	spin_combo_progress = 0.0
	spin_combo_changed.emit(0, 0.0)
	meter_bar.value = 0.0

	var keep:Vector3 = Vector3(pre_spin_velocity.x, 0.0, pre_spin_velocity.z) * pound_keep_speed
	velocity = keep + Vector3.UP * (pound_bounce + pound_bounce_per_combo * (combo - 1))
	jump_timer = maximum_air_time
	was_grounded = false
	ground_normal = Vector3.UP
	can_spin = false
	main_camera.shake(min(1.5 + combo * 0.5, 5.0), 0.2 + combo * 0.03)
	weapon_holder.show()
	ground_pounded.emit(combo)

#func land_trick() -> void:
#	var lines:PackedStringArray = []
#	var money:int = 0
#	# 30 degrees of slack so a slightly short 360 still counts
#	var spins:int = int((abs(rad_to_deg(air_spin_total)) + 30.0) / 360.0)
#	if spins > 0:
#		lines.append(str(spins * 360))
#		money += SPIN_TRICK_MONEY * spins * spins
#	if air_time >= BIG_AIR_TIME:
#		lines.append("BIG AIR %.1fs" % air_time)
#		money += int(air_time * BIG_AIR_MONEY_PER_SEC)
#	if money > 0:
#		GameManager.add_money(money)
#		player_ui.show_trick("\n".join(lines), money)

func determine_hypercombo() -> void:
	if meter_bar.value >= 100.0:
		start_spin_trick()
	else:
		pass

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
	if spin_state == SpinState.SPINNING:
		spin_state = SpinState.POUNDING

func animate_max_ammo() -> void:
	player_ui.animate_scale(player_ui.ammo.max_ammo, 0.2, 0.4, true, Color.GOLD)

func get_player_vision_cone_point(
	min_range: float, 
	min_lateral_range: float,
	max_range: float,
	max_lateral_range: float
	) -> Vector3:
	
	var random_dir_vector := 0
	if randi_range(1, 2) % 2 == 0:
		random_dir_vector = -1
	else:
		random_dir_vector = 1
	
	var cam_basis := -main_camera.global_basis.z
	cam_basis.y = 0.0
	cam_basis = cam_basis.normalized()
	
	var min_cone_z := main_camera.global_position + (cam_basis * (min_range + 2.0))
	var min_cone_x := random_dir_vector * min_lateral_range * main_camera.global_basis.x
	
	var max_cone_z := main_camera.global_position + (cam_basis * (max_range + 2.0))
	var max_cone_x := random_dir_vector * max_lateral_range * main_camera.global_basis.x
	
	var actual_distance := (max_cone_z + max_cone_x) - (min_cone_z + min_cone_x)
	var random_distance := actual_distance * randf_range(0.0, 1.0)
	
	return (min_cone_z + random_distance)
