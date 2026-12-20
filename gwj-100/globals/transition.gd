extends CanvasLayer

@export var duration := 0.6
@onready var control: Control = $Control
@onready var color_rect: ColorRect = $Control/ColorRect
@onready var mat := color_rect.material as ShaderMaterial

func _ready() -> void:
	mat.set_shader_parameter("progress", 0.0)
	#hide()

func play_transition_change_to_scene() -> void:
	control.hide()
	SoundBus.fade_out_song(0.25)
	await animate(0.0, 1.0)

func play_transition_change_from_scene() -> void:
	control.show()
	SoundBus.fade_out_song(0.25)
	control.hide()
	await animate(1.0, 0.0)

func hide_transition() -> void:
	hide()

func animate(from: float, to: float) -> void:
	var tween := create_tween()
	mat.set_shader_parameter("progress", from)
	tween.tween_property(color_rect.material, "shader_parameter/progress", to, duration)
	await tween.finished
