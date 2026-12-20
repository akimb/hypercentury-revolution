class_name MainMenuScreen extends Control

const SETTINGS_MENU := preload("res://ui/screens/settings_menu.tscn")
const TUTORIAL = "uid://bcqr116wbl4mj"

@onready var title_screen: Control = $"Title Screen"
@onready var main_menu: Control = $"Main Menu"
@onready var exit_menu: Control = $"Exit Menu"
@onready var credits_menu: Control = $"Credits Menu"
@onready var character_select_menu: Control = $"Character Select Menu"
@onready var level_select_menu: Control = $"Level Select Menu"

var current_screen : Control
var previous_screen : Control

func _ready() -> void:
	GameManager.new_run()
	SoundBus.stop_all_music()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SoundBus.jettisoned_set_radium_futuristic.play()
	
	for child in get_children():
		if child is Control:
			child.hide()
	
	current_screen = title_screen
	current_screen.show()
	Transition.play_transition_change_from_scene()

func _input(_event: InputEvent) -> void:
	if Input.is_anything_pressed() and current_screen == title_screen:
		swap_screens(main_menu)


func swap_screens(next_screen: Control) -> void:
	current_screen.hide()
	next_screen.show()
	
	previous_screen = current_screen
	current_screen = next_screen


func _on_play_pressed() -> void:
	GameManager.new_run()
	await Transition.play_transition_change_to_scene()
	if not GameManager.played_tutorial:
		get_tree().change_scene_to_file(TUTORIAL)
		return
	main_menu._play_main_game()


func _on_settings_pressed() -> void:
	var s := SETTINGS_MENU.instantiate() as SettingsMenu
	add_child(s)
	var prev := current_screen
	prev.hide()
	s.closed.connect(func() -> void:
		prev.show()
		if prev == main_menu:
			main_menu.settings.grab_focus())


func _on_tutorial_pressed() -> void:
	get_tree().change_scene_to_file(TUTORIAL)


func _on_credits_pressed() -> void:
	swap_screens(credits_menu)


func _on_exit_pressed() -> void:
	swap_screens(exit_menu)
