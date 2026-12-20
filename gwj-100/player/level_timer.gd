extends Control

@onready var time: Label = $"Timer Countdown"

func _ready() -> void:
	var level := get_tree().get_first_node_in_group("level") as LevelHandler
	if level:
		level.time_changed.connect(_on_time_changed)
		_on_time_changed(level.level_time)

func _on_time_changed(time_left: float) -> void:
	var seconds := ceili(time_left)
	time.text = "%d:%02d" % [seconds / 60, seconds % 60]
