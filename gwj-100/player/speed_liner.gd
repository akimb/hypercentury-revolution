extends ColorRect

var player : Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	player.current_velocity.connect(apply_effect)
	
func apply_effect(value:float) -> void:
	var speed := clampf(value / player.top_speed, 0.0, 1.0)
	material.set_shader_parameter('effect_power', speed)
