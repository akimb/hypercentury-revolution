class_name Projectile extends RigidBody3D

@export var initial_velocity := Vector3.ZERO
@export var projectile_lifetime := 2.0

@onready var lifetimer: Timer = $Lifetime
@onready var hitbox: Area3D = $Hitbox

@export var spawn_on_hit: PackedScene
@export var spawn_on_timeout: PackedScene

@export var explosion_on_hit:ExplosionData

@export var min_damage := 8.0
@export var max_damage := 14.0

@onready var collision_shape_3d: CollisionShape3D = $Hitbox/CollisionShape3D

var on_hit_damage := 0.0
var entities : Node3D
var shooter:Node3D

func _ready() -> void:
	if shooter is WeaponBase:
		shooter = shooter.player
		print("shooter: ", shooter)
		
	linear_velocity = global_basis * initial_velocity
	
	if projectile_lifetime > 0.0:
		lifetimer.start(projectile_lifetime)

func on_object_hit(body:Node):

	if body.has_method("calculate_damage"):
		on_hit_damage = floorf(randf_range(min_damage, max_damage))
		body.calculate_damage(on_hit_damage)
	if spawn_on_hit != null:
		var n_on_hit = spawn_on_hit.instantiate()
		get_parent().add_child(n_on_hit)
		n_on_hit.global_position = self.global_position
	if explosion_on_hit != null:
		explosion_on_hit.spawn(get_parent(), self.global_position)
		
	queue_free()
	collision_shape_3d.disabled = true
	pass

func _on_body_entered(body: Node) -> void:

	on_object_hit(body)

func _on_hitbox_area_entered(area: Area3D) -> void:

	on_object_hit(area.owner)
	pass # Replace with function body.

func _on_lifetime_timeout() -> void:
	if spawn_on_timeout != null:
		var n_on_timeout = spawn_on_timeout.instantiate()
		n_on_timeout.global_position = self.global_position
		get_parent().add_child(n_on_timeout)
	call_deferred("queue_free")
