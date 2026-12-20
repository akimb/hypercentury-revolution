class_name ShopItemSpawner extends Marker3D

@export var display_item : PackedScene
@export var show_debug : bool = false
@onready var debug_sphere: CSGSphere3D = $"Debug Sphere"
@onready var item_name: Label3D = $ItemName
@onready var item_anchor: Node3D = $ItemAnchor
@onready var badge_anchor: Node3D = $ItemAnchor/BadgeAnchor
@onready var item_type: Label3D = $ItemType
@onready var shop_ui: Control = %"Shop UI"
@onready var animated_badge: AnimatedSprite3D = $ItemAnchor/BadgeAnchor/AnimatedBadge
@onready var badge: Sprite3D = $ItemAnchor/BadgeAnchor/Badge
@onready var item_price: Label3D = $ItemPrice

var player : Player
var bob_height := 0.1
var bob_speed := 2.0
var rotation_speed := 50.0
var start_y := 0.0
var time := 0.0

var amount_shot := 0

var d : Node3D
var display_mesh : Node3D

var offer:Buyable
var weapon:WeaponData


func _ready() -> void:
	badge_anchor.position.y -= debug_sphere.position.y
	if show_debug:
		debug_sphere.show()
	else:
		debug_sphere.hide()
	
	start_y = debug_sphere.position.y
	set_display()
	
	player = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_turn_item(delta)

func _turn_item(delta: float) -> void:
	if display_mesh:
		display_mesh.rotation_degrees.y += delta * rotation_speed
		time += delta
		item_anchor.position.y = start_y + sin(time * bob_speed) * bob_height

func set_display() -> void:
	
	if display_mesh:
		display_mesh.queue_free()
	if not weapon:
		self.hide()
		return
	show()

	d = load(weapon.scene).instantiate()
	display_mesh = d.weapon_mesh.duplicate() if d.weapon_mesh else d
	display_mesh.show()
	item_anchor.add_child(display_mesh)
	item_name.text = weapon.weapon_name
	item_price.text = str(offer.cost(GameManager.stacks(offer, weapon))) + " zc"
	if offer is WeaponData:
		badge_anchor.visible = false
		item_type.modulate = Color("#4DD0FF")
	elif offer is Perk:
		animated_badge.hide()
		badge.show()
		badge.scale = Vector3.ONE * 40.0 /offer.icon.get_size().x
		badge.texture = offer.icon
		item_name.text = offer.title
		item_type.text = weapon.weapon_name + " Perk"
		item_type.modulate = Color("#7CFF6B")
	elif offer is Upgrade:
		badge.scale = Vector3.ONE * 40.0 / offer.icon.get_size().x
		animated_badge.hide()
		badge.show()
		badge.texture = offer.icon
		if offer.stat == &"meter_fill_value":
			animated_badge.show()
			badge.hide()
			pass
		item_name.text = offer.title
		item_type.text = weapon.weapon_name + " Mod"
		item_type.modulate = Color("#FF5AD9")

func show_item_description() -> void:
	shop_ui.current_spawner = self
	shop_ui.show()
	if offer is WeaponData:
		

		shop_ui.item_name.text = d.weapon_data.weapon_name
		shop_ui.item_description.text = d.weapon_data.weapon_description
		shop_ui.item_firing_type.text = d.get_weapon_type_name()
		shop_ui.item_subtext.text = d.weapon_data.weapon_subtext
		shop_ui.set_buy_text(GameManager.total_money >= offer.cost(GameManager.stacks(offer,weapon)))
		shop_ui.item_description_card.show()
		
	elif offer is Perk:
		shop_ui.item_name.text = offer.title
		shop_ui.item_subtext.text = offer.description
		shop_ui.item_firing_type.text = ""
		shop_ui.set_buy_text(GameManager.total_money >= offer.cost(GameManager.stacks(offer,weapon)))
		shop_ui.item_description_card.hide()
	elif offer is Upgrade:
		shop_ui.item_name.text = offer.title
		shop_ui.item_subtext.text = offer.description
		shop_ui.item_firing_type.text = ""
		shop_ui.set_buy_text(GameManager.total_money >= offer.cost(GameManager.stacks(offer,weapon)))
		shop_ui.item_description_card.hide()



func buy():
	SoundBus.kaching.play()
	item_name.hide()
	$ItemAnchor.hide()
	$ItemPrice.hide()
	item_type.modulate = Color("fff700ff")
	item_type.text = "SOLD!"
	hide_item_description()

func hide_item_description() -> void:
	if shop_ui.current_spawner == self:
		shop_ui.current_spawner = null
		shop_ui.hide()

func _on_descriptor_area_body_entered(body: Node3D) -> void:
	if body is Player && item_type.text != "SOLD!":
		show_item_description()


func _on_descriptor_area_body_exited(body: Node3D) -> void:
	if body is Player:
		hide_item_description()
