extends Node

var songs : Array[AudioStreamPlayer] = []

var current_index := -1

func _ready() -> void:
	if not SoundBus.is_node_ready():
		await SoundBus.ready
	songs = [
		SoundBus.lawsons,
		SoundBus.digboy_,
		SoundBus.go_go_go,
		SoundBus.hit_it_,
		SoundBus.robot_gyration,
		SoundBus.through_the_hyperspace
	]
	songs.shuffle()
	for song in songs:
		song.finished.connect(_play_next)
	_play_next()

func _play_next() -> void:
	current_index = (current_index + 1) % songs.size()
	songs[current_index].play()
