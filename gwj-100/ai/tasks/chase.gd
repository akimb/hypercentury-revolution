extends LimboState

var min_strafe_factor := -10.0
var max_strafe_factor := 10.0

@onready var path_update_delay: Timer = $"../../Path Update Delay"

var random_strafe_vector : Vector3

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
	agent.target.y = agent.global_position.y
	if direction:
		agent.velocity.x = direction.x * agent.enemy_speed
		agent.velocity.z = direction.z * agent.enemy_speed
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0, agent.enemy_speed)
		agent.velocity.z = move_toward(agent.velocity.z, 0, agent.enemy_speed)

func _exit() -> void:
	agent.anim_player.stop()


func _on_path_update_delay_timeout() -> void:
	random_strafe_vector = Vector3(
		randf_range(min_strafe_factor, max_strafe_factor), 
		0.0, 
		randf_range(min_strafe_factor, max_strafe_factor)
	)
	agent.nav_agent.target_position = agent.player.global_position + random_strafe_vector
