extends Node3D

@export var spawn_time := 2.0
@export var max_enemies_spawned := 24

var player : Player
var nav_rid : RID
var elapsed_time := 0.0

const BASE_ENEMY = preload("uid://bqkbgydmpp8kd")

var enemy_pool : Array[BaseEnemy] = []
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
	
	var e := get_enemy()
	add_child(e)
	e.global_position = closest_nav_point
	e.reset()
	active_count += 1
	

func get_enemy() -> BaseEnemy:
	if not enemy_pool.is_empty():
		return enemy_pool.pop_back()

	var e : BaseEnemy = BASE_ENEMY.instantiate()
	e.died.connect(release_enemy.bind(e))
	return e

func release_enemy(e: BaseEnemy) -> void:
	if e.get_parent() != self:
		return
	
	remove_child.call_deferred(e)
	enemy_pool.push_back(e)
	active_count -= 1

func enemy_exit_tree() -> void:
	for e in enemy_pool:
		e.queue_free()

#func max_enemies() -> bool:
#	if get_child_count() >= max_enemies_spawned:
#		return false
#	
#	return true
