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

@export_group("Landing Assist")
## How far ahead (seconds) to trace the jump arc looking for the landing spot.
@export var landing_lookahead := 1.0
## Number of ray segments used to trace the arc. More = more accurate on curves.
@export var landing_steps := 10
## Inside this many seconds before impact the board is rotated so it is fully
## aligned exactly when it touches down.
@export var land_align_time := 0.45
## Aim to be finished aligning this many seconds before contact.
@export var land_align_buffer := 0.05
## Gentle leveling speed while far from the ground (not used in vert air).
@export var air_level_speed := 1.5
## Outside of vert air, surfaces steeper than this (normal.y below it) are walls,
## not landing spots, so the assist ignores them.
@export_range(0.0, 1.0) var land_min_up_dot := 0.25
## Physics layers the landing trace can hit (layer 1 = Ground).
@export_flags_3d_physics var landing_mask := 1
## Only surfaces at least this steep (degrees, 90 = straight up) count as vert.
## Launching off one goes straight up, holds the board's orientation and drops
## you back into the pipe. Anything shallower is a normal jump.
@export_range(45.0, 90.0) var vert_angle_deg := 85.0
## The crash reset only fires if the board is tilted more than this far from the
## surface a corrector ray hits (0.5 = 60 degrees). Smaller tilts are landings.
@export_range(-1.0, 1.0) var crash_min_up_dot := 0.5
## After a vert launch, nothing corrects toward flat ground until you fall this
## far below the height you launched from.
@export var vert_release_drop := 0.1
## After a vert launch (once released), the assist only kicks in if you're
## falling onto a surface at least this flat (normal.y), i.e. you flew out of
## the pipe onto the ground.
@export_range(0.0, 1.0) var vert_exit_min_up := 0.7
@export_group("")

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
## Height at the moment we left the ground.
var launch_y := 0.0
## True while airborne after a vert launch: no correcting toward flat ground
## until we drop back below launch_y.
var vert_hold := false
var _landing_query: PhysicsRayQueryParameters3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	health_bar.value = player_max_health
	meter_bar.value = 0.0
	_landing_query = PhysicsRayQueryParameters3D.new()
	_landing_query.exclude = [get_rid()]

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
			# In vert, ignore flat surfaces (the deck behind the coping) until we
			# fall back below the height we launched from.
			if (vert_launching or _vert_holding()) and n.y > 0.5:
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
		var just_landed: bool = not was_grounded
		was_grounded = true
		var target := sum.normalized()
		last_raw_normal = target
		if target.y < cos(deg_to_rad(vert_angle_deg)):
			last_steep_normal = target
			steep_timer = 0.25
		if just_landed:
			# ground_normal still holds the surface we launched from (e.g. the
			# kicker ramp). Smoothing from that would flatten velocity against
			# the old tilt (killing forward speed) and twist the board back to
			# the ramp angle, so take the new surface straight away.
			ground_normal = target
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
		velocity -= ground_normal * velocity.dot(ground_normal)

		var g := Vector3.DOWN * GRAVITY
		velocity += (g - ground_normal * g.dot(ground_normal)) * delta
	

	
	is_grounded = grounded
	steer(delta, grounded)
	if not grounded:
		align_for_landing(delta)

	move_and_slide()
	snap_to_ground(grounded)
	
	velocity *= 1.0 - 0.1 * delta

@export_group("Air Spin")
## Top spin speed in the air, in degrees/sec. 720 = a 360 in half a second.
@export var air_spin_speed_deg := 720.0
## How fast the spin winds up while holding left/right (degrees/sec^2).
@export var air_spin_accel_deg := 2400.0
## How fast the spin slows down after letting go (degrees/sec^2).
@export var air_spin_decel_deg := 1800.0
@export_group("Skid")
## If the angle between the nose (or tail) and your travel direction is bigger
## than this, the wheels break loose and you skid instead of rolling.
@export var skid_angle_deg := 25.0
## How hard a sideways skid slows you down (m/s^2). Higher = shorter slides.
@export var skid_friction := 18.0
@export_group("")

## Current air spin speed in radians/sec (+ = left).
var air_spin_vel := 0.0
## True while the board is sliding sideways against the wheels.
var skidding := false
## True while the wheels are on a surface (read by the camera rig).
var is_grounded := false

func steer(delta: float, grounded: bool) -> void:
	var input := Input.get_axis("right", "left")
	lean = lerpf(lean, input, 1.0 - exp(-lean_speed * delta))

	if grounded:
		var forward := -global_basis.z
		var flat_vel := velocity - ground_normal * velocity.dot(ground_normal)
		var flat_speed := flat_vel.length()

		# Slip angle between the board and where we're actually going. Rolling
		# fakie (tail first) counts as rolling, not skidding.
		skidding = false
		if flat_speed > 0.5:
			var roll := absf(flat_vel.dot(forward)) / flat_speed
			skidding = rad_to_deg(acos(clampf(roll, 0.0, 1.0))) > skid_angle_deg

		# While skidding you can still pivot the board to steer out of the slide.
		var speed := flat_speed if skidding else absf(velocity.dot(forward))
		var speed_t := clampf(speed / top_speed, 0.0, 1.0)
		var turn_rate := lerpf(turn_rate_slow, turn_rate_fast, speed_t)
		var can_turn := clampf(speed / 1.5, 0.0, 1.0)
		var angle := lean * turn_rate * can_turn * delta

		var rot := Basis(ground_normal.normalized(), angle)
		global_basis = (rot * global_basis).orthonormalized()

		var side := global_basis.x
		var side_speed := velocity.dot(side)
		if skidding:
			# Wheels are sideways to the motion: the board pivots but momentum
			# keeps going, and the sideways part grinds down with heavy friction.
			velocity -= side * (side_speed - move_toward(side_speed, 0.0, skid_friction * delta))
		else:
			# Rolling: the wheels carry the velocity around the turn and grip
			# cleans up any small drift.
			velocity = rot * velocity
			side_speed = velocity.dot(side)
			velocity -= side * side_speed * (1.0 - exp(-grip * delta))
		air_spin_vel = 0.0
	else:
		skidding = false
		# Spin the board around its own up axis. Uses raw input (not the smoothed
		# lean) so it reacts instantly, and winds up for fast 360s.
		# Velocity is never touched, so spinning doesn't change where you fly.
		var target_spin := input * deg_to_rad(air_spin_speed_deg)
		var rate := deg_to_rad(air_spin_accel_deg if input != 0.0 else air_spin_decel_deg)
		air_spin_vel = move_toward(air_spin_vel, target_spin, rate * delta)
		var rot := Basis(global_basis.y.normalized(), air_spin_vel * delta)
		global_basis = (rot * global_basis).orthonormalized()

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

#region Landing assist

## Rotates the board while airborne so it lands wheels-down on whatever surface
## the jump arc will actually hit (flat ground, a ramp, or back into a half pipe).
func align_for_landing(delta: float) -> void:
	var hit := predict_landing()

	if vert_hold or vert_air:
		# Vert air: don't touch the board, it drops straight back into the pipe
		# and the board rays re-catch the wall. Only once we've fallen below the
		# launch height, and only if falling onto flat ground (flew off the end /
		# out of the pipe), line up for landing.
		if global_position.y > launch_y - vert_release_drop:
			return
		if hit.is_empty() or velocity.y > 0.0 or hit.normal.y < vert_exit_min_up:
			return
		var remaining_v := maxf(float(hit.time) - land_align_buffer, delta)
		_rotate_board_toward(hit.normal, clampf(delta / remaining_v, 0.0, 1.0))
		return

	if not hit.is_empty() and hit.normal.y < land_min_up_dot:
		hit = {} # flying into a wall, that's a crash not a landing

	if hit.is_empty():
		# Nothing below yet: slowly level out.
		_rotate_board_toward(Vector3.UP, 1.0 - exp(-air_level_speed * delta))
		return

	var time_to_impact: float = hit.time

	if time_to_impact > land_align_time:
		_rotate_board_toward(hit.normal, 1.0 - exp(-air_level_speed * delta))
		return

	# Spread the remaining rotation over the remaining air time so the board is
	# fully aligned right as it touches down.
	var remaining := maxf(time_to_impact - land_align_buffer, delta)
	_rotate_board_toward(hit.normal, clampf(delta / remaining, 0.0, 1.0))


## Traces the ballistic arc (velocity + gravity) in short ray segments and
## returns { normal, position, time } for the first surface hit, or {} if none.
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


## True while airborne from a vert launch and still above the launch height.
## While this is true, flat surfaces (the deck behind the coping) are ignored.
func _vert_holding() -> bool:
	return vert_hold and global_position.y > launch_y - vert_release_drop


## Tilts the body so its up axis moves toward target_up by `weight` (0..1).
## Only tilts: the nose keeps pointing where the player spun it, so you can
## land sideways (and skid) or fakie on purpose.
func _rotate_board_toward(target_up: Vector3, weight: float) -> void:
	if weight <= 0.0:
		return
	target_up = target_up.normalized()
	var up := global_basis.y
	var fwd := -global_basis.z

	var target_fwd := fwd - target_up * fwd.dot(target_up)

	if target_fwd.length() < 0.05:
		# Nose points straight into/out of the surface: tip over the shortest way.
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
	# In vert air the corrector rays point down the pipe and would "reset" us
	# flat at the top of the air. Wait until we drop back below launch height.
	if _vert_holding():
		return false
	
	for ray in ray_correctors:
		ray.force_raycast_update()
		if ray.is_colliding():
			# Only a crash if we're lying on our side/back relative to what the
			# ray hit. Landing a bit nose-up or nose-down (tail ray touching the
			# ground) is a landing, not a crash: let the wheel rays take it.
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

func spin_trick() -> void:
	if spin_tween and spin_tween.is_running():
		return
	
	spin_tween = create_tween()
	spin_tween.tween_property(skateboard_mesh, "rotation_degrees:y", 360.0, 0.5).from(0.0).set_trans(Tween.TRANS_CIRC).set_ease(Tween.EASE_IN_OUT)

func determine_hypercombo() -> void:
	if meter_bar.value >= 100.0:
		start_hypercombo()
	else:
		spin_trick()

func start_hypercombo() -> void:
	pass

func build_meter(meter_value: float) -> void:
	if meter_bar.value >= 100.0:
		return
	meter_bar.value += meter_value
	
func _on_head_hitter_body_entered(body: Node3D) -> void:
	if body is BaseEnemy:
		body.switch_to(body.previous_state, body.stun)
