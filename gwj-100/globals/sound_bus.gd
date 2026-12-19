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

#endregion

#region Music
@onready var lawsons: AudioStreamPlayer = $Music/Lawsons
@onready var digboy_: AudioStreamPlayer = $"Music/Digboy!"

#endregion

#region UI SFX
@onready var accept_button: AudioStreamPlayer = $"UI SFX/Accept Button"
@onready var focus_button: AudioStreamPlayer = $"UI SFX/Focus Button"
@onready var clicking: AudioStreamPlayer = $"UI SFX/Clicking"
@onready var close_button: AudioStreamPlayer = $"UI SFX/Close Button"

#region Misc

#endregion
