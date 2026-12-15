extends Node3D
@onready var test_visual: MeshInstance3D = $TestVisual

var mesh
const SPEED = 3.0

@onready var collision_shape_3d: CollisionShape3D = $DamageArea/CollisionShape3D

@export var on_hit_damage = 10.0
@onready var damage_area: Area3D = $DamageArea

@export var duration := 0.3
@export var radius = 3.0
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mesh = test_visual.mesh
	mesh.radius = 1.0
	mesh.height = 2.0
	collision_shape_3d.shape.radius = radius
	var tween = create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector3.ONE * radius, duration)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(mesh.material, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(queue_free)
	check_bodies_in_explosion()
	pass # Replace with function body.


func check_bodies_in_explosion():
	for body in damage_area.get_overlapping_bodies():
		if body.has_method("calculate_damage"):
			body.calculate_damage(on_hit_damage)
