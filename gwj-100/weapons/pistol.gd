class_name Pistol extends WeaponBase


func _ready() -> void:
	#ammo_capacity = int(INF)
	super()

func _animate_shooting() -> void:
	muzzle_flash.play_muzzle_flash()
	SoundBus.pistol.play()
	var tween := get_tree().create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 45.0, 0.05)
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 0.0, 0.05)

func _animate_reload() -> void:
	SoundBus.pistol_reload.play()
	await SoundBus.pistol_reload.finished
	var tween := create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 720.0, 0.2).from(0.0)
	SoundBus.pistol_twirl.play()
	await tween.finished
