class_name Goal extends Node3D

enum Destination { SHOP, TITLE, LEVEL_1, MOTUS_CITY }
@export var destination := Destination.SHOP
@export var in_shop := false

@onready var portal: MeshInstance3D = $Portal
@onready var disabled_portal: MeshInstance3D = $"Disabled Portal"
@onready var end_marker: Node3D = $"End Marker"
@onready var end_area: Area3D = $"End Area"
@onready var hint_label: Label3D = $"Hint Label"

const SCENES := {
	Destination.SHOP: preload("uid://c7lhygkoai1ih"),
	Destination.TITLE: preload("uid://bkj2d523r3wva"),
	Destination.LEVEL_1: preload("uid://bphoe6pcd33mq"),
	Destination.MOTUS_CITY: preload("uid://c7e3bh86jb21d"),
}

var activated := false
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
		get_tree().change_scene_to_packed(SCENES[get_target()])

func get_target() -> Destination:
	if destination == Destination.TITLE:
		return Destination.TITLE
	return next_destination if in_shop else Destination.SHOP

func _display_end_goal() -> void:
	SoundBus.portal.play()
	disabled_portal.hide()
	portal.show()
	end_marker.show()
	hint_label.show()
	end_area.monitoring = true

func _on_end_area_body_entered(body: Node3D) -> void:
	if body is Player and not activated:
		go_in(body)

func go_in(p: Player) -> void:
	activated = true
	if not in_shop:
		GameManager.round_won()
	p.refill()
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hint_label.hide()
	
	var cam := p.main_camera
	var xf := cam.global_transform
	cam.top_level = true
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.global_transform = xf
	
	var middle := to_global(Vector3(0.0, 1.4, -0.45))
	var front := to_global(Vector3(0.0, 1.4, 6.0))
	var door := to_global(Vector3(0.0, 0.0, 0.2))
	door.y = p.global_position.y
	
	var speed := maxf(p.velocity.length(), 8.0)
	var roll_time := clampf(p.global_position.distance_to(door) / speed, 0.4, 1.5)
	var sink_time := clampf(4.0 / speed, 0.2, 0.5)
	
	var pan := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	pan.tween_property(cam, "global_transform", Transform3D(Basis(), front).looking_at(middle), 0.6)
	
	var roll := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	roll.tween_property(p, "quaternion", global_basis.get_rotation_quaternion(), 0.3)
	roll.tween_property(p, "global_position", door, roll_time).set_trans(Tween.TRANS_LINEAR)
	await roll.finished
	if pan.is_running():
		await pan.finished
	
	var sink := create_tween().set_parallel().set_ease(Tween.EASE_IN)
	sink.tween_property(p, "global_position", middle, sink_time).set_trans(Tween.TRANS_QUAD)
	sink.tween_property(p, "scale", Vector3.ONE * 0.05, sink_time).set_trans(Tween.TRANS_CUBIC)
	for mesh in p.find_children("*", "GeometryInstance3D", true, false):
		sink.tween_property(mesh, "transparency", 1.0, sink_time).set_trans(Tween.TRANS_QUAD)
	await sink.finished
	
	p.hide()
	await get_tree().create_timer(0.6).timeout
	
	await Transition.play_transition_change_to_scene()
	SoundBus.stop_all_music()
	get_tree().change_scene_to_file(SCENES[next_destination if in_shop else Destination.SHOP])
