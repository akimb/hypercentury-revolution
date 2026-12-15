extends Button

@export var focus_push_x := 10.0
@export var focus_scale := 1.4
@export var focus_rotation := 10.0
@export var focus_z := 100
@export var anim_time := 0.12

var _base_pos : Vector2
var _base_scale : Vector2
var _base_rot : float
var _tween : Tween

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	
	_base_pos = position
	_base_scale = scale
	_base_rot = rotation_degrees
	
	pivot_offset = Vector2(0.0, size.y * 0.5)

func _gui_input(_event: InputEvent) -> void:
	if has_focus() and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("shoot")):
		SoundBus.accept_button.play()

func _on_focus_entered() -> void:
	SoundBus.focus_button.play()
	
	z_index = focus_z
	
	var mouse_over := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position())
	
	if get_parent():
		get_parent().move_child(self, -1)
	
	_kill_tween()
	
	_tween = create_tween()\
	.set_parallel()\
	.set_trans(Tween.TRANS_CUBIC)\
	.set_ease(Tween.EASE_OUT)
	
	_tween.tween_property(self, "position", _base_pos + Vector2(focus_push_x, 0.0), anim_time)
	_tween.tween_property(self, "scale", _base_scale * focus_scale, anim_time)
	_tween.tween_property(self, "rotation_degrees", _base_rot + focus_rotation, anim_time)
	
	if not mouse_over:
		_tween.tween_method(_follow_mouse, 0.0, 1.0, anim_time)

func _on_focus_exited() -> void:
	z_index = 0
	
	_kill_tween()
	
	_tween = create_tween()\
	.set_parallel()\
	.set_trans(Tween.TRANS_BOUNCE)\
	.set_ease(Tween.EASE_OUT_IN)
	
	_tween.tween_property(self, "position", _base_pos, anim_time)
	_tween.tween_property(self, "scale", _base_scale, anim_time)
	_tween.tween_property(self, "rotation_degrees", _base_rot, anim_time)

func _follow_mouse(_progress: float) -> void:
	warp_mouse(size * 0.5)

func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
