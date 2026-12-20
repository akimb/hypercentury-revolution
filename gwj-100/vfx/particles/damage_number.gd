class_name DamageNumber extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var label_container: Node3D = $"Label Container"
@onready var label_3d: Label3D = $"Label Container/Label3D"

var tween : Tween

func set_values_and_animate(
		value : String, 
		start_pos: Vector3, 
		max_height: float, 
		spread: float = 1.0,
		tint: Color = Color.WHITE
	) -> void:

	label_3d.text = value
	label_container.global_position = start_pos
	label_container.reset_physics_interpolation()
	var anim_name := _tinted_animation(tint)
	animation_player.play(anim_name)

	var end_pos := Vector3(randf_range(-spread, spread), max_height, randf_range(-spread, spread)) + start_pos
	var tween_length := animation_player.get_animation(anim_name).length
	
	if tween:
		tween.kill()
	
	tween = create_tween()
	tween.tween_property(label_container, "global_position", end_pos, tween_length).from(start_pos)

# the animation keys modulate itself, so tinting means making a recolored copy of it (cached in the shared library)
func _tinted_animation(tint: Color) -> StringName:
	const BASE := &"Rise and Fade"
	if tint == Color.WHITE:
		return BASE
	var anim_name := StringName("%s %s" % [BASE, tint.to_html(false)])
	if animation_player.has_animation(anim_name):
		return anim_name

	var anim := animation_player.get_animation(BASE).duplicate(true) as Animation
	var channels := {"r": tint.r, "g": tint.g, "b": tint.b}
	for t in anim.get_track_count():
		var path := str(anim.track_get_path(t))
		var channel := path.get_slice(":", path.get_slice_count(":") - 1)
		# only the fill color, outline stays as is
		if anim.track_get_type(t) != Animation.TYPE_BEZIER or not path.contains(":modulate:") or not channels.has(channel):
			continue
		var mult: float = channels[channel]
		for k in anim.track_get_key_count(t):
			anim.bezier_track_set_key_value(t, k, anim.bezier_track_get_key_value(t, k) * mult)
			anim.bezier_track_set_key_in_handle(t, k, anim.bezier_track_get_key_in_handle(t, k) * Vector2(1.0, mult))
			anim.bezier_track_set_key_out_handle(t, k, anim.bezier_track_get_key_out_handle(t, k) * Vector2(1.0, mult))
	animation_player.get_animation_library(&"").add_animation(anim_name, anim)
	return anim_name

func remove() -> void:
	if tween:
		tween.kill()
	animation_player.stop()
	
	if is_inside_tree():
		get_parent().remove_child(self)
