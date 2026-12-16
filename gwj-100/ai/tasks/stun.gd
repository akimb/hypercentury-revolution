extends LimboState

var stun_timing := 0.0

func _enter() -> void:
	print("IN STATE: STUN")
	stun_timing = agent.stun_time
	agent.velocity.x = 0.0
	agent.velocity.z = 0.0

func _update(delta: float) -> void:
	stun_timing -= delta
	
	if stun_timing <= 0.0:
		agent.switch_to(self, agent.previous_state)
		return
