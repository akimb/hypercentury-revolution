class_name ShopItemSpawner extends Marker3D

@export var display_item : PackedScene
@export var show_debug : bool = false
@onready var debug_sphere: CSGSphere3D = $"Debug Sphere"
@onready var shop_ui: Control = $"../Shop UI"
@onready var item_name: Label3D = $ItemName
@onready var item_anchor: Node3D = $ItemAnchor
@onready var badge_anchor: Node3D = $ItemAnchor/BadgeAnchor
@onready var item_type: Label3D = $ItemType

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

@export var type:Type

enum Type{PERK,NEW,MOD}

func _ready() -> void:
	badge_anchor.position.y -= debug_sphere.position.y
	if show_debug:
		debug_sphere.show()
	else:
		debug_sphere.hide()
	
	start_y = debug_sphere.position.y
	set_display()
	
	player = get_tree().get_first_node_in_group("player")

	descriptor = shop_ui

func _process(delta: float) -> void:
	_turn_item(delta)

func _turn_item(delta: float) -> void:
	if display_mesh:
		display_mesh.rotation_degrees.y += delta * rotation_speed
		time += delta
		item_anchor.position.y = start_y + sin(time * bob_speed) * bob_height

func set_display() -> void:
	if not display_item:
		return
	
	
	d = display_item.instantiate()
	
	if d is WeaponBase and d.weapon_mesh:
		display_mesh = d.weapon_mesh.duplicate() as Node3D
	else:
		display_mesh = d
	
	display_mesh.show()
	if d is WeaponBase:
		item_name.text = d.weapon_data.weapon_name

	item_anchor.add_child(display_mesh)

	if type == Type.NEW:
		$ItemAnchor/BadgeAnchor.visible = false
		pass
	elif type == Type.MOD:
		item_name.text = "Meter Gain Upgrade"
		item_type.text = d.weapon_data.weapon_name + " Mod"
		item_type.modulate = Color.LAWN_GREEN

func show_item_description() -> void:
	descriptor.show()
	if d is WeaponBase:
		descriptor.item_name.text = d.weapon_data.weapon_name
		descriptor.item_description.text = d.weapon_data.weapon_description
		descriptor.item_firing_type.text = d.get_weapon_type_name()
		descriptor.item_subtext.text = d.weapon_data.weapon_subtext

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
