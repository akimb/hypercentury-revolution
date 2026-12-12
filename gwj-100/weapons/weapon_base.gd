extends Node3D

enum WEAPON_TYPE {
	SEMI_AUTO,
	FULL_AUTO,
}

@export var weapon_mesh : Node3D
@export var weapon_type : WEAPON_TYPE
@export var rate_of_fire := 4.0
@export var recoil_knockback := 1.0

func _ready() -> void:
	pass

func shoot() -> void:
	pass

func _reload() -> void:
	pass

func _animate_shooting() -> void:
	pass

func _animate_reload() -> void:
	pass
