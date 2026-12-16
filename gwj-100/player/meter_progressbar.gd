extends Control

@onready var fire: Panel = $Fire
@onready var meter_bar: ProgressBar = $"Meter Bar"

func _ready() -> void:
	fire.hide()

func _on_meter_bar_value_changed(value: float) -> void:
	if value >= 100.0:
		fire.show()
	else:
		fire.hide()
