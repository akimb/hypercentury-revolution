class_name WeaponSlot
extends VBoxContainer

const UPGRADE_ICON_SIZE := 14.0

@onready var icon: TextureRect = $Icon
@onready var label: Label = $Name
@onready var upgrade_icons: HFlowContainer = $Icon/Upgrades
@onready var icon_box := icon.custom_minimum_size

var shown_data: WeaponData
var shown_upgrade_count := -1

func show_weapon(data: WeaponData, icon_scale: float) -> void:
	icon.texture = data.icon
	label.text = data.weapon_name

	var height := icon_box.y
	if data.icon:
		height = minf(height, icon_box.x * data.icon.get_height() / data.icon.get_width())
	icon.custom_minimum_size = Vector2(icon_box.x, height) * icon_scale

	# this gets called every frame while scrolling so only rebuild when something changed
	if data != shown_data or data.upgrades.size() != shown_upgrade_count:
		shown_data = data
		shown_upgrade_count = data.upgrades.size()
		refresh_upgrades(data, height)

func refresh_upgrades(data: WeaponData, room: float) -> void:
	for child in upgrade_icons.get_children():
		child.free()

	var size := UPGRADE_ICON_SIZE
	while size > 5.0:
		var per_row := floori(icon_box.x / (size + 1.0))
		var rows := ceili(data.upgrades.size() / float(per_row))
		if rows * (size + 1.0) <= room:
			break
		size -= 1.0

	for u in data.upgrades:
		var rect := TextureRect.new()
		rect.texture = u.icon
		rect.custom_minimum_size = Vector2.ONE * size
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		upgrade_icons.add_child(rect)

func full_height(icon_scale: float) -> float:
	return icon_box.y * icon_scale + label.get_combined_minimum_size().y
