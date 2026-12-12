extends CharacterBody3D

@export var mouse_sensitivity := 0.005

@export var speed := 15.0
@export var jump_velocity := 5.0

@onready var camera_rotation: Node3D = $"Camera Rotation"
@onready var camera_tilt: Node3D = $"Camera Tilt"
@onready var left_alignment: Marker3D = $"Camera Rotation/Left Alignment"
@onready var right_alignment: Marker3D = $"Camera Rotation/Right Alignment"
@onready var front_ray: RayCast3D = $"Front Ray"
@onready var back_ray: RayCast3D = $"Back Ray"

var mouse_motion := Vector2.ZERO
var mouse_vis_toggle : bool = false
var left_perspective : bool = false
var swap_tween: Tween

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_tilt.reparent(right_alignment)
	camera_tilt.transform = Transform3D.IDENTITY

func _physics_process(delta: float) -> void:
	handle_camera_rotation()
	
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed / 2.0)
		velocity.z = move_toward(velocity.z, 0, speed / 2.0)

	move_and_slide()
	
#	var n := Vector3.ZERO
#	if front_ray.is_colliding():
#		n += front_ray.get_collision_normal()
#	if back_ray.is_colliding():
#		n += back_ray.get_collision_normal()
#
#	if n.is_zero_approx():
#		n = Vector3.UP
#	else:
#		n = n.normalized()
#	
#	var xform = align_with_y(global_transform, n)
#	global_transform = global_transform.interpolate_with(xform, 12.0 * delta)
#
#func align_with_y(xform, new_y):
#	xform.basis.y = new_y
#	xform.basis.x = -xform.basis.z.cross(new_y)
#	xform.basis = xform.basis.orthonormalized()
#	return xform

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			mouse_motion = -event.relative * mouse_sensitivity
	
	if event.is_action_pressed("pause"):
		mouse_vis_toggle = !mouse_vis_toggle
		
		if mouse_vis_toggle:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if event.is_action_pressed("shift_camera"):
		left_perspective = !left_perspective
		if left_perspective:
			camera_tilt.reparent(left_alignment)
			swap_camera_perspective_animation(camera_tilt)
		else:
			camera_tilt.reparent(right_alignment)
			swap_camera_perspective_animation(camera_tilt)

func swap_camera_perspective_animation(camera_node: Node3D) -> void:
	if swap_tween:
		swap_tween.kill()
	swap_tween = create_tween()
	swap_tween.tween_property(camera_node, "transform", Transform3D.IDENTITY, 0.5) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)

func handle_camera_rotation() -> void:
	rotate_y(mouse_motion.x)
	camera_rotation.rotate_x(mouse_motion.y)
	camera_rotation.rotation_degrees.x = clampf(
		camera_rotation.rotation_degrees.x, 
		-30.0, 
		30.0
	)
	mouse_motion = Vector2.ZERO
