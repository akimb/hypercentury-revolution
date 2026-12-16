extends Control

@onready var fire_shader: Panel = $Panel
@onready var meter_bar: ProgressBar = $"Meter Bar"

func _ready() -> void:
	fire_shader.hide()

func _on_meter_bar_value_changed(value: float) -> void:
	if value >= 100.0:
		fire_shader.show()
	else:
		fire_shader.hide()
