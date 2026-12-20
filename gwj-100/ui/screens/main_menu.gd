extends Control

@onready var button_container: Control = $"Button Container"
@onready var play_button: Button = $"Button Container/Play"
@onready var settings: Button = $"Button Container/Settings"
@onready var tutorial: Button = $"Button Container/Tutorial"
@onready var credits: Button = $"Button Container/Credits"
@onready var exit: Button = $"Button Container/Exit"
@onready var animation_player: AnimationPlayer = $"../character/AnimationPlayer"

#const NEXT_LEVEL := "uid://c7e3bh86jb21d"
const NEXT_LEVEL = "uid://bphoe6pcd33mq"

func _ready() -> void:
	play_button.grab_focus()

func _play_main_game() -> void:
	GameManager.reset_difficulty()
	if  animation_player.current_animation != "idle-thumbs-up":
		animation_player.play("idle-thumbs-up")
		await animation_player.animation_finished
		SoundBus.jettisoned_set_radium_futuristic.stop()
		await Transition.play_transition_change_to_scene()
		get_tree().change_scene_to_file(NEXT_LEVEL)
