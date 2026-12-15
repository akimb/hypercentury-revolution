extends Node3D

@export var target: CharacterBody3D
@export var height := 1.2
@export var follow_speed := 10.0
@export var turn_speed := 4.0 
@export var mouse_sensitivity := 0.005
@export var min_pitch_deg := -40.0
@export var max_pitch_deg := 30.0
@export var min_yaw_deg := -80.0
@export var max_yaw_deg := 80.0
@export var shoulder_offset := 0.6
@export var swap_time := 0.5
 
@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var weapon_holder: Node3D = $"../Weapon Holder"

var yaw := 0.0
var pitch := 0.0
var pivot := Vector3.ZERO
var heading := 0.0
var shoulder := 0.0
var left_perspective := false
var swap_tween: Tween
 
 
func _ready() -> void:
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
 
 
func _process(delta: float) -> void:
	var t := target.get_global_transform_interpolated()
	var goal := t.origin + Vector3.UP * height
	pivot = pivot.lerp(goal, 1.0 - exp(-follow_speed * delta))
 	
	var forward := -t.basis.z
	if Vector2(forward.x, forward.z).length() > 0.2:
		heading = atan2(-forward.x, -forward.z)
	
	var offset := wrapf(yaw - heading, -PI, PI)
	offset = clampf(offset, deg_to_rad(min_yaw_deg), deg_to_rad(max_yaw_deg))
	yaw = heading + offset
	
	global_rotation = Vector3(pitch, yaw, 0.0)
	global_position = pivot + Basis(Vector3.UP, yaw) * Vector3(shoulder, 0.0, 0.0)
	
	#weapon_holder.global_rotation = Vector3(pitch, yaw, 0.0)
	var aim := target.global_basis.inverse() * -global_basis.z
	var local_yaw := atan2(-aim.x, -aim.z)
	var local_pitch := asin(clampf(aim.y, -1.0, 1.0))
	var roll: float = target.lean * deg_to_rad(target.visual_lean_deg)

	weapon_holder.rotation = Vector3(local_pitch, local_yaw, roll)
