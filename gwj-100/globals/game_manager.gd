extends Node
signal weapons_changed

var keep_instantiated_scenes : Array[PackedScene] = []

var total_money := 0
var max_health := 100
var meter := 0.0


@export var all_weapons: Array[WeaponData] = [] 
@export var starting_weapons: Array[WeaponData] = []
var owned: Array[WeaponData] = []


func _ready() -> void:
	owned = starting_weapons.duplicate()

func unowned() -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	result.assign(all_weapons.filter(func(w): return not owns(w)))
	return result

func owns(w: WeaponData) -> bool:
	return w in owned

func buy(w: WeaponData) -> bool:
	if owns(w) or total_money < w.price:
		return false
	total_money -= w.price
	owned.append(w)
	weapons_changed.emit()
	return true

func _process(_delta: float) -> void:
	pass
