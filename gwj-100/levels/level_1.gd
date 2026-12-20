class_name LevelHandler extends Node3D

signal time_changed(time_left: float)

@export var song_name : String = "" # replace this later w/ the music player
@export var gate_body : Node3D
@export var level_time := 120.0

var current_song : AudioStreamPlayer
var level_timer : Timer
var last_second_left := -1
var time_up := false

func _ready() -> void:
	var env: Environment = $WorldEnvironment.environment
	env.sky = env.sky.duplicate()
	level_timer = Timer.new()
	level_timer.one_shot = true
	level_timer.timeout.connect(_on_level_timer_timeout)
	add_child(level_timer)
	
	await Transition.play_transition_change_from_scene()
	SoundBus.play_song(song_name)
	level_timer.start(level_time)

func _process(_delta: float) -> void:
	if level_timer.is_stopped():
		return
	
	GameManager.update_timer.emit(level_timer.time_left)
	var seconds_left := int(level_timer.time_left)
	
	if seconds_left != last_second_left:
		last_second_left = seconds_left

func _activate_win_condition() -> void:
	if gate_body:
		gate_body._display_end_goal()

func _on_level_timer_timeout() -> void:
	time_up = true
	GameManager.update_timer.emit(0.0)
	_activate_win_condition()
