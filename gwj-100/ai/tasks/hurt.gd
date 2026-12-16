extends LimboState

func _enter() -> void:
	## TODO Play hurt animation
	pass

func _update(_delta: float) -> void:
	## TODO
	#if not agent.anim_player.is_playing():
	#	agent.switch_to(self, agent.previous_state)
	agent.switch_to(self, agent.previous_state)
