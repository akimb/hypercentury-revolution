class_name Projectile extends RigidBody3D

@export var initial_velocity := Vector3.ZERO
@export var projectile_lifetime := 2.0

@onready var lifetimer: Timer = $Lifetime
@onready var hitbox: Area3D = $Hitbox

@export var spawn_on_hit: PackedScene
@export var spawn_on_timeout: PackedScene

@export var on_hit_damage:float = 0.0

var entities : Node3D

func _ready() -> void:
	linear_velocity = global_basis * initial_velocity
	#lifetime.wait_time = projectile_lifetime
	
	if projectile_lifetime > 0.0:
		lifetimer.start(projectile_lifetime)

#func _process(delta: float) -> void:
#	print(hitbox.monitoring)

func on_object_hit(body:Node):
	if body.has_method("calculate_damage"):
		body.calculate_damage(on_hit_damage)
	if spawn_on_hit != null:
		var n_on_hit = spawn_on_hit.instantiate()
		get_parent().add_child(n_on_hit)
		n_on_hit.global_position = self.global_position
	queue_free()
	pass

func _on_body_entered(body: Node) -> void:
	on_object_hit(body)

#func _on_hitbox_body_entered(body: Node3D) -> void:
#	if body.is_in_group("entity"):
#		print(body)


func _on_lifetime_timeout() -> void:
	if spawn_on_timeout != null:
		var n_on_timeout = spawn_on_timeout.instantiate()
		n_on_timeout.global_position = self.global_position
		get_parent().add_child(n_on_timeout)
	queue_free()
	pass # Replace with function body.
