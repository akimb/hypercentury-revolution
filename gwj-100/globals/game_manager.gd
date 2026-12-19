extends Node
signal weapons_changed
signal upgrades_changed
signal on_coins_changed

@export var all_weapons: Array[WeaponData] = [] 
@export var starting_weapons: Array[WeaponData] = []

@export var upgrades:Array[Upgrade] = []
@export var perks:Array[Perk] = []

var keep_instantiated_scenes : Array[PackedScene] = []

var total_money := 1000
var max_health := 100
var meter := 0.0

var owned: Array[WeaponData] = []

func add_money(amount:int):
	total_money += amount
	on_coins_changed.emit()
	pass

func remove_money(amount:int):
	total_money -= amount
	total_money = max(0, total_money)
	on_coins_changed.emit()
	pass

func _ready() -> void:
	owned = starting_weapons.duplicate()

# guns are bought once, upgrades and perks stack per gun
func stacks(item: Buyable, weapon: WeaponData) -> int:
	if item is WeaponData:
		return 1 if owns(item) else 0
	return weapon.stacks(item)

func purchased_buyable(item: Buyable, weapon: WeaponData):
	if item is WeaponData:
		owned.append(item)
		weapons_changed.emit()
	else:
		weapon.upgrades.append(item)
		upgrades_changed.emit()

func unowned() -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	result.assign(all_weapons.filter(func(w: WeaponData) -> bool: return not owns(w)))
	return result

func owns(w: WeaponData) -> bool:
	return w in owned

func _process(_delta: float) -> void:
	pass

# debug keys, f2 shop f3 level 1 f4 money
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F5:
			get_tree().change_scene_to_file("uid://c7lhygkoai1ih")
		elif event.keycode == KEY_F6:
			get_tree().change_scene_to_file("uid://bphoe6pcd33mq")
		elif event.keycode == KEY_F7:
			add_money(1000)
