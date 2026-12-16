extends Resource
class_name ExplosionData

@export var hit_self = false
@export_flags_3d_physics var hit_mask: int = 1

@export var on_hit_damage = 10.0
@export var duration := 0.3
@export var radius = 3.0

@export var explosion_scene:PackedScene = preload("uid://baohiquro01fy")

func spawn(parent: Node, pos: Vector3) -> void:
	if explosion_scene == null:
		return
	var node:Base_Explosion = explosion_scene.instantiate()
	node.radius = radius
	node.duration = duration
	node.on_hit_damage = on_hit_damage
	parent.add_child(node)

	node.damage_area.collision_mask = hit_mask
	node.global_position = pos
