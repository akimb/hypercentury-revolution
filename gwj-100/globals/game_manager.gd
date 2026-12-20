extends Node
signal weapons_changed
signal upgrades_changed
signal on_coins_changed
signal money_gained(amount: int)
@warning_ignore("unused_signal") signal update_timer


@export var all_weapons: Array[WeaponData] = [] 
@export var starting_weapons: Array[WeaponData] = []

@export var upgrades:Array[Upgrade] = []
@export var perks:Array[Perk] = []

@export var keep_instantiated_scenes : Array[PackedScene] = []
@onready var prespawn_scenes: Node3D = $"Prespawn Scenes"

var total_money := 0
var max_health := 100
var meter := 0.0
var difficulty := 0.0
var warming := true
var bought := true
var newbie := true
var played_tutorial := false
var owned: Array[WeaponData] = []

func _ready() -> void:
	prespawn_instantiated_scenes()
	owned = starting_weapons.duplicate()

func prespawn_instantiated_scenes() -> void:
	for child in keep_instantiated_scenes:
		var b = child.instantiate()
		#print(b.name + " has instantiated successfully.")
		prespawn_scenes.add_child(b)
		b.queue_free()
	for i in 3:
		await get_tree().physics_frame
	warming = false

func add_money(amount:int):
	total_money += amount
	money_gained.emit(amount)
	on_coins_changed.emit()
	pass

func remove_money(amount:int):
	total_money -= amount
	total_money = max(0, total_money)
	on_coins_changed.emit()
	pass

# guns are bought once, upgrades and perks stack per gun
func stacks(item: Buyable, weapon: WeaponData) -> int:
	if item is WeaponData:
		return 1 if owns(item) else 0
	return weapon.stacks(item)

func round_won() -> void:
	difficulty += 0.25
	bought = false

func reset_difficulty() -> void:
	difficulty = 0.0
	bought = true
	newbie = true

func hard(rounds: float) -> float:
	return 1.0 + difficulty / rounds

func purchased_buyable(item: Buyable, weapon: WeaponData):
	newbie = false
	if not bought:
		bought = true
		difficulty += 0.75
	if item is WeaponData:
		owned.append(item)
		weapons_changed.emit()
	else:
		weapon.upgrades.append(item)
		upgrades_changed.emit()

func unowned() -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	result.assign(all_weapons.filter(func(w: WeaponData) -> bool: return not owns(w)))
	return result

func owns(w: WeaponData) -> bool:
	return w in owned

func _process(_delta: float) -> void:
	pass

# debug keys, tap ~ 5 times fast to unlock, f5 shop f6 level 1 f7 money f8 enemy 7 die 8 all guns 9 timer to 6s
var debug := false
var taps := 0
var last_tap := 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_QUOTELEFT and not debug:
			var now := Time.get_ticks_msec()
			taps = taps + 1 if now - last_tap < 400 else 1
			last_tap = now
			if taps >= 5:
				debug = true
				SoundBus.explosion.play()
		if not debug:
			return
		if event.keycode == KEY_F5:
			get_tree().change_scene_to_file("uid://c7lhygkoai1ih")
		elif event.keycode == KEY_F6:
			get_tree().change_scene_to_file("uid://bphoe6pcd33mq")
		elif event.keycode == KEY_F7:
			add_money(1000)
		elif event.keycode == KEY_F8:
			spawn_enemy_in_front()
		elif event.keycode == KEY_7:
			var p := get_tree().get_first_node_in_group("player") as Player
			if p and not p.dead:
				p.die()
		elif event.keycode == KEY_8:
			for w in unowned():
				owned.append(w)
			weapons_changed.emit()
		elif event.keycode == KEY_9:
			var level := get_tree().current_scene as LevelHandler
			if level and not level.level_timer.is_stopped():
				level.level_timer.start(6.0)

func spawn_enemy_in_front():
	var player = get_tree().get_first_node_in_group("player")
	if !player:
		return
	var forward:Vector3 = -player.global_basis.z
	forward.y = 0
	var enemy = load("uid://bqkbgydmpp8kd").instantiate()
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = player.global_position + forward.normalized() * 5 + Vector3.UP

func new_run() -> void:
	total_money = 0
	difficulty = 0.0
	bought = true
	newbie = true
	owned.assign(starting_weapons)
	for w in all_weapons:
		w.upgrades.clear()
	weapons_changed.emit()
	upgrades_changed.emit()
	on_coins_changed.emit()
