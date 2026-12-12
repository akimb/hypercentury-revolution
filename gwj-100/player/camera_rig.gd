extends Node3D

@export var target: CharacterBody3D
@export var height := 1.2
@export var follow_speed := 10.0
@export var turn_speed := 4.0 
@export var mouse_sensitivity := 0.005
@export var min_pitch_deg := -30.0
@export var max_pitch_deg := 30.0
@export var shoulder_offset := 0.6
@export var swap_time := 0.5
 
@onready var spring_arm: SpringArm3D = $SpringArm3D
 
var yaw := 0.0
var pitch := 0.0
var pivot := Vector3.ZERO
var shoulder := 0.0
var left_perspective := false
var swap_tween: Tween
 
 
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	yaw = global_rotation.y
	pitch = global_rotation.x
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
	var goal := target.get_global_transform_interpolated().origin + Vector3.UP * height
	pivot = pivot.lerp(goal, 1.0 - exp(-follow_speed * delta))
 
	global_rotation = Vector3(pitch, yaw, 0.0)
	global_position = pivot + Basis(Vector3.UP, yaw) * Vector3(shoulder, 0.0, 0.0)
#func _ready():
#	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
#
#func _process(delta):
#	var t := target.get_global_transform_interpolated()
#
#	var goal := t.origin + Vector3.UP * height
#	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
#
#	var dir: Vector3 = target.velocity
#	dir.y = 0.0
#	if dir.length() > 0.5 and not target.camera_hold:
#		var goal_yaw := atan2(-dir.x, -dir.z)
#		rotation.y = lerp_angle(rotation.y, goal_yaw, 1.0 - exp(-turn_speed * delta))
