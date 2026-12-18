class_name WeaponData extends Resource

@export var id: StringName 
@export var display_name: String
@export_multiline("Weapon Description") var weapon_description : String
@export_multiline("Weapon Subtext") var weapon_subtext : String
@export var price := 0
@export var icon: Texture2D
@export var scene: PackedScene
