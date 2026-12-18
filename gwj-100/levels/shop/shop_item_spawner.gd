class_name ShopItemSpawner extends Marker3D

@export var display_item : PackedScene
@export var show_debug : bool = false
@onready var debug_sphere: CSGSphere3D = $"Debug Sphere"

var player : Player
var bob_height := 0.1
var bob_speed := 2.0
var rotation_speed := 50.0
var start_y := 0.0
var time := 0.0

var amount_shot := 0
var descriptor : Control
var d : Node3D
var display_mesh : Node3D

func _ready() -> void:
	if show_debug:
		debug_sphere.show()
	else:
		debug_sphere.hide()
	
	start_y = debug_sphere.position.y
	set_display()
	
	player = get_tree().get_first_node_in_group("player")
	if not player.is_node_ready():
		await player.ready
	descriptor = player.shop_ui

func _process(delta: float) -> void:
	_turn_item(delta)

func _turn_item(delta: float) -> void:
	if display_mesh:
		display_mesh.rotation_degrees.y += delta * rotation_speed
		time += delta
		display_mesh.position.y = start_y + sin(time * bob_speed) * bob_height

func set_display() -> void:
	if not display_item:
		return
	
	d = display_item.instantiate()
	
	if d is WeaponBase and d.weapon_mesh:
		display_mesh = d.weapon_mesh.duplicate() as Node3D
	else:
		display_mesh = d
	
	display_mesh.position = debug_sphere.position
	display_mesh.show()
	add_child(display_mesh)


func show_item_description() -> void:
	descriptor.show()
	if d is WeaponBase:
		descriptor.weapon_data.item_name.text = d.weapon_name
		descriptor.weapon_data.item_description.text = d.weapon_description
		descriptor.item_firing_type.text = d.get_weapon_type_name()
		descriptor.item_subtext.text = d.weapon_subtext

func hide_item_description() -> void:
	descriptor.hide()

func _on_descriptor_area_body_entered(body: Node3D) -> void:
	print(body)
	if body is Player:
		print("HI")
		show_item_description()


func _on_descriptor_area_body_exited(body: Node3D) -> void:
	if body is Player:
		hide_item_description()
