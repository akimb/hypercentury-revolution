extends Marker3D

signal weapon_changed(weapon: WeaponBase)

var unlocked: Array[WeaponBase] = []
var current_weapon: WeaponBase

func _ready() -> void:
	GameManager.weapons_changed.connect(refresh_unlocked)
	refresh_unlocked()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("scroll_up"):
		next_weapon()
	if event.is_action_pressed("scroll_down"):
		previous_weapon()

func refresh_unlocked() -> void:
	unlocked.clear()
	for child in get_children():
		if not child is WeaponBase:
			continue
		if child.weapon_data == null:
			push_warning("%s has no weapon_data, it can't be unlocked" % child.name)
		elif GameManager.owns(child.weapon_data):
			unlocked.append(child)

	if current_weapon and current_weapon in unlocked:
		return
	set_active_weapon(unlocked[0] if not unlocked.is_empty() else null)

func set_active_weapon(active_weapon: WeaponBase) -> void:
	current_weapon = active_weapon
	for child in get_children():
		if not child is WeaponBase:
			continue
		var active: bool = child == active_weapon
		child.visible = active
		child.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED

	if current_weapon:
		current_weapon.replace_crosshair()
	weapon_changed.emit(current_weapon)

func next_weapon() -> void:
	_cycle(-1)

func previous_weapon() -> void:
	_cycle(1)

func _cycle(step: int) -> void:
	if unlocked.size() < 2:
		return
	var index := unlocked.find(current_weapon)
	set_active_weapon(unlocked[wrapi(index + step, 0, unlocked.size())])

func get_active_weapon() -> WeaponBase:
	return current_weapon
