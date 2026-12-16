extends LimboState

func _enter() -> void:
	print("PREVIOUS STATE: ", agent.previous_state)
	print("IN STATE: HURT")
	agent.player.build_meter(agent.hit_meter_value)
	#agent.anim_player.stop()
	#agent.anim_player.play("hurt", 0.5)
	
func _update(_delta: float) -> void:
	if not agent.anim_player.is_playing():
		agent.switch_to(self, agent.previous_state)
