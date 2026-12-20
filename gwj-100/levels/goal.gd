class_name Goal extends Node3D

@onready var portal: MeshInstance3D = $Portal
@onready var disabled_portal: MeshInstance3D = $"Disabled Portal"
@onready var end_marker: Node3D = $"End Marker"
@onready var end_area: Area3D = $"End Area"
@onready var hint_label: Label3D = $"Hint Label"

const SHOP = preload("uid://c7lhygkoai1ih")

var hold_time := 1.0
var hold_progress := 0.0
var player_inside := false
var activated := false

func _ready() -> void:
	portal.hide()
	disabled_portal.show()
	end_marker.hide()
	hint_label.hide()
	end_area.monitoring = false

func _process(_delta: float) -> void:
	if player_inside and not activated and Input.is_action_just_pressed("interact"):
		activated = true
		GameManager.round_won()
		await Transition.play_transition_change_to_scene()
		get_tree().change_scene_to_packed(SHOP)

func _display_end_goal() -> void:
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
