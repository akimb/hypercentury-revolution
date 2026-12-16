extends LimboState

var free_time := 4.0

func _enter() -> void:
	print("IN STATE: DEATH")
	agent.player.build_meter(agent.death_meter_value)
	agent.anim_player.play("DEATH")
	agent.collision_mask.set_collision_mask_value(2, false)

func _update(delta: float) -> void:
	
	free_time -= delta
	if free_time <= 0.0:
		agent.call_deferred("queue_free")
