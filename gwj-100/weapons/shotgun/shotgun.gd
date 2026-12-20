class_name Shotgun extends WeaponBase

var slug_upgrade:int = 0

func _ready() -> void:
	super()

func _animate_shooting() -> void:
	super()
	
	SoundBus.shotgun.play()
	var tween := get_tree().create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 45.0, 0.05)
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 0.0, 0.05)

func _animate_reload() -> void:
	
	SoundBus.shotgun_reload.play()
	await SoundBus.shotgun_reload.finished
	var tween := create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 720.0, 0.2).from(0.0)
	SoundBus.twirl.pitch_scale = 0.8
	SoundBus.twirl.play()
	await tween.finished

func on_gun_modified():
	
	if slug_upgrade > 0:
		spread_shot = false
		damage = damage * 15
	super()
	
	print("pellets: ", pellets)
	print("meter fill: ", meter_fill_value)
