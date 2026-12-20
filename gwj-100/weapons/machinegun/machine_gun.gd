class_name MachineGun extends WeaponBase

func _ready() -> void:
	super()

func _animate_shooting() -> void:
	super()
	
	SoundBus.machine_gun.play()
	var tween := get_tree().create_tween()
	tween.tween_property(weapon_mesh, "position:z", 0.1, 0.05)
	tween.tween_property(weapon_mesh, "position:z", 0.0, 0.05)

func _animate_reload() -> void:
	SoundBus.shotgun_reload.play()
	await SoundBus.shotgun_reload.finished
	var tween := create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 720.0, 0.2).from(0.0)
	SoundBus.twirl.pitch_scale = 0.8
	SoundBus.twirl.play()
	await tween.finished
