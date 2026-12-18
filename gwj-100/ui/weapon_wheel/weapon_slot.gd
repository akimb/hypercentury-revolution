class_name WeaponSlot
extends VBoxContainer

@onready var icon: TextureRect = $Icon
@onready var label: Label = $Name
@onready var icon_box := icon.custom_minimum_size

func show_weapon(data: WeaponData, icon_scale: float) -> void:
	icon.texture = data.icon
	label.text = data.display_name

	var height := icon_box.y
	if data.icon:
		height = minf(height, icon_box.x * data.icon.get_height() / data.icon.get_width())
	icon.custom_minimum_size = Vector2(icon_box.x, height) * icon_scale

func full_height(icon_scale: float) -> float:
	return icon_box.y * icon_scale + label.get_combined_minimum_size().y
