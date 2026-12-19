extends Node3D

@onready var navigation_region_3d: NavigationRegion3D = $NavigationRegion3D

var player : Player
var nav_rid : RID

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	nav_rid = get_world_3d().navigation_map
	SoundBus.lawsons.play()

	# sky ambient goes stale after the menu's sky, so force it to rebuild
	var env: Environment = $WorldEnvironment.environment
	env.sky = env.sky.duplicate()

func _process(_delta: float) -> void:
	var random_point := player.get_player_vision_cone_point(40.0, 40.0, 50.0, 50.0)
	var closest_nav_point := NavigationServer3D.map_get_closest_point(nav_rid, random_point)
	if Input.is_action_just_pressed("shoot"):
		draw_debug_sphere(closest_nav_point)

func draw_debug_sphere(hit: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = .5
	sphere.height = 1.0

	var dot := MeshInstance3D.new()
	dot.mesh = sphere
	dot.top_level = true
	add_child(dot)
	dot.global_position = hit
	#get_tree().create_timer(2.0).timeout.connect(dot.queue_free)
