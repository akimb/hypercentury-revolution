extends LimboState

const DEATH_FX := preload("res://vfx/particles/death_burst.tscn")
const PICKUP = preload("uid://ccit7omj6agry")
const ROBOT_BOOM := preload("res://sounds/sfx/explosion2.ogg")

const DROP_CHANCE := 0.25
const FREE_DELAY := 10.0
var free_time := FREE_DELAY

func _enter() -> void:
	free_time = FREE_DELAY
	agent.velocity = Vector3.ZERO
	agent.player.build_meter(agent.death_meter_value)
	GameManager.add_money(randi_range(25, 50))
	agent.anim_player.play("DEATH")
	SoundBus.play_once(ROBOT_BOOM, agent.global_position, -8.0)
	
	var fx := DEATH_FX.instantiate() as Node3D
	fx.position = agent.global_position.lerp(agent.damage_number_spawnpoint.global_position, 0.5)
	agent.get_tree().current_scene.add_child(fx)
	fx.reset_physics_interpolation()
	
	agent.set_collision_mask_value(2, false)
	agent.set_collision_layer_value(3, false)
	agent.get_node("Hitbox/CollisionShape3D").set_deferred("disabled", true)
	_try_drop_pickup()

func _try_drop_pickup() -> void:
	if randf() > DROP_CHANCE:
		return

	var pickup := PICKUP.instantiate() as Pickup
	pickup.pickup_type = Pickup.PICKUP_TYPE.values().pick_random()
	agent.get_tree().current_scene.add_child(pickup)
	pickup.global_position = agent.powerup_spawner.global_position

func _update(delta: float) -> void:
	
	free_time -= delta
	if free_time <= 0.0:
		agent.died.emit()
