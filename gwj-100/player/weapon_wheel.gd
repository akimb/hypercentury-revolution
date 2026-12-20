extends Control

@onready var stack: VBoxContainer = $Background/Stack
@onready var background: Control = $Background
@onready var stack_bottom := stack.offset_bottom
@onready var gap := stack.get_theme_constant("separation")

const WEAPON_SLOT := preload("res://ui/weapon_wheel/weapon_slot.tscn")

var weapon_holder: Node
var weapons: Array[WeaponBase] = []
var slots: Array[WeaponSlot] = []
var shown := 0
var target := 0
var tween: Tween
var scroll := 0.0:
	set(value):
		scroll = value
		_layout()

func _ready() -> void:
	if !is_inside_tree():
		return
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	weapon_holder = player.weapon_holder
	weapon_holder.weapon_scrolled.connect(_on_weapon_scrolled)
	GameManager.weapons_changed.connect(_rebuild, CONNECT_DEFERRED)
	GameManager.upgrades_changed.connect(_layout)
	_rebuild()

func _rebuild() -> void:
	weapons.assign(weapon_holder.unlocked)
	shown = mini(weapons.size(), 3)

	# one extra slot above and below so guns can slide in and out
	var slot_count := shown + 2 if shown > 0 else 0
	while slots.size() < slot_count:
		var slot: WeaponSlot = WEAPON_SLOT.instantiate()
		stack.add_child(slot)
		stack.move_child(slot, 0)
		slots.append(slot)
	while slots.size() > slot_count:
		slots.pop_back().queue_free()

	if tween:
		tween.kill()
	target = weapons.find(weapon_holder.current_weapon)
	scroll = target

	var height := 8.0 - gap
	for layer in shown:
		var layer_scale := lerpf(1.0, 0.75, layer / maxf(shown - 1, 1))
		height += slots[0].full_height(layer_scale) + gap
	background.offset_top = stack_bottom - height

# layer 0 is the equipped gun, 1 is the one above it, -1 is the hidden one below
func _layout() -> void:
	if slots.is_empty():
		return
	var bottom_weapon := floori(scroll) - 1
	for i in slots.size():
		var weapon_index := bottom_weapon + i
		var layer := weapon_index - scroll
		var weapon := weapons[posmod(weapon_index, weapons.size())]
		if not is_instance_valid(weapon):
			continue
		var layer_scale := lerpf(1.0, 0.75, clampf(layer / maxf(shown - 1, 1), 0.0, 1.0))
		slots[i].show_weapon(weapon.weapon_data, layer_scale)
		if layer < 0.0:
			slots[i].modulate.a = clampf(1.0 + layer * 2.0, 0.0, 1.0)
		else:
			slots[i].modulate.a = clampf(1.0 - layer / shown, 0.0, 1.0)

	var below_height := slots[0].get_combined_minimum_size().y + gap
	var current_height := slots[1].get_combined_minimum_size().y + gap
	stack.offset_bottom = stack_bottom + below_height + (scroll - floori(scroll)) * current_height
	stack.offset_top = stack.offset_bottom

func _on_weapon_scrolled(step: int) -> void:
	target += step
	if tween:
		tween.kill()
	tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scroll", float(target), 0.16)
