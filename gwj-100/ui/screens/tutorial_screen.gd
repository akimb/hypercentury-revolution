class_name TutorialScreen extends Control

@onready var door_1: TutorialDoor = $"../Door1"
@onready var tut_1: Control = $Tut1
@onready var tut_2: Control = $Tut2
@onready var tut_3: Control = $Tut3
@onready var tut_4: Control = $Tut4
@onready var tut_5: Control = $Tut5
@onready var tut_6: Control = $Tut6

@onready var tut_2_spawn_point: Marker3D = $"../Tut2SpawnPoint"
@onready var tut_4_spawn_point: Marker3D = $"../Tut4SpawnPoint"
@onready var collision_shape_3d: CollisionShape3D = $"../Tut5Blocker/CollisionShape3D"
@onready var goal: Goal = $"../Level Geo/Goal"

const PISTOL = preload("uid://brfdsaqnwxcr7")
const LASER_GUN = preload("uid://ddypaublhn4m8")
const SHOTGUN = preload("uid://cuamw3mvaxnyl")

var step := -1
var steps: Array[Dictionary] = []
var pressed_actions := {}
var tut_2_passed := false
var tut_5_passed := false
var tut_6_passed := false
var player : Player

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	player.ground_pounded.connect(_on_ground_pounded)
	SoundBus.stop_all_music()
	SoundBus.hit_it_.play()
	steps = [
		{
			"panel": tut_1,
			"check": _check_tut_1,
			"on_complete": door_1._open_door,
		},
		{
			"panel": tut_2,
			"check": _check_tut_2,
			"on_complete": _give_player_weapon,
		},
		{
			"panel": tut_3,
			"check": _check_tut_3,
			"on_complete": _give_player_charge_weapon,
		},
		{
			"panel": tut_4,
			"check": _check_tut_4,
			"on_complete": _give_player_shotgun,
		},
		{
			"panel": tut_5,
			"check": _check_tut_5,
			"on_complete": _give_player_full_meter,
		},
		{
			"panel": tut_6,
			"check": _check_tut_6,
			"on_complete": goal._display_end_goal,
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
	return tut_2_passed

func _check_tut_3() -> bool:
	if Input.is_action_just_pressed("shoot") and tut_2_passed:
		return true
	return false

func _check_tut_4() -> bool:
	if Input.is_action_pressed("shoot") and SoundBus.laser_gun.playing:
		return true
	return false

func _check_tut_5() -> bool:
	return tut_5_passed

func _check_tut_6() -> bool:
	return tut_6_passed

func _on_ground_pounded(_combo: int) -> void:
	player.build_meter(100.0)
	if tut_6_passed:
		return
	tut_6_passed = true
	GameManager.played_tutorial = true

func _give_player_weapon() -> void:
	var pistol := PISTOL.instantiate() as WeaponBase
	player.weapon_holder.add_child(pistol)

	if not GameManager.owns(pistol.weapon_data):
		GameManager.owned.append(pistol.weapon_data)
	GameManager.weapons_changed.emit()

func _give_player_charge_weapon() -> void:
	var laser_gun := LASER_GUN.instantiate() as WeaponBase
	player.weapon_holder.add_child(laser_gun)
	player.weapon_holder.set_active_weapon(laser_gun)
	
	if not GameManager.owns(laser_gun.weapon_data):
		GameManager.owned.append(laser_gun.weapon_data)
	GameManager.weapons_changed.emit()

func _give_player_shotgun() -> void:
	var shotgun := SHOTGUN.instantiate() as WeaponBase
	player.weapon_holder.add_child(shotgun)
	player.weapon_holder.set_active_weapon(shotgun)
	
	if not GameManager.owns(shotgun.weapon_data):
		GameManager.owned.append(shotgun.weapon_data)
	GameManager.weapons_changed.emit()
	
	collision_shape_3d.disabled = true

func _give_player_full_meter() -> void:
	collision_shape_3d.disabled = false
	player.build_meter(100.0)

func _on_tut_2_fail_body_entered(body: Node3D) -> void:
	if body is Player:
		body.global_position = tut_2_spawn_point.global_position


func _on_tut_2_succeed_body_entered(body: Node3D) -> void:
	if body is Player:
		tut_2_passed = true


func _on_tut_4_guard_body_entered(body: Node3D) -> void:
	if body is Player:
		player.global_position = tut_4_spawn_point.global_position


func _on_tut_5_check_body_entered(body: Node3D) -> void:
	if body is Player:
		tut_5_passed = true
