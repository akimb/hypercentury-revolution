extends Node3D
class_name Base_Explosion

@onready var collision_shape_3d: CollisionShape3D = $DamageArea/CollisionShape3D
@onready var damage_area: Area3D = $DamageArea
@onready var boom: Node3D = $Boom
@onready var fireball: MeshInstance3D = $Boom/Fireball
@onready var ring: MeshInstance3D = $Boom/Ring
@onready var sparks: CPUParticles3D = $Boom/Sparks

@export var damage_bullet_ratio := 0.1
@export var duration := 0.3
@export var radius := 3.0
@export var color := Color("#FF6A2A")

var bullet_damage := 1.0

var damage := 1.0

func _ready() -> void:
	damage = bullet_damage * damage_bullet_ratio
	collision_shape_3d.shape.radius = radius
	play_visuals()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check_bodies_in_explosion()

func play_visuals() -> void:
	var length:float = max(duration, 0.6)
	var fire_mat:ShaderMaterial = fireball.material_override
	var ring_mat:ShaderMaterial = ring.material_override
	fire_mat.set_shader_parameter("color", color)
	ring_mat.set_shader_parameter("color", color.lerp(Color.WHITE, 0.6))

	sparks.color = color.lerp(Color.WHITE, 0.3)
	sparks.initial_velocity_min = radius * 5.0
	sparks.initial_velocity_max = radius * 9.0
	sparks.restart()

	fireball.scale = Vector3.ONE * radius * 0.3
	ring.scale = Vector3.ONE * radius * 2.6

	var tween := create_tween().set_parallel()
	tween.tween_property(fireball, "scale", Vector3.ONE * radius * 0.85, length * 0.4)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# smoke floats up a bit
	tween.tween_property(fireball, "position:y", radius * 0.3, length)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(fire_mat, "shader_parameter/progress", 1.0, length).from(0.0)
	tween.tween_property(ring_mat, "shader_parameter/progress", 1.0, length * 0.5).from(0.0)
	tween.chain().tween_callback(queue_free)

func check_bodies_in_explosion() -> void:
	var bodies_hit: Array[Node] = []

	for body in damage_area.get_overlapping_bodies():

		if body.has_method("calculate_damage") && !bodies_hit.has(body):
			body.calculate_damage(damage)
			bodies_hit.append(body)

	for area in damage_area.get_overlapping_areas():

		var target := area.owner
		if target and target.has_method("calculate_damage")  && !bodies_hit.has(area.owner):
			bodies_hit.append(area.owner)
			target.calculate_damage(damage)


func set_color(c:Color) -> void:
	color = c
