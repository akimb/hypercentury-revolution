extends Node3D

func _ready() -> void:
	SoundBus.lawsons.play()

	# sky ambient goes stale after the menu's sky, so force it to rebuild
	var env: Environment = $WorldEnvironment.environment
	env.sky = env.sky.duplicate()
