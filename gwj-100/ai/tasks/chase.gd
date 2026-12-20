extends LimboState

const RING := 9.0
const SPREAD := deg_to_rad(50.0)
const PERSONAL := 3.5

@onready var path_update_delay: Timer = $"../../Path Update Delay"

func _enter() -> void:
	agent.anim_player.play("running", 0.5)

func _update(_delta: float) -> void:
	if agent.player_in_range:
		agent.switch_to(self, agent.attack)
		return
	
	if agent.wall_checker.is_colliding() or agent.wall_checker_2.is_colliding():
		agent.switch_to(self, agent.climb)
		return
	
	var next_position: Vector3 = agent.nav_agent.get_next_path_position()
	var direction: Vector3 = agent.global_position.direction_to(next_position)
	direction.y = 0.0
	agent.target.y = agent.global_position.y
	
	for e in agent.get_parent().get_children():
		if e == agent or not e is CharacterBody3D or e.current_health <= 0.0:
			continue
		var away: Vector3 = agent.global_position - e.global_position
		away.y = 0.0
		var dist := away.length()
		if dist > 0.01 and dist < PERSONAL:
			direction += away.normalized() * (1.0 - dist / PERSONAL)
	direction = direction.normalized()
	
	if direction:
		agent.velocity.x = direction.x * agent.enemy_speed
		agent.velocity.z = direction.z * agent.enemy_speed
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0, agent.enemy_speed)
		agent.velocity.z = move_toward(agent.velocity.z, 0, agent.enemy_speed)

func _on_path_update_delay_timeout() -> void:
	var p: Vector3 = agent.player.global_position
	var angle := atan2(agent.global_position.x - p.x, agent.global_position.z - p.z)
	var push := 0.0
	for e in agent.get_parent().get_children():
		if e == agent or not e is CharacterBody3D or e.current_health <= 0.0:
			continue
		var gap := angle_difference(atan2(e.global_position.x - p.x, e.global_position.z - p.z), angle)
		if absf(gap) < SPREAD:
			var side := signf(gap)
			if side == 0.0:
				side = 1.0 if randf() < 0.5 else -1.0
			push += (SPREAD - absf(gap)) * side
	angle += clampf(push, -SPREAD, SPREAD)
	var spot := p + Vector3(sin(angle), 0.0, cos(angle)) * RING
	agent.nav_agent.target_position = NavigationServer3D.map_get_closest_point(agent.nav_agent.get_navigation_map(), spot)
