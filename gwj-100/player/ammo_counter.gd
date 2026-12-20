extends Control


@onready var weapon_holder: Marker3D = $"../../../../../character2/rig/Skeleton3D/BoneAttachment3D/Weapon Holder"
@onready var current_magazine: Label = $"Current Magazine"
@onready var max_ammo: Label = $"Max Ammo"

var active_weapon : WeaponBase

func _ready() -> void:
	weapon_holder.weapon_changed.connect(set_weapon)
	await get_tree().process_frame
	set_weapon(weapon_holder.get_active_weapon())

func set_weapon(weapon: WeaponBase) -> void:
	if is_instance_valid(active_weapon) and active_weapon.ammo_changed.is_connected(_update_ammo):
		active_weapon.ammo_changed.disconnect(_update_ammo)

	if not is_instance_valid(weapon):
		active_weapon = null
		_clear_display()
		return

	active_weapon = weapon
	if not active_weapon.ammo_changed.is_connected(_update_ammo):
		active_weapon.ammo_changed.connect(_update_ammo)
	_update_ammo()

func _update_ammo() -> void:
	if not is_instance_valid(active_weapon):
		_clear_display()
		return
	current_magazine.text = str(active_weapon.current_ammo)
	if active_weapon.infinite_ammo:
		max_ammo.text = "inf"
	else:
		max_ammo.text = str(active_weapon.ammo_capacity)

func _clear_display() -> void:
	current_magazine.text = ""
	max_ammo.text = ""
