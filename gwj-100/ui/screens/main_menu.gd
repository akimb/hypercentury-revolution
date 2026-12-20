extends Control

@onready var button_container: Control = $"Button Container"
@onready var play_button: Button = $"Button Container/Play"
@onready var settings: Button = $"Button Container/Settings"
@onready var tutorial: Button = $"Button Container/Tutorial"
@onready var credits: Button = $"Button Container/Credits"
@onready var exit: Button = $"Button Container/Exit"
@onready var animation_player: AnimationPlayer = $"../character/AnimationPlayer"

const NEXT_LEVEL := preload("uid://c7e3bh86jb21d")

func _ready() -> void:
	play_button.grab_focus()

func _play_main_game() -> void:
	if  animation_player.current_animation != "male_character_anims/idle-thumbs-up":
		animation_player.play("male_character_anims/idle-thumbs-up")
		await animation_player.animation_finished
		SoundBus.jettisoned_set_radium_futuristic.stop()
		await Transition.play_transition_change_to_scene()
		get_tree().change_scene_to_packed(NEXT_LEVEL)
