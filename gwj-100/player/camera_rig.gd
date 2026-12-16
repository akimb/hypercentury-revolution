extends Node3D

@export var target: CharacterBody3D
@export var height := 1.2
@export var follow_speed := 10.0
@export var turn_speed := 4.0 
@export var mouse_sensitivity := 0.005
@export var min_pitch_deg := -40.0
@export var max_pitch_deg := 30.0

@export var follow_ground_turns := true

@export var max_follow_pitch_deg := 60.0
@export var shoulder_offset := 0.6
@export var swap_time := 0.5
@onready var main_camera: Camera3D = $"SpringArm3D/Main Camera"

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var weapon_holder: Node3D = $"../Weapon Holder"

var yaw := 0.0
var pitch := 0.0
var pivot := Vector3.ZERO
var heading := 0.0
var shoulder := 0.0
var left_perspective := false
var swap_tween: Tween
var aiming := true
 
 
func _ready() -> void:
	main_camera.fov = Settings.fov
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	yaw = global_rotation.y
	pitch = global_rotation.x
	heading = target.global_rotation.y
	top_level = true # stop inheriting the board's rotation
	pivot = target.global_position + Vector3.UP * height
	shoulder = shoulder_offset
	spring_arm.add_excluded_object(target.get_rid())
 
 
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
	
		yaw -= event.relative.x * mouse_sensitivity
		
		pitch = clampf(
			pitch - event.relative.y * mouse_sensitivity,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)
 
	if event.is_action_pressed("shift_camera"):
		left_perspective = !left_perspective
		if swap_tween:
			swap_tween.kill()
		swap_tween = create_tween()
		swap_tween.tween_property(
			self, "shoulder",
			-shoulder_offset if left_perspective else shoulder_offset,
			swap_time
		).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN_OUT)
 
	if event.is_action_pressed("aim"):
		main_camera.fov = Settings.fov - 15.0
		aiming = true
		
	elif event.is_action_released("aim"):
		main_camera.fov = Settings.fov
		aiming = false

func _process(delta: float) -> void:

		
	
	var t := target.get_global_transform_interpolated()
	var goal := t.origin + Vector3.UP * height
	pivot = pivot.lerp(goal, 1.0 - exp(-follow_speed * delta))
 	

	var forward := -t.basis.z
	var flat_len := Vector2(forward.x, forward.z).length()
	if flat_len > 0.2:
		var new_heading := atan2(-forward.x, -forward.z)
		var turned := wrapf(new_heading - heading, -PI, PI)
		heading = new_heading
		if follow_ground_turns \
				and target.is_grounded \
				and not target.skidding \
				and flat_len > cos(deg_to_rad(max_follow_pitch_deg)) \
				and !aiming:
			yaw += turned
	yaw = wrapf(yaw, -PI, PI)

	global_rotation = Vector3(pitch, yaw, 0.0)
	global_position = pivot + Basis(Vector3.UP, yaw) * Vector3(shoulder, 0.0, 0.0)
	
	#weapon_holder.global_rotation = Vector3(pitch, yaw, 0.0)
	var aim := target.global_basis.inverse() * -global_basis.z
	var local_yaw := atan2(-aim.x, -aim.z)
	var local_pitch := asin(clampf(aim.y, -1.0, 1.0))
	var roll: float = target.lean * deg_to_rad(target.visual_lean_deg)

	weapon_holder.rotation = Vector3(local_pitch, local_yaw, roll)
