extends Node

@onready var sfx: Node = $SFX
@onready var music: Node = $Music
@onready var ui_sfx: Node = $"UI SFX"
@onready var misc: Node = $Misc


#region SFX
@onready var twirl: AudioStreamPlayer = $"SFX/Twirl"
@onready var explosion: AudioStreamPlayer = $SFX/Explosion
@onready var charge_ready: AudioStreamPlayer = $"SFX/Charge Ready"

@onready var pistol: AudioStreamPlayer = $SFX/Pistol
@onready var pistol_reload: AudioStreamPlayer = $"SFX/Pistol Reload"

@onready var shotgun: AudioStreamPlayer = $SFX/Shotgun
@onready var shotgun_reload: AudioStreamPlayer = $"SFX/Shotgun Reload"

@onready var rpg: AudioStreamPlayer = $SFX/RPG
@onready var laser_gun: AudioStreamPlayer = $"SFX/Laser Gun"
@onready var machine_gun: AudioStreamPlayer = $"SFX/Machine Gun"
@onready var pickup: AudioStreamPlayer = $SFX/Pickup

@onready var power_punch: AudioStreamPlayer = $"SFX/Power Punch"
@onready var on_hit_sound: AudioStreamPlayer = $"SFX/Robot Clank"
@onready var portal: AudioStreamPlayer = $SFX/Portal
@onready var kaching: AudioStreamPlayer = $SFX/Kaching
@onready var slowdown: AudioStreamPlayer = $SFX/Slowdown
@onready var speedup: AudioStreamPlayer = $SFX/Speedup

#endregion

#region Music
@onready var lawsons: AudioStreamPlayer = $Music/Lawsons
@onready var digboy_: AudioStreamPlayer = $"Music/Digboy!"
@onready var go_go_go: AudioStreamPlayer = $Music/GoGoGo
@onready var skating_at_the_mall: AudioStreamPlayer = $Music/SkatingAtTheMall
@onready var jettisoned_set_radium_futuristic: AudioStreamPlayer = $Music/JettisonedSetRadiumFuturistic
@onready var robot_gyration: AudioStreamPlayer = $Music/RobotGyration
@onready var through_the_hyperspace: AudioStreamPlayer = $Music/ThroughTheHyperspace
@onready var hit_it_: AudioStreamPlayer = $"Music/HitIt!"

#endregion

#region UI SFX
@onready var accept_button: AudioStreamPlayer = $"UI SFX/Accept Button"
@onready var focus_button: AudioStreamPlayer = $"UI SFX/Focus Button"
@onready var clicking: AudioStreamPlayer = $"UI SFX/Clicking"
@onready var close_button: AudioStreamPlayer = $"UI SFX/Close Button"

#region Misc

#endregion

var current_song : AudioStreamPlayer
var _fade_tween : Tween

func stop_all_music() -> void:
	for sound in music.get_children():
		if sound is AudioStreamPlayer:
			sound.stop()

func play_song(song_id: String, fade_in := 0.0) -> void:
	var song_player := get(song_id) as AudioStreamPlayer
	if song_player == null:
		push_warning("SoundBus has no song called '%s'" % song_id)
		return

	if _fade_tween:
		_fade_tween.kill()

	if current_song and current_song != song_player:
		current_song.stop()

	current_song = song_player
	song_player.volume_db = -80.0 if fade_in > 0.0 else 0.0
	song_player.play()

	if fade_in > 0.0:
		_fade_tween = create_tween()
		_fade_tween.tween_property(song_player, "volume_db", 0.0, fade_in)

func fade_out_song(duration := 1.0) -> void:
	if current_song == null:
		return

	if _fade_tween:
		_fade_tween.kill()

	var song_player := current_song
	current_song = null

	_fade_tween = create_tween()
	_fade_tween.tween_property(song_player, "volume_db", -80.0, duration)
	await _fade_tween.finished
	song_player.stop()
	song_player.volume_db = 0.0

func play_once(stream: AudioStream, pos: Vector3, db := 0.0) -> void:
	if GameManager.warming:
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = stream
	s.volume_db = db
	s.bus = &"SFX"
	add_child(s)
	s.global_position = pos
	s.finished.connect(s.queue_free)
	s.play()
