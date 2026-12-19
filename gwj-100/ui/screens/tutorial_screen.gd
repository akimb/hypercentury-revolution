class_name TutorialScreen extends Control

@onready var door_1: TutorialDoor = $"../Door1"
@onready var tut_1: Control = $Tut1
@onready var tut_2: Control = $Tut2
@onready var tut_2_spawn_point: Marker3D = $"../Tut2SpawnPoint"

var step := -1
var steps: Array[Dictionary] = []
var pressed_actions := {}

func _ready() -> void:
	steps = [
		{
			"panel": tut_1,
			"check": _check_tut_1,
			"on_complete": door_1._open_door,
		},
		{
			"panel": tut_2,
			"check": _check_tut_2,
			"on_complete": Callable(),
		},
	]
	for s in steps:
		s["panel"].hide()
	_advance()

func _process(_delta: float) -> void:
	if step < 0 or step >= steps.size():
		return
	if steps[step]["check"].call():
		_advance()

func _advance() -> void:
	# Finish the current step
	if step >= 0 and step < steps.size():
		var current := steps[step]
		current["panel"].hide()
		if not current["on_complete"].is_null():
			current["on_complete"].call()

	# Start the next one
	step += 1
	if step < steps.size():
		steps[step]["panel"].show()
	else:
		print("Tutorial finished")

func _check_tut_1() -> bool:
	for action in ["forward", "backward", "left", "right"]:
		if Input.is_action_pressed(action):
			pressed_actions[action] = true
	return pressed_actions.size() >= 4

func _check_tut_2() -> bool:
	return false # replace with your real condition


func _on_tut_2_fail_body_entered(body: Node3D) -> void:
	body.global_position = tut_2_spawn_point.global_position
