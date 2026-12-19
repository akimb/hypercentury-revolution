extends Node3D
class_name Base_Explosion
@onready var test_visual: MeshInstance3D = $TestVisual

var mesh: SphereMesh
const SPEED := 3.0

@onready var collision_shape_3d: CollisionShape3D = $DamageArea/CollisionShape3D


@onready var damage_area: Area3D = $DamageArea

@export var damage_bullet_ratio := 0.1
@export var duration := 0.3
@export var radius := 3.0

var bullet_damage := 1.0

var damage := 1.0

func _ready() -> void:
	damage = bullet_damage * damage_bullet_ratio
	# own copy, otherwise every explosion shares the material and stays faded out
	test_visual.mesh = test_visual.mesh.duplicate(true)
	mesh = test_visual.mesh as SphereMesh
	mesh.radius = 1.0
	mesh.height = 2.0
	collision_shape_3d.shape.radius = radius
	var tween := create_tween().set_parallel()
	tween.tween_property($TestVisual, "scale", Vector3.ONE * radius, duration)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(mesh.material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(queue_free)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check_bodies_in_explosion()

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
