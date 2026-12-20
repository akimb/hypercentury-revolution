class_name SettingsMenu extends Control

signal closed

func _ready() -> void:
	var sliders := [
		[%MouseSensitivity, %MouseSensitivityValue, "sens", "%.2fx"],
		[%FOV, %FOVValue, "fov", "%d"],
		[%MasterVolume, %MasterVolumeValue, "master_vol", "%d%%"],
		[%MusicVolume, %MusicVolumeValue, "music_vol", "%d%%"],
		[%SFXVolume, %SFXVolumeValue, "sfx_vol", "%d%%"],
	]
	for sl in sliders:
		var slider: Range = sl[0]
		var lbl: Label = sl[1]
		slider.value = Settings.get(sl[2])
		lbl.text = sl[3] % slider.value
		slider.value_changed.connect(func(v: float) -> void:
			Settings.set(sl[2], v)
			lbl.text = sl[3] % v)

	for tg in [[%AutoMash, "auto_mash"], [%CameraNeverFollows, "no_cam_follow"], [%NoSpeedFOV, "no_speed_fov"]]:
		tg[0].button_pressed = Settings.get(tg[1])
		tg[0].toggled.connect(func(on: bool) -> void: Settings.set(tg[1], on))

	%Back.pressed.connect(close)
	%MouseSensitivity.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	Settings.save()
	SoundBus.close_button.play()
	closed.emit()
	queue_free()
