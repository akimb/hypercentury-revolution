extends Marker3D

signal weapon_changed(weapon: WeaponBase)
signal weapon_scrolled(step: int)
signal unlocked_changed

var unlocked: Array[WeaponBase] = []
var current_weapon: WeaponBase

func _ready() -> void:
	GameManager.weapons_changed.connect(refresh_unlocked)
	refresh_unlocked()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("scroll_up"):
		cycle_weapon(-1)
	if event.is_action_pressed("scroll_down"):
		cycle_weapon(1)

func refresh_unlocked() -> void:
	unlocked.clear()
	for child in get_children():
		if child is WeaponBase and GameManager.owns(child.weapon_data):
			unlocked.append(child)
	if not is_instance_valid(current_weapon) or current_weapon not in unlocked:
		set_active_weapon(null if unlocked.is_empty() else unlocked[0])
	unlocked_changed.emit()

func set_active_weapon(weapon: WeaponBase) -> void:
	current_weapon = weapon
	for child in get_children():
		if child is WeaponBase:
			child.visible = child == weapon
			child.process_mode = PROCESS_MODE_INHERIT if child == weapon else PROCESS_MODE_DISABLED
	if weapon:
		weapon.replace_crosshair()
	weapon_changed.emit(weapon)

func cycle_weapon(step: int) -> void:
	if unlocked.size() < 2:
		return
	var index := wrapi(unlocked.find(current_weapon) + step, 0, unlocked.size())
	set_active_weapon(unlocked[index])
	weapon_scrolled.emit(step)

func get_active_weapon() -> WeaponBase:
	return current_weapon

func clear_weapons() -> void:
	for child in get_children():
		if child is WeaponBase:
			remove_child(child)  # leaves the tree immediately, so get_children() is clean
			child.queue_free()
	unlocked.clear()
	current_weapon = null
	weapon_changed.emit(null)
	unlocked_changed.emit()
