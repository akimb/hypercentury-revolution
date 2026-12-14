class_name Projectile extends RigidBody3D

@export var initial_velocity := Vector3.ZERO
@export var projectile_lifetime := 2.0

@onready var lifetime: Timer = $Lifetime
@onready var hitbox: Area3D = $Hitbox

var entities : Node3D

func _ready() -> void:
	linear_velocity = global_basis * initial_velocity
	lifetime.wait_time = projectile_lifetime
	#add_collision_exception_with(get_parent_node_3d())
	
	handle_projectile()

#func _process(delta: float) -> void:
#	print(hitbox.monitoring)

func handle_projectile() -> void:
	lifetime.start()
	await lifetime.timeout
	explode_projectile()

func calculate_damage() -> void:
	pass

func explode_projectile(normal = Vector3.UP, collider_obj = null) -> void:
	pass

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if state.get_contact_count() > 0:
		explode_projectile(state.get_contact_local_normal(0), state.get_contact_collider_object(0))

#func _on_body_entered(body: Node) -> void:
#	if body is StaticBody3D or body is BaseEnemy:
#		handle_death()
#
#func _on_hitbox_body_entered(body: Node3D) -> void:
#	if body.is_in_group("entity"):
#		print(body)
