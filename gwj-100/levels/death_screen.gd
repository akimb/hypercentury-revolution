extends Node3D

@onready var marker_3d: Marker3D = $Marker3D
@onready var camera_3d: Camera3D = $Camera3D

const GAME_SCREEN = "uid://bkj2d523r3wva"

func _ready() -> void:
	GameManager.reset_difficulty()
	camera_3d.global_position = marker_3d.global_position
	camera_3d.current = true
	await Transition.play_transition_change_from_scene()


func _on_try_again_pressed() -> void:
	await Transition.play_transition_change_to_scene()
	get_tree().change_scene_to_file(GAME_SCREEN)


func _on_quit_pressed() -> void:
	get_tree().quit()
