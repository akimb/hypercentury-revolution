class_name Pistol extends WeaponBase

var ammo_on_hit := 0
var exploding_bullets := 0
const PISTOL_EXPLODING_BULLET = preload("uid://bb7odjd8a0ha4")




func _ready() -> void:
	super()

func _animate_shooting() -> void:
	super()
	
	SoundBus.pistol.play()
	var tween := get_tree().create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 45.0, 0.05)
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 0.0, 0.05)

func _animate_reload() -> void:
	SoundBus.pistol_reload.play()
	await SoundBus.pistol_reload.finished
	var tween := create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 720.0, 0.2).from(0.0)
	SoundBus.twirl.pitch_scale = 1.0
	SoundBus.twirl.play()
	await tween.finished

func on_gun_modified():
	if exploding_bullets >= 1:
		projectile_weapon = true
		
		pass
		

func on_hit_enemy(enemy: BaseEnemy, hits: int = 1) -> void:
	super(enemy, hits)
	current_ammo += ammo_on_hit
	
