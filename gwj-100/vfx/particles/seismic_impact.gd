extends Base_Explosion

@export var visual_duration := 0.7
@export var radius_overshoot := 1.15
@export var height_per_radius := 0.22
@export var ground_snap_mask := 1

@onready var visuals: Node3D = $Visuals
@onready var wave: MeshInstance3D = $Visuals/Wave
@onready var wave_inner: MeshInstance3D = $Visuals/WaveInner
@onready var ground_ring: MeshInstance3D = $Visuals/GroundRing

func _ready() -> void:
	test_visual.visible = false
	visuals.visible = false
	collision_shape_3d.shape.radius = radius
	_play_visuals.call_deferred()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check_bodies_in_explosion()

func _play_visuals() -> void:
	_snap_to_ground()
	visuals.visible = true

	var length := maxf(visual_duration, duration)
	var end_r: float = radius * radius_overshoot
	var h: float = radius * height_per_radius
	var mat: ShaderMaterial = wave.material_override
	var inner_mat: ShaderMaterial = wave_inner.material_override
	var ground_mat: StandardMaterial3D = ground_ring.material_override

	var t := create_tween().set_parallel()
	t.tween_method(_set_param.bind(mat, "radius"), 0.2, end_r, length)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_method(_set_param.bind(mat, "height"), h, h * 0.2, length)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_method(_set_param.bind(mat, "fade"), 1.0, 0.0, length)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	t.tween_method(_set_param.bind(inner_mat, "radius"), 0.1, end_r * 0.7, length * 0.7)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_method(_set_param.bind(inner_mat, "height"), h * 0.5, 0.0, length * 0.7)
	t.tween_method(_set_param.bind(inner_mat, "fade"), 1.0, 0.0, length * 0.7)

	ground_ring.scale = Vector3.ONE * 0.3
	t.tween_property(ground_ring, "scale", Vector3.ONE * end_r * 1.1, length)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ground_ring, "rotation:y", TAU * 0.35, length)
	t.tween_property(ground_mat, "albedo_color:a", 0.0, length)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	t.chain().tween_callback(queue_free)

func _set_param(value: float, mat: ShaderMaterial, param: String) -> void:
	mat.set_shader_parameter(param, value)

func _snap_to_ground() -> void:
	var from := global_position + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, ground_snap_mask)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	visuals.global_position = hit.position + hit.normal * 0.02
	visuals.global_basis = Basis(Quaternion(Vector3.UP, hit.normal))
