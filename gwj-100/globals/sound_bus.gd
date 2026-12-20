extends Node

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
@onready var pickup: AudioStreamPlayer = $SFX/Pickup

@onready var power_punch: AudioStreamPlayer = $"SFX/Power Punch"
@onready var on_hit_sound: AudioStreamPlayer = $"SFX/Robot Clank"

#endregion

#region Music
@onready var lawsons: AudioStreamPlayer = $Music/Lawsons
@onready var digboy_: AudioStreamPlayer = $"Music/Digboy!"
@onready var go_go_go: AudioStreamPlayer = $Music/GoGoGo
@onready var skating_at_the_mall: AudioStreamPlayer = $Music/SkatingAtTheMall
@onready var jettisoned_set_radium_futuristic: AudioStreamPlayer = $Music/JettisonedSetRadiumFuturistic

#endregion

#region UI SFX
@onready var accept_button: AudioStreamPlayer = $"UI SFX/Accept Button"
@onready var focus_button: AudioStreamPlayer = $"UI SFX/Focus Button"
@onready var clicking: AudioStreamPlayer = $"UI SFX/Clicking"
@onready var close_button: AudioStreamPlayer = $"UI SFX/Close Button"

#region Misc

#endregion

var current_song : AudioStreamPlayer

func play_song(song_id: String) -> void:
	var song_player := get(song_id) as AudioStreamPlayer
	if song_player == null:
		push_error("SoundBus has no song called '%s'" % song_id)
		return
	
	if current_song and current_song != song_player:
		current_song.stop()
	
	current_song = song_player
	song_player.play()
