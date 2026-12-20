class_name LevelHandler extends Node3D

@export var song_name : String = ""
@export var gate_body : Node3D
@onready var timer: Timer = $Timer

var current_song : AudioStreamPlayer

func _ready() -> void:
	SoundBus.play_song(song_name)
	var env: Environment = $WorldEnvironment.environment
	env.sky = env.sky.duplicate()

func _activate_win_condition() -> void:
	pass

func _on_timer_timeout() -> void:
	_activate_win_condition()
