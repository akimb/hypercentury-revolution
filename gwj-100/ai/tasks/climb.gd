extends LimboState

@export var rise_speed := 1.0
@export var extra_rise_time := 0.5
@export var cross_time := 0.7

var _clear_time := 0.0

func _enter() -> void:
	_clear_time = 0.0
	agent.scaling_wall = true

func _exit() -> void:
	agent.scaling_wall = false

func _update(delta: float) -> void:
	agent.wall_checker.force_raycast_update()
	agent.wall_checker_2.force_raycast_update()
	agent.top_checker.force_raycast_update()
	if agent.wall_checker.is_colliding() or agent.wall_checker_2.is_colliding():
		_clear_time = 0.0
	else:
		_clear_time += delta
	
	if agent.top_checker.is_colliding():
		agent.switch_to(self, agent.chase)
	
	if _clear_time < extra_rise_time:
		agent.velocity = Vector3.UP * agent.enemy_speed * rise_speed
	elif _clear_time < extra_rise_time + cross_time:
		agent.velocity = agent.global_basis.z * agent.enemy_speed
	else:
		agent.switch_to(self, agent.chase)
