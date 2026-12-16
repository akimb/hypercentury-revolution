extends Resource
class_name ExplosionData

@export var hit_self = false
@export_flags_3d_physics var hit_mask: int = 1

@export var min_damage := 8.0
@export var max_damage := 14.0
@export var duration := 0.3
@export var radius = 3.0

@export var explosion_scene:PackedScene = preload("uid://baohiquro01fy")

var on_hit_damage := 0.0

func spawn(parent: Node, pos: Vector3) -> void:
	if explosion_scene == null:
		return
	var node:Base_Explosion = explosion_scene.instantiate()
	node.radius = radius
	node.duration = duration
	node.on_hit_damage = floorf(randf_range(min_damage, max_damage))
	parent.add_child(node)

	node.damage_area.collision_mask = hit_mask
	node.global_position = pos
