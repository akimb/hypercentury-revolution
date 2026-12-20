class_name Tutorial extends Node3D

var player : Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	if not player.is_node_ready():
		await player.ready
	player.weapon_holder.clear_weapons()
	await Transition.play_transition_change_from_scene()
