extends Node

#region SFX
@onready var pistol: AudioStreamPlayer = $SFX/Pistol
@onready var pistol_reload: AudioStreamPlayer = $"SFX/Pistol Reload"
@onready var pistol_twirl: AudioStreamPlayer = $"SFX/Pistol Twirl"

@onready var shotgun: AudioStreamPlayer = $SFX/Shotgun
@onready var shotgun_reload: AudioStreamPlayer = $"SFX/Shotgun Reload"
@onready var shotgun_twirl: AudioStreamPlayer = $"SFX/Shotgun Twirl"

@onready var rpg: AudioStreamPlayer = $SFX/RPG
@onready var explosion: AudioStreamPlayer = $SFX/Explosion
#endregion

#region Music
@onready var track_1: AudioStreamPlayer = $"Music/Track 1"

#endregion

#region UI SFX
@onready var accept_button: AudioStreamPlayer = $"UI SFX/Accept Button"
@onready var focus_button: AudioStreamPlayer = $"UI SFX/Focus Button"
@onready var clicking: AudioStreamPlayer = $"UI SFX/Clicking"

#region Misc

#endregion
