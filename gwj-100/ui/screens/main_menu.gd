extends Control

@onready var button_container: Control = $"Button Container"
@onready var play_button: Button = $"Button Container/Play"
@onready var settings: Button = $"Button Container/Settings"
@onready var tutorial: Button = $"Button Container/Tutorial"
@onready var credits: Button = $"Button Container/Credits"
@onready var exit: Button = $"Button Container/Exit"

const NEXT_LEVEL := preload("uid://bphoe6pcd33mq")

func _ready() -> void:
	play_button.grab_focus()



func _on_play_pressed() -> void:
	get_tree().change_scene_to_packed(NEXT_LEVEL)
