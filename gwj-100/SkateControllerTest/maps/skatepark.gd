extends Node3D

func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	SoundBus.lawsons.play()
