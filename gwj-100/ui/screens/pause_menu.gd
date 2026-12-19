extends CanvasLayer

const MAIN_MENU := "uid://bkj2d523r3wva"

@onready var menu: Control = $Menu
@onready var resume: Button = $Menu/Buttons/Resume

func _ready() -> void:
	menu.hide()

func _unhandled_input(event: InputEvent) -> void:
	# only in scenes with a player, so not on the main menu
	if event.is_action_pressed("pause") and get_tree().get_first_node_in_group("player"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()

func set_paused(p: bool) -> void:
	get_tree().paused = p
	menu.visible = p
	if p:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		resume.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_resume_pressed() -> void:
	set_paused(false)

func _on_settings_pressed() -> void:
	pass

func _on_main_menu_pressed() -> void:
	set_paused(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU)
