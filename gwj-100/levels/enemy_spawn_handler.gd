extends Node3D

@export var spawn_time := 2.0
@export var max_enemies_spawned := 24

var player : Player
var nav_rid : RID
var elapsed_time := 0.0


const BASE_ENEMY = preload("uid://bqkbgydmpp8kd")

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	nav_rid = get_world_3d().navigation_map

func _process(delta: float) -> void:
	elapsed_time += delta
	
	if elapsed_time >= spawn_time:
		elapsed_time = 0.0
		spawn_enemy()
	
func spawn_enemy() -> void:
	
	if not max_enemies():
		return
	
	var random_point := player.get_player_vision_cone_point(40.0, 40.0, 50.0, 50.0)
	var closest_nav_point := NavigationServer3D.map_get_closest_point(nav_rid, random_point)
	
	var b := BASE_ENEMY.instantiate()
	add_child(b)
	b.global_position = closest_nav_point

func max_enemies() -> bool:
	if get_child_count() >= max_enemies_spawned:
		return false
	
	return true
