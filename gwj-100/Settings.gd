extends Node

const PATH := "user://settings.cfg"
const KEYS := ["fov", "sens", "master_vol", "music_vol", "sfx_vol", "auto_mash", "no_cam_follow", "no_speed_fov"]

var fov: float = 80
var sens := 1.0
var master_vol := 100.0:
	set(v):
		master_vol = v
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Master"), v / 100.0)
var music_vol := 100.0:
	set(v):
		music_vol = v
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), v / 100.0)
var sfx_vol := 100.0:
	set(v):
		sfx_vol = v
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("SFX"), v / 100.0)
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("UI SFX"), v / 100.0)
var auto_mash := false
var no_cam_follow := false
var no_speed_fov := false

func _ready() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for k in KEYS:
		set(k, cfg.get_value("settings", k, get(k)))

func save() -> void:
	var cfg := ConfigFile.new()
	for k in KEYS:
		cfg.set_value("settings", k, get(k))
	cfg.save(PATH)
