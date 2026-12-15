extends LimboState

func _enter() -> void:
	print("IN STATE: CHASE")

func _update(_delta: float) -> void:
	var player := agent.get_tree().get_first_node_in_group("player") as Node3D
	
	if player == null:
		return

	if agent.wall_checker.is_colliding():
		agent.switch_to(agent.climb)
		return
	
	agent.nav_agent.target_position = player.global_position
	
	var next_position: Vector3 = agent.nav_agent.get_next_path_position()
	var direction: Vector3 = agent.global_position.direction_to(next_position)

	if direction:
		agent.velocity.x = direction.x * agent.enemy_speed
		agent.velocity.z = direction.z * agent.enemy_speed
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0, agent.enemy_speed)
		agent.velocity.z = move_toward(agent.velocity.z, 0, agent.enemy_speed)
	
#func _on_attack_range_body_entered(body: Node3D) -> void:
#	if body is Player:
#		agent.switch_to(agent.attack)
