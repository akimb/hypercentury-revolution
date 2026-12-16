extends LimboState

var free_time := 4.0

func _enter() -> void:
	print("IN STATE: DEATH")
	agent.player.build_meter(agent.death_meter_value)
	# play death animation

func _update(delta: float) -> void:
	
	free_time -= delta
	if free_time <= 0.0:
		agent.call_deferred("queue_free")
