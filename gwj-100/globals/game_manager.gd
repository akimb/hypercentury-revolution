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
