class_name LaserGun extends WeaponBase

@export var min_cooldown := 0.2
@export var cooldown_step := 0.05
@export var damage_growth := 1.3
@export var max_meter_multiplier := 5.0
@export var max_damage_multiplier := 3.0

var current_cooldown := 0.0
var base_dmg := 0.0
var base_meter_fill := 0.0
var damage_multiplier := 1.0
var meter_multiplier := 0.2

var extra_ammo_laser := 0
var base_cap := 0
var base_mult := 0.0

func _ready() -> void:
	super()
	_reset_ramp()

func on_gun_modified() -> void:
	super()
	if base_cap == 0:
		base_cap = max_ammo_capacity
		base_mult = max_damage_multiplier

	var old_cap := max_ammo_capacity
	max_ammo_capacity = base_cap
	max_damage_multiplier = base_mult
	if extra_ammo_laser >= 1:
		max_ammo_capacity = int(base_cap * 1.25)
		magazine_size = int(magazine_size * 1.5)
		current_ammo = magazine_size
		max_damage_multiplier = base_mult + 0.5
	ammo_capacity = maxi(ammo_capacity + max_ammo_capacity - old_cap, 0)

	base_dmg = damage
	base_meter_fill = meter_fill_value
	damage = base_dmg * damage_multiplier

func get_cooldown() -> float:
	return current_cooldown

func _animate_shooting() -> void:
	super()
	
func _play_charge_full_auto_sfx() -> void:
	if not SoundBus.laser_gun.playing:
		SoundBus.laser_gun.play()
	
func _stop_charge_full_auto_sfx() -> void:
	SoundBus.laser_gun.stop()
	_reset_ramp()
	shooting = false

func _animate_reload() -> void:
	SoundBus.shotgun_reload.play()
	await SoundBus.shotgun_reload.finished
	var tween := create_tween()
	tween.tween_property(weapon_mesh, "rotation_degrees:x", 720.0, 0.2).from(0.0)
	SoundBus.twirl.pitch_scale = 1.2
	SoundBus.twirl.play()
	await tween.finished

func shoot() -> void:
	super()
	if trigger_locked:
		return
	
	current_cooldown = maxf(current_cooldown - cooldown_step, min_cooldown)
	damage_multiplier = minf(damage_multiplier * damage_growth, max_damage_multiplier)
	meter_multiplier = minf(meter_multiplier * damage_growth, max_meter_multiplier)
	damage = base_dmg * damage_multiplier
	meter_fill_value = base_meter_fill * meter_multiplier

func _reset_ramp() -> void:
	current_cooldown = 1.0 / rate_of_fire
	damage_multiplier = 1.0
	meter_multiplier = 0.2
	damage = base_dmg
	meter_fill_value = base_meter_fill
