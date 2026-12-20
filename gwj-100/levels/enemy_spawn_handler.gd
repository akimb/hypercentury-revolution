class_name EnemySpawnHandler extends Node3D

@export var spawn_time := 2.0
@export var max_enemies_spawned := 24
@export_range(0.0, 1.0) var heavy_chance := 0.2

var player : Player
var nav_rid : RID
var elapsed_time := 0.0

const HEAVY_ENEMY = preload("uid://cryox6gfoqih8")
const REGULAR_ENEMY = preload("uid://d0lad8xehc3ju")


#var enemy_pool : Array[BaseEnemy] = []
var enemy_pool : Dictionary = {}
var active_count := 0

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	nav_rid = get_world_3d().navigation_map

func _process(delta: float) -> void:
	elapsed_time += delta
	
	if elapsed_time >= spawn_time:
		elapsed_time = 0.0
		spawn_enemy()
	
func spawn_enemy() -> void:
	if active_count >= max_enemies_spawned:
		return
	
	var random_point := player.get_player_vision_cone_point(40.0, 40.0, 50.0, 50.0)
	var closest_nav_point := NavigationServer3D.map_get_closest_point(nav_rid, random_point)
	
	var scene : PackedScene = HEAVY_ENEMY if randf() < heavy_chance else REGULAR_ENEMY
	var e := get_enemy(scene)
	add_child(e)
	e.global_position = closest_nav_point
	e.reset()
	active_count += 1
	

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
