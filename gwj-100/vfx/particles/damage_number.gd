class_name DamageNumber extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var label_container: Node3D = $"Label Container"
@onready var label_3d: Label3D = $"Label Container/Label3D"

var tween : Tween

func set_values_and_animate(
		value : String, 
		start_pos: Vector3, 
		max_height: float, 
		spread: float = 1.0
	) -> void:
	
	label_3d.text = value
	animation_player.play("Rise and Fade")
	
	var end_pos := Vector3(randf_range(-spread, spread), max_height, randf_range(-spread, spread)) + start_pos
	var tween_length := animation_player.get_animation("Rise and Fade").length
	
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.tween_property(label_container, "global_position", end_pos, tween_length).from(start_pos)

func remove() -> void:
	if tween:
		tween.kill()
	animation_player.stop()
	
	if is_inside_tree():
		get_parent().remove_child(self)
