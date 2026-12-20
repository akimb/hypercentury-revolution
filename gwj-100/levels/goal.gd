class_name Goal extends Node3D

enum Destination { SHOP, LEVEL_1, MOTUS_CITY }
@export var destination := Destination.SHOP
@export var in_shop := false

@onready var portal: MeshInstance3D = $Portal
@onready var disabled_portal: MeshInstance3D = $"Disabled Portal"
@onready var end_marker: Node3D = $"End Marker"
@onready var end_area: Area3D = $"End Area"
@onready var hint_label: Label3D = $"Hint Label"

const SCENES := {
	Destination.SHOP: preload("uid://c7lhygkoai1ih"),
	Destination.LEVEL_1: preload("uid://bphoe6pcd33mq"),
	Destination.MOTUS_CITY: preload("uid://c7e3bh86jb21d"),
}

var hold_time := 1.0
var hold_progress := 0.0
var player_inside := false
var activated := false
var destination_chooser := 0
var next_destination: Destination = Destination.SHOP

func _ready() -> void:
	SoundBus.portal.stop()
	portal.hide()
	disabled_portal.show()
	end_marker.hide()
	hint_label.hide()
	end_area.monitoring = false
	
	if in_shop:
		_display_end_goal()
		var levels := Destination.values()
		levels.erase(Destination.SHOP)
		next_destination = levels.pick_random()

func _process(_delta: float) -> void:
	if player_inside and not activated and Input.is_action_just_pressed("interact"):
		activated = true
		GameManager.round_won()
		await Transition.play_transition_change_to_scene()
		SoundBus.stop_all_music()
		get_tree().change_scene_to_packed(SCENES[next_destination if in_shop else Destination.SHOP])

func _display_end_goal() -> void:
	SoundBus.portal.play()
	disabled_portal.hide()
	portal.show()
	end_marker.show()
	hint_label.show()
	end_area.monitoring = true

func _on_end_area_body_entered(body: Node3D) -> void:
	if body is Player:
		player_inside = true


func _on_end_area_body_exited(body: Node3D) -> void:
	if body is Player:
		player_inside = false
		hold_progress = 0.0
