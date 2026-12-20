class_name WeaponBase extends Node3D

signal ammo_changed


enum WEAPON_TYPE {
	SEMI_AUTO,
	FULL_AUTO,
	CHARGE_SEMI_AUTO,
	CHARGE_FULL_AUTO,
}

var extra_ammo_machinegun:= 0
var rapid_bullets_machinegun:=0

#@export var weapon_name : String
@export var weapon_data:WeaponData
#@export_multiline("Weapon Description") var weapon_description : String
#@export_multiline("Weapon Subtext") var weapon_subtext : String

@export var weapon_mesh : Node3D
@export var muzzle_flash : Array[MuzzleFlash] = []
@export var weapon_type : WEAPON_TYPE
@export var crosshair_type : Texture2D

@export var meter_fill_value := 1.0
@export var min_damage := 8.0
@export var max_damage := 14.0

var damage:= 0.0
var damage_rand_ratio := 1.0

@export var crit_chance := 5.0
@export var knockback := 0.0
@export var weapon_range := 100.0
@export var magazine_size := 16
@export var ammo_capacity := 100:
	set(value):
		ammo_capacity = value
		ammo_changed.emit()

@export var ammo_per_shot := 1
@export var charge_time := 0.5
@export var rate_of_fire := 4.0
@export var reload_time := 1.0
@export var recoil_knockback := 0.0
@export var shake_intensity := 0.2

@export var projectile_weapon := false
@export var bullet : Array[PackedScene]
@export var infinite_ammo := false

@export_group("Spread Shot")
@export var spread_shot := false
@export var pellets := 8
## how far from the crosshair pellets can go, in degrees
@export var spread_radius := 5.0
@export_group("")

@export var tracer_color := Color(1.0, 0.85, 0.5)


@onready var tracer_scene: PackedScene = preload("uid://4ecqlg8hoytw")
@onready var cooldown_timer: Timer = $"Cooldown Timer"
@onready var projectile_spawn_point: Marker3D = $"Projectile Spawn Point"
@onready var charge_ready_particle: MeshInstance3D = $"Charge Ready Particle"

var mods

var shooting := false
var can_shoot := true
var charge := 0.0
var reloading := false
var trigger_locked := false
var spun := false
var base_meter := 0.0
var base_knock := 0.0
var base_rof := 0.0
var base_mag := 0
var player : Player
var max_ammo_capacity := 0

var base_stats: Dictionary[StringName, Variant] = {}


var current_ammo: int = magazine_size:
	set(value):
		current_ammo = value
		ammo_changed.emit()


func _spawn_tracer(to: Vector3) -> void:

	if not tracer_scene || projectile_weapon:
		return
	var t: Tracer = tracer_scene.instantiate()
	get_tree().current_scene.add_child(t) 
	t.fire(projectile_spawn_point.global_position, to, tracer_color)

func _ready() -> void:
	
	damage = min_damage
	damage_rand_ratio = max_damage/min_damage
	
	cooldown_timer.one_shot = true
	player = get_tree().get_first_node_in_group("player")
	current_ammo = magazine_size
	max_ammo_capacity = ammo_capacity
	charge_ready_particle.hide()
	
	base_meter = meter_fill_value
	base_knock = knockback
	base_rof = rate_of_fire
	base_mag = magazine_size
	GameManager.upgrades_changed.connect(apply_upgrades)
	apply_upgrades()

func _physics_process(delta: float) -> void:
	if player and player.is_spinning_attack:
		if not spun:
			spun = true
			charge = 0.0
			charge_ready_particle.hide()
			SoundBus.charge_ready.stop()
			_stop_charge_full_auto_sfx()
		shooting = false
		return
	spun = false

	if trigger_locked:
		shooting = false
		trigger_locked = Input.is_action_pressed("shoot")
	else:
		update_trigger(delta)
		
func apply_upgrades() -> void:
	meter_fill_value = base_meter
	knockback = base_knock
	rate_of_fire = base_rof
	magazine_size = base_mag
	damage = min_damage
	damage_rand_ratio = max_damage/min_damage
	var added: Dictionary[StringName, float] = {}
	var percent: Dictionary[StringName, float] = {}
	for u in weapon_data.upgrades:
		if u.stat not in self:
			continue
		if u.percent:
			percent[u.stat] = percent.get(u.stat, 0.0) + u.amount
		else:
			added[u.stat] = added.get(u.stat, 0.0) + u.amount

	for stat in added.keys() + percent.keys():
		if stat not in base_stats:
			base_stats[stat] = get(stat)
		var value: float = (base_stats[stat] + added.get(stat, 0.0)) * (1.0 + percent.get(stat, 0.0))
		set(stat, type_convert(value, typeof(base_stats[stat])))
	on_gun_modified()

func on_gun_modified():
	if rapid_bullets_machinegun >= 1:
		rate_of_fire = rate_of_fire * 1.5
		
		pass
	if extra_ammo_machinegun >= 1:
		magazine_size = int(magazine_size * 1.5)
		current_ammo = magazine_size
		pass
	
	if spread_shot:
		meter_fill_value = meter_fill_value / pellets
		knockback = knockback / pellets
	pass

func update_trigger(delta: float) -> void:
	match weapon_type:
		
		WEAPON_TYPE.SEMI_AUTO:
			shooting = Input.is_action_just_pressed("shoot") and can_shoot
		
		WEAPON_TYPE.FULL_AUTO:
			shooting = Input.is_action_pressed("shoot") and can_shoot
		
		WEAPON_TYPE.CHARGE_SEMI_AUTO:
			shooting = false
			
			if Input.is_action_pressed("shoot") and can_shoot and cooldown_timer.is_stopped():
				var was_charged := charge >= charge_time
				charge += delta
				
				if not was_charged and charge >= charge_time:
					SoundBus.charge_ready.play()
					charge_ready_particle.show()
			else:
				if Input.is_action_just_released("shoot"):
					shooting = charge >= charge_time
					charge = 0.0
					charge_ready_particle.hide()

				charge = move_toward(charge, 0.0, delta)
			
		WEAPON_TYPE.CHARGE_FULL_AUTO:
			shooting = false
			if Input.is_action_pressed("shoot") and can_shoot and cooldown_timer.is_stopped():
				var was_charged := charge >= charge_time
				charge += delta
				var is_charged := charge >= charge_time
				
				# play once, on the frame the charge completes
				if is_charged and not was_charged:
					SoundBus.charge_ready.play()
				
				# only fire after the sound has finished
				shooting = is_charged and not SoundBus.charge_ready.playing
				
				if shooting:
					_play_charge_full_auto_sfx()
			else:
				if Input.is_action_just_released("shoot"):
					charge = 0.0
					SoundBus.charge_ready.stop()
					_stop_charge_full_auto_sfx()
	
	if shooting and cooldown_timer.is_stopped() and can_shoot and current_ammo > 0:
		cooldown_timer.start(get_cooldown())
		if not ammo_capacity_is_depleted():
			if not mag_is_depleted():
				shoot()
		else:
			##TODO Play an animation 
			## where the character shakes their head while looking at the gun
			## call a method 
			pass
	
	if Input.is_action_just_pressed("reload") and current_ammo < magazine_size:
		reload()

func _release_trigger() -> void:
	trigger_locked = true
	charge = 0.0
	charge_ready_particle.hide()
	SoundBus.charge_ready.stop()
	_stop_charge_full_auto_sfx()

func get_cooldown() -> float:
	return 1.0 / rate_of_fire

func mag_is_depleted() -> bool:
	return false

func ammo_capacity_is_depleted() -> bool:
	return false

func shoot() -> void:
	var ap := player.animation_player
	ap.play(ap.assigned_animation if ap.assigned_animation in [TorsoTwist.FWD, TorsoTwist.BACK] else TorsoTwist.FWD)
	if not projectile_weapon:
		_get_hit_collision()
	else:
		_spawn_projectile()
	
	apply_recoil()
	
	current_ammo -= ammo_per_shot
	_animate_shooting()
	
	if current_ammo <= 0:
		_release_trigger()
		reload()

func apply_recoil() -> void:
	if recoil_knockback <= 0.0:
		return
	
	var backward := get_viewport().get_camera_3d().global_basis.z.normalized()
	if backward.y > 0.0 and player.velocity.y < 0.0:
		player.velocity.y = 0.0
	player.velocity += backward * recoil_knockback

func reload() -> void:
	if reloading or current_ammo >= magazine_size:
		return
	
	if ammo_capacity <= 0 and not infinite_ammo:
		return
	
	reloading = true
	can_shoot = false
	
	var reload_timer := get_tree().create_timer(reload_time)
	await reload_timer.timeout
	
	await _animate_reload()
	
	var displaced_bullets := magazine_size - current_ammo
	
	if infinite_ammo:
		current_ammo += displaced_bullets
	else:
		var new_bullets := mini(displaced_bullets, ammo_capacity)
		current_ammo += new_bullets
		ammo_capacity -= new_bullets
	
	reloading = false
	can_shoot = true

func replace_crosshair() -> void:
	if not player.is_node_ready():
		await player.ready
	player.crosshair.texture = crosshair_type

func _animate_shooting() -> void:
	player.main_camera.shake(shake_intensity)
	for flash in muzzle_flash:
		flash.play_muzzle_flash()

func _animate_reload() -> void:
	pass

func _play_charge_full_auto_sfx() -> void:
	pass
	
func _stop_charge_full_auto_sfx() -> void:
	pass

func replenish_ammo() -> void:
	current_ammo = magazine_size
	ammo_capacity = max_ammo_capacity

func _get_hit_collision() -> void:
	var camera := get_viewport().get_camera_3d()
	var center := get_viewport().get_visible_rect().size / 2.0

	var from := camera.project_ray_origin(center)
	var aim := camera.project_ray_normal(center)
	from += aim * maxf(aim.dot(player.global_position - from) - 1.0, 0.0)

	var query := PhysicsRayQueryParameters3D.new()
	query.from = from
	query.exclude = [camera.owner.get_rid()] if camera.owner is CollisionObject3D else []
	query.collision_mask = 0xFFFFFFFF & ~(1 << 4) & ~(1 << 1)
	query.collide_with_areas = true
	var space := get_world_3d().direct_space_state

	var shots := pellets if spread_shot else 1
	var spread := tan(deg_to_rad(spread_radius)) if spread_shot else 0.0
	# count pellets per enemy so they only take damage once per shot
	var hits: Dictionary[BaseEnemy, int] = {}
	for i in shots:
		var a := randf() * TAU
		var r := sqrt(randf()) * spread
		var dir := aim + camera.global_basis.x * cos(a) * r + camera.global_basis.y * sin(a) * r
		query.to = from + dir.normalized() * weapon_range
		var hit := space.intersect_ray(query)
		_spawn_tracer(hit.position if hit else query.to)
		#if hit:
		#	draw_debug_sphere(hit)
		if hit and hit.collider is EnemyHitbox:
			var enemy: BaseEnemy = hit.collider.enemy
			hits[enemy] = hits.get(enemy, 0) + 1
			enemy.hit_fx(hit.position, hit.normal)

	for enemy in hits:
		on_hit_enemy(enemy, hits[enemy])


func get_bullet_scene() -> PackedScene:
	return bullet[0]

func _spawn_projectile(offset := Vector3.ZERO, angle := 0.0) -> void:
	var b := get_bullet_scene().instantiate()
	b.shooter = self
	var cam := get_viewport().get_camera_3d()
	var mid := get_viewport().get_visible_rect().size / 2.0
	var from := cam.project_ray_origin(mid)
	var n := cam.project_ray_normal(mid)
	from += n * maxf(n.dot(player.global_position - from) - 1.0, 0.0)
	var to := from + n * weapon_range
	var q := PhysicsRayQueryParameters3D.create(from, to, 0xFFFFFFFF & ~(1 << 4) & ~(1 << 1))
	q.exclude = [cam.owner.get_rid()] if cam.owner is CollisionObject3D else []
	q.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)

	var xf := projectile_spawn_point.global_transform
	var dir := xf.origin.direction_to(hit.position if hit else to)
	xf.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	if offset != Vector3.ZERO:
		var out := xf.basis * offset.normalized()
		xf.origin += xf.basis * offset
		if angle != 0.0:
			xf.basis = Basis((-xf.basis.z).cross(out).normalized(), deg_to_rad(angle)) * xf.basis
	b.global_transform = xf
	get_tree().current_scene.add_child(b)

func get_weapon_type_name() -> String:
	return WEAPON_TYPE.find_key(weapon_type).replace("_", " ")

func draw_debug_sphere(hit: Dictionary) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 0.05
	sphere.height = 0.1

	var dot := MeshInstance3D.new()
	dot.mesh = sphere
	dot.top_level = true
	add_child(dot)
	dot.global_position = hit.position
	get_tree().create_timer(2.0).timeout.connect(dot.queue_free)

func on_hit_enemy(enemy: BaseEnemy, hits: int = 1) -> void:
	var n_damage := 0.0
	# one number per pellet, but the damage goes in as one hit
	for i in hits:
		var pellet := floorf(randf_range(damage, damage * damage_rand_ratio))
		n_damage += pellet
		enemy.spawn_damage_number(pellet)
	var dir := -get_viewport().get_camera_3d().global_basis.z
	enemy.apply_knockback(dir * knockback * hits)
	enemy.calculate_damage(n_damage, false)
	player.build_meter(meter_fill_value * hits)
