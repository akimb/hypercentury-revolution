extends Control

@onready var health_bar: ProgressBar = $"Health Bar"

func _initialize_healthbar(value: float) -> void:
	health_bar.max_value = value
