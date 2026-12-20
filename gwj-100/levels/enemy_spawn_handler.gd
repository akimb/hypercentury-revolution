class_name EnemySpawnHandler extends Node3D

@export var spawn_time := 2.0
@export var max_enemies_spawned := 12
@export_range(0.0, 1.0) var heavy_chance := 0.2

var player : Player
var nav_rid : RID
var elapsed_time := 0.0

const HEAVY_ENEMY = preload("uid://cryox6gfoqih8")
const REGULAR_ENEMY = preload("uid://d0lad8xehc3ju")


#var enemy_pool : Array[BaseEnemy] = []
var enemy_pool : Dictionary = {}
var active_count := 0

const HARD_CAP := 30
const FAR := 90.0

var far_check := 0.0

@onready var level := get_parent() as LevelHandler

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	nav_rid = get_world_3d().navigation_map

func _process(delta: float) -> void:
	if level and level.time_up:
		return
	elapsed_time += delta
	
	if elapsed_time >= spawn_time:
		elapsed_time = 0.0
		spawn_enemy()
	
	far_check += delta
	if far_check >= 0.5:
		far_check = 0.0
		for e in get_children():
			if e is BaseEnemy and e.current_health > 0.0:
				if e.global_position.distance_to(player.global_position) > FAR:
					spawn_enemy(e)
	
func spawn_enemy(e: BaseEnemy = null) -> void:
	if not e and active_count >= mini(roundi(max_enemies_spawned * GameManager.hard(6.0)), HARD_CAP):
		return
	
	var random_point := player.get_player_vision_cone_point(40.0, 40.0, 50.0, 50.0)
	var spot := NavigationServer3D.map_get_closest_point(nav_rid, random_point)
	var q := PhysicsRayQueryParameters3D.create(spot + Vector3.UP, spot + Vector3.DOWN * 3.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		spot = hit.position

	if not e:
		e = get_enemy(HEAVY_ENEMY if randf() < heavy_chance else REGULAR_ENEMY)
		add_child(e)
		active_count += 1
	var col: CollisionShape3D = e.get_node("Enemy Collision")
	var feet: float = col.shape.height / 2.0 - col.position.y
	e.global_position = spot + Vector3.UP * (feet + 0.05)
	e.reset_physics_interpolation()
	e.reset()
	

func get_enemy(scene: PackedScene) -> BaseEnemy:
	var pool : Array = enemy_pool.get(scene, [])
	if not pool.is_empty():
		return pool.pop_back()

	var e : BaseEnemy = scene.instantiate()
	e.set_meta("pool_scene", scene)   # remember which pool it belongs to
	e.died.connect(release_enemy.bind(e))
	return e

func release_enemy(e: BaseEnemy) -> void:
	if e.get_parent() != self:
		return

	remove_child.call_deferred(e)
	var scene : PackedScene = e.get_meta("pool_scene")
	if not enemy_pool.has(scene):
		enemy_pool[scene] = []
	enemy_pool[scene].push_back(e)
	active_count -= 1

func enemy_exit_tree() -> void:
	for pool in enemy_pool.values():
		for e in pool:
			if is_instance_valid(e):
				e.queue_free()
