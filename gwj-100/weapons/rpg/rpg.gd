class_name RPG
extends WeaponBase

@export var non_lethal : bool = false

var triple_warheads := 0
var friendly_explosions := 0
var nuclear := 0

const TRI_SIZE := 0.3
const TRI_ANGLE := 4.0

var blast_mult := 1.0

func _ready() -> void:
	super()

func get_bullet_scene() -> PackedScene:
	return bullet[1] if non_lethal else bullet[0]

func on_gun_modified() -> void:
	super()
	if triple_warheads >= 1:
		magazine_size = 2
		current_ammo = min(current_ammo, 2)
		damage = damage * 0.5
	if nuclear >= 1:
		blast_mult = 2.0
		damage = damage * 1.1
	else:
		blast_mult = 1.0
		
func _spawn_projectile(offset := Vector3.ZERO, angle := 0.0) -> void:
	if triple_warheads < 1:
		super(offset, angle)
		return
	for i in 3:
		var a := PI / 2.0 + TAU * i / 3.0
		super(offset + Vector3(cos(a), sin(a), 0.0) * TRI_SIZE, TRI_ANGLE)

func _animate_shooting() -> void:
	super()
	
	SoundBus.rpg.play()
	var tween := get_tree().create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 45.0, 0.05)
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 0.0, 0.05)

func _animate_reload() -> void:
	SoundBus.shotgun_reload.play()
	await SoundBus.shotgun_reload.finished
	var tween := create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 720.0, 0.2).from(0.0)
	SoundBus.twirl.pitch_scale = 0.5
	SoundBus.twirl.play()
	await tween.finished
