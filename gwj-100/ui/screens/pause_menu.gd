extends CanvasLayer

const MAIN_MENU := "uid://bkj2d523r3wva"

const SETTINGS_MENU := preload("res://ui/screens/settings_menu.tscn")

@onready var menu: Control = $Menu
@onready var resume: Button = $Menu/Buttons/Resume
@onready var title: Control = $Menu/Title
@onready var buttons: Control = $Menu/Buttons
@onready var settings_button: Button = $Menu/Buttons/Settings

var was_captured := false
var paused_at := 0

func _ready() -> void:
	menu.hide()

func _process(_delta: float) -> void:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if was_captured and not captured and can_pause():
		set_paused(true)
	was_captured = captured

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and can_pause():
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and can_pause():
		set_paused(true)

func _unhandled_input(event: InputEvent) -> void:
	# only in scenes with a player, so not on the main menu
	if event.is_action_pressed("pause") and get_tree().get_first_node_in_group("player"):
		get_viewport().set_input_as_handled()
		if get_tree().paused and Time.get_ticks_msec() - paused_at < 300:
			return
		set_paused(not get_tree().paused)

func can_pause() -> bool:
	var p := get_tree().get_first_node_in_group("player")
	return p != null and not p.dead and not get_tree().paused

func set_paused(p: bool) -> void:
	get_tree().paused = p
	menu.visible = p
	if p:
		paused_at = Time.get_ticks_msec()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		resume.grab_focus()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_resume_pressed() -> void:
	set_paused(false)

func _on_settings_pressed() -> void:
	var s := SETTINGS_MENU.instantiate() as SettingsMenu
	menu.add_child(s)
	title.hide()
	buttons.hide()
	s.closed.connect(func() -> void:
		title.show()
		buttons.show()
		settings_button.grab_focus())

func _on_main_menu_pressed() -> void:
	set_paused(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU)
