extends LimboState

func _enter() -> void:
	#print("PREVIOUS STATE: ", agent.previous_state)
	#print("IN STATE: HURT")
	## TODO Play hurt animation
	pass

func _update(_delta: float) -> void:
	if not agent.anim_player.is_playing():
		agent.switch_to(self, agent.previous_state)
