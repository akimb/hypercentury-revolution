class_name PlayerUI extends Control

@onready var player_healthbar: Control = $"Player Healthbar"
@onready var meter_progressbar: Control = $"Meter Progressbar"
@onready var coins: Control = $Coins
@onready var ammo: Control = $Ammo
@onready var coins_total: Label = $Coins/CoinsTotal

var player : Player
var tween : Tween

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	player_healthbar._initialize_healthbar(player.player_max_health)
	GameManager.connect("on_coins_changed", set_coin_text)
	
	coins_total.text =str( GameManager.total_money)

func set_coin_text():
	coins_total.text =str( GameManager.total_money)


func validate_full_meter() -> bool:
	if meter_progressbar.meter_bar.value >= meter_progressbar.meter_bar.max_value:
		return true
	return false

func validate_full_health() -> bool:
	if player_healthbar.health_bar.value >= player_healthbar.health_bar.max_value:
		return true
	return false

func animate_scale(
	node: Control, 
	offset: float = 0.5, 
	timing: float = 0.5, 
	change_color: bool = false, 
	color : Color = Color.WHITE
	) -> void:
	
	if tween:
		tween.kill()
	
	var original_scale := node.scale
	
	tween = get_tree().create_tween()
	tween.tween_property(node, "scale", original_scale + Vector2(offset, offset), timing)\
	.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var original_color: Color
	var tint : bool = change_color and node is Label and node.label_settings
	if tint:
		original_color = node.label_settings.font_color
		tween.parallel().tween_property(node, "label_settings:font_color", color, timing)\
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		

	tween.tween_property(node, "scale", original_scale, timing)
	if tint:
		tween.parallel().tween_property(node, "label_settings:font_color", original_color, timing)\
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func animate_meter(added_meter_value: float) -> void:
	if tween:
		tween.kill()
	
	tween = get_tree().create_tween()
	tween.tween_property(
		meter_progressbar.meter_bar, 
		"value", 
		meter_progressbar.meter_bar.value + added_meter_value, 
		0.2)\
	.set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
	
func animate_health(added_health_value: float) -> void:
	if tween:
		tween.kill()
	
	tween = get_tree().create_tween()
	tween.tween_property(
		player_healthbar.health_bar, 
		"value", 
		player_healthbar.health_bar.value + added_health_value, 
		0.2)\
	.set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
