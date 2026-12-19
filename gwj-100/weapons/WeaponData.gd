class_name WeaponData extends Buyable

@export var weapon_name: String
@export_multiline("Weapon Description") var weapon_description : String
@export_multiline("Weapon Subtext") var weapon_subtext : String
@export var icon: Texture2D
@export_file("*.tscn") var scene: String

var upgrades:Array[Upgrade] = []

func stacks(u: Buyable) -> int:
	return upgrades.count(u)
	
	
