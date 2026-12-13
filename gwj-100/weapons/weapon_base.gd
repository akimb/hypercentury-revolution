class_name WeaponBase extends Node3D

enum WEAPON_TYPE {
	SEMI_AUTO,
	FULL_AUTO,
}

@export var weapon_mesh : Node3D
@export var muzzle_flash : MuzzleFlash
@export var weapon_type : WEAPON_TYPE
@export var weapon_range := 100.0
@export var magazine_size := 16
@export var ammo_capacity := 100
@export var ammo_per_shot := 1
@export var rate_of_fire := 4.0
@export var reload_time := 1.0
@export var recoil_knockback := 1.0

@export var infinite_ammo := false

@onready var cooldown_timer: Timer = $"Cooldown Timer"

var shooting := false
var can_shoot := true
var reloading := false
var player : Player
var weapon_raycast : RayCast3D

var current_ammo: int = magazine_size:
	set(value):
		current_ammo = value

func _ready() -> void:
	cooldown_timer.one_shot = true
	player = get_tree().get_first_node_in_group("player")
	weapon_raycast = get_tree().get_first_node_in_group("weapon_raycast")
	current_ammo = magazine_size

func _physics_process(_delta: float) -> void:
	match weapon_type:
		
		WEAPON_TYPE.SEMI_AUTO:
			shooting = Input.is_action_just_pressed("shoot") and can_shoot
		
		WEAPON_TYPE.FULL_AUTO:
			shooting = Input.is_action_pressed("shoot") and can_shoot
	
	if shooting and cooldown_timer.is_stopped() and can_shoot and current_ammo > 0:
		cooldown_timer.start(1.0 / rate_of_fire)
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

func mag_is_depleted() -> bool:
	return false

func ammo_capacity_is_depleted() -> bool:
	return false

func shoot() -> void:
	_get_hit_collision()
	current_ammo -= ammo_per_shot
	_animate_shooting()
	
	if current_ammo <= 0:
		reload()
	
	print(str(current_ammo) + " / " + str(ammo_capacity))

func reload() -> void:
	if reloading or current_ammo >= magazine_size:
		return
	
	if ammo_capacity <= 0 and not infinite_ammo:
		return
	
	reloading = true
	can_shoot = false
	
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

func _animate_shooting() -> void:
	pass

func _animate_reload() -> void:
	pass

func _get_hit_collision() -> void:
	var camera := get_viewport().get_camera_3d()
	var center := get_viewport().get_visible_rect().size / 2.0

	var from := camera.project_ray_origin(center)
	var to := from + camera.project_ray_normal(center) * weapon_range

	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [camera.owner.get_node(^".").get_rid()] if camera.owner is CollisionObject3D else []

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	
	#if hit:
	#	draw_debug_sphere(hit)
	#	print("hit ", hit.collider.name, " at ", hit.position)
	#	print("hit on screen: ", camera.unproject_position(hit.position), " center: ", center)

	if hit:
		if hit.collider is BaseEnemy:
			print("HIT")
	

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
