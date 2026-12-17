extends LimboState

var free_time := 10.0

func _enter() -> void:
	agent.velocity = Vector3.ZERO
	agent.player.build_meter(agent.death_meter_value)
	agent.anim_player.play("DEATH")
	agent.set_collision_mask_value(2, false)
	agent.set_collision_layer_value(3, false)
	agent.look_at_modifier_3d.active = false

func _update(delta: float) -> void:
	
	free_time -= delta
	if free_time <= 0.0:
		agent.call_deferred("queue_free")
