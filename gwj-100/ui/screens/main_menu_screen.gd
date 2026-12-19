class_name MainMenuScreen extends Control

@onready var title_screen: Control = $"Title Screen"
@onready var main_menu: Control = $"Main Menu"
@onready var exit_menu: Control = $"Exit Menu"
@onready var credits_menu: Control = $"Credits Menu"
@onready var character_select_menu: Control = $"Character Select Menu"
@onready var level_select_menu: Control = $"Level Select Menu"

var current_screen : Control
var previous_screen : Control

func _ready() -> void:
	SoundBus.jettisoned_set_radium_futuristic.play()
	
	for child in get_children():
		if child is Control:
			child.hide()
	
	current_screen = title_screen
	current_screen.show()

func _input(_event: InputEvent) -> void:
	if Input.is_anything_pressed() and current_screen == title_screen:
		swap_screens(main_menu)


func swap_screens(next_screen: Control) -> void:
	current_screen.hide()
	next_screen.show()
	
	previous_screen = current_screen
	current_screen = next_screen


func _on_play_pressed() -> void:
	SoundBus.jettisoned_set_radium_futuristic.stop()
	main_menu._play_main_game()


func _on_settings_pressed() -> void:
	pass # Replace with function body.


func _on_tutorial_pressed() -> void:
	#get_tree().change_scene_to_packed()
	pass


func _on_credits_pressed() -> void:
	swap_screens(credits_menu)


func _on_exit_pressed() -> void:
	swap_screens(exit_menu)
