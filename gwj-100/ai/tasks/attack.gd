extends LimboState

var shoot_time := 0.0

func _enter() -> void:
	print("IN STATE: ATTACK")
	agent.velocity.x = 0.0
	agent.velocity.z = 0.0
	shoot_time = agent.shooting_delay_time

func _update(delta: float) -> void:
	#if agent.player == null or not agent.attack_range.overlaps_body(agent.player):
	#	agent.switch_to(agent.chase)
	#	return

	shoot_time -= delta
	if shoot_time <= 0.0:
		shoot_time += agent.shooting_delay_time
		print("shooting")
		shoot_at_player()

func shoot_at_player() -> void:
	if not agent.enemy_projectile:
		return
	
	var b := agent.enemy_projectile.instantiate() as Node3D
	b.global_transform = agent.bullet_spawner.global_transform
	agent.get_tree().current_scene.add_child(b)
	
