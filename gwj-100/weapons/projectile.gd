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

var damage:=0.0
var damage_rand_ratio:=0.0

@onready var collision_shape_3d: CollisionShape3D = $Hitbox/CollisionShape3D
@onready var shape_cast: ShapeCast3D = $ShapeCast3D
@onready var explosion_sfx: AudioStreamPlayer3D = $"Explosion SFX"

var on_hit_damage := 0.0
var entities : Node3D
var shooter:Node3D
const SMALL_BOOM := preload("res://sounds/music/enemyexp.ogg")

func _ready() -> void:
	if shooter is WeaponBase:
		if explosion_on_hit and "blast_mult" in shooter:
			explosion_on_hit.radius *= shooter.blast_mult
		if explosion_on_hit and "friendly_explosions" in shooter and shooter.friendly_explosions >= 1:
			explosion_on_hit.hit_mask &= ~shooter.player.collision_layer
			explosion_on_hit.color = Color(0.4, 1.0, 0.35)
		damage = shooter.damage
		damage_rand_ratio = shooter.damage_rand_ratio
		shooter = shooter.player
	else:
		# enemy shots don't come from a WeaponBase, so use the projectile's own range
		damage = min_damage * GameManager.hard(4.0)
		if GameManager.newbie:
			damage *= 0.5
		damage_rand_ratio = max_damage / min_damage if min_damage > 0.0 else 1.0

	if shooter:
		shape_cast.add_exception(shooter)
		add_collision_exception_with(shooter)
	linear_velocity = global_basis * initial_velocity
	
	if projectile_lifetime > 0.0:
		lifetimer.start(projectile_lifetime)

func on_object_hit(body:Node, collision_point:Vector3 = global_position, n := Vector3.ZERO) -> void:

	on_hit_damage = floorf(randf_range(damage, damage*damage_rand_ratio))
	var target: Node = body.enemy if body is EnemyHitbox else body
	if target and target.has_method("calculate_damage"):
		target.calculate_damage(on_hit_damage)
	if target is BaseEnemy:
		target.hit_fx(collision_point, n)
	if spawn_on_hit != null:
		var n_on_hit := spawn_on_hit.instantiate() as Node3D
		get_parent().add_child(n_on_hit)
		n_on_hit.global_position = collision_point
	if explosion_on_hit != null:
		explosion_on_hit.spawn(get_parent(), collision_point, on_hit_damage)
		var r := explosion_on_hit.radius
		var db := -12.0 + 12.0 * minf(r / 20.0, 1.0)
		if r <= 1.0:
			SoundBus.play_once(SMALL_BOOM, collision_point, db)
		else:
			SoundBus.play_once(SoundBus.explosion.stream, collision_point, db - 10.0)
	
	
	queue_free()
	collision_shape_3d.disabled = true
	pass

func _physics_process(delta: float) -> void:
	var to := global_position + linear_velocity * delta

	shape_cast.target_position = shape_cast.to_local(to)
	shape_cast.force_shapecast_update()

	if shape_cast.is_colliding():
		on_object_hit(shape_cast.get_collider(0), shape_cast.get_collision_point(0), shape_cast.get_collision_normal(0))

func _on_body_entered(body: Node) -> void:
	explosion_sfx.play()
	on_object_hit(body)
	pass

func _on_lifetime_timeout() -> void:
	if spawn_on_timeout != null:
		var n_on_timeout := spawn_on_timeout.instantiate() as Node3D
		n_on_timeout.global_position = self.global_position
		get_parent().add_child(n_on_timeout)
	call_deferred("queue_free")
