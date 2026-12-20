extends Resource
class_name ExplosionData

@export var hit_self := false
@export_flags_3d_physics var hit_mask: int = 1

@export var damage_bullet_ratio := 0.1
@export var duration := 0.3
@export var radius := 3.0
@export var color:Color

var damage := 1.0

@export var explosion_scene:PackedScene = preload("uid://baohiquro01fy")


func spawn(parent: Node, pos: Vector3, bd:float) -> void:
	damage = bd * damage_bullet_ratio
	if explosion_scene == null:
		return
	var node:Base_Explosion = explosion_scene.instantiate()
	node.radius = radius
	node.duration = duration
	node.damage = damage
	if color:
		
		node.set_color(color)
	node.position = parent.to_local(pos) if parent is Node3D else pos
	parent.add_child(node)
	node.reset_physics_interpolation()

	node.damage_area.collision_mask = hit_mask
