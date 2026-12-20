extends Node3D
@onready var shop_ui: Control = $"Shop UI"
@onready var spawners: Node = $Spawners


const SHOP_SIZE := 4

var player : Player

var offers: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	SoundBus.stop_all_music()
	SoundBus.skating_at_the_mall.play()
	player = get_tree().get_first_node_in_group("player")
	
	player.player_ui.player_healthbar.hide()
	player.player_ui.meter_progressbar.hide()
	player.player_ui.level_timer.hide()

	var zc: Label = player.player_ui.coins.get_node("Label")
	var total: Label = player.player_ui.coins_total
	for l in [zc, total]:
		l.anchor_left = 0.0
		l.anchor_right = 0.0
		l.position.y -= 95.0
	zc.position.x = 16.0
	total.position.x = 62.0
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	
	shop_ui.hide()
	roll_shop()
	await Transition.play_transition_change_from_scene()

func roll_shop() -> void:
	var guns: Array[Dictionary] = []
	var upgrades: Array[Dictionary] = []
	var perks: Array[Dictionary] = []

	for w in GameManager.unowned():
		guns.append({"item": w, "weapon": w, "weight": 1.0})

	for w in GameManager.owned:
		for u in GameManager.upgrades + GameManager.perks:
			if u is Perk and u.for_weapon != w:
				continue
			var stacks : int = w.stacks(u)
			if stacks >= u.max_stacks:
				continue
			var offer := {"item": u, "weapon": w, "weight": 1.0 / (1.0 + 0.5 * log(1.0 + stacks))}
			if u is Perk:
				perks.append(offer)
			else:
				upgrades.append(offer)

	offers.clear()
	for pool in [guns, upgrades, perks]:
		if not pool.is_empty():
			offers.append(pick(pool))
	var everything := guns + upgrades + perks
	while offers.size() < SHOP_SIZE and not everything.is_empty():
		offers.append(pick(everything))
		
	var all_spawners = spawners.get_children()
	for i in all_spawners.size():
		if i < offers.size():
			all_spawners[i].offer = offers[i].item
			all_spawners[i].weapon = offers[i].weapon
			all_spawners[i].set_display()

func pick(pool: Array) -> Dictionary:
	var weights := PackedFloat32Array(pool.map(func(o: Dictionary) -> float: return o.weight))
	return pool.pop_at(rng.rand_weighted(weights))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		
		var current_spawner:ShopItemSpawner = shop_ui.current_spawner
		if current_spawner:
			
			if GameManager.total_money >= current_spawner.offer.cost(GameManager.stacks(current_spawner.offer,current_spawner.weapon)):
				print("Bought ", current_spawner.offer, " for ", current_spawner.weapon)
				GameManager.remove_money(current_spawner.offer.price)
				GameManager.purchased_buyable(current_spawner.offer, current_spawner.weapon)
				current_spawner.buy()
			else:
				print ("money: ", GameManager.total_money, " less than price: ", current_spawner.offer.price)
		pass
