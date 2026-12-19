class_name Pickup extends Node3D

enum PICKUP_TYPE {
	HEALTH,
	AMMO,
	METER
}

@export var pickup_type : PICKUP_TYPE
@export var model: PackedScene
@export var health_fill_factor := 0.15
@export var meter_fill_value := 10.0
@export var min_blink_interval := 0.05
@export var max_blink_interval := 0.4
@export var lifetime := 20.0
@export var rotation_speed := 50.0

@onready var item_positioner: Marker3D = $"Item Positioner"
@onready var descriptor: Label3D = $Descriptor
@onready var deletion_timer: Timer = $"Deletion Timer"

var player : Player
var tween : Tween
var _blink_timer := 0.0

const AMMO_PROP = preload("uid://chgl6dc140lel")
const HEALTH_PROP = preload("uid://b6bdsphkpotr5")
const METER_PROP = preload("uid://dxl8lb84id0d0")


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	descriptor.text = PICKUP_TYPE.keys()[pickup_type]
	
	match pickup_type:
		PICKUP_TYPE.HEALTH:
			item_positioner.add_child(HEALTH_PROP.instantiate())
		PICKUP_TYPE.AMMO:
			item_positioner.add_child(AMMO_PROP.instantiate())
		PICKUP_TYPE.METER:
			item_positioner.add_child(METER_PROP.instantiate())
	
	deletion_timer.wait_time = lifetime
	deletion_timer.one_shot = true
	deletion_timer.start(lifetime)

func _process(delta: float) -> void:
	_process_lifetime(delta)
	_spin(delta)

func _process_lifetime(delta: float) -> void:
	if deletion_timer.is_stopped():
		return

	var half := deletion_timer.wait_time * 0.5
	var remaining := deletion_timer.time_left

	if remaining > half:
		visible = true
		return

	var progress := 1.0 - (remaining / half)
	var interval := lerpf(max_blink_interval, min_blink_interval, progress * progress)

	_blink_timer += delta
	if _blink_timer >= interval:
		_blink_timer = 0.0
		visible = not visible

func _spin(delta: float) -> void:
	item_positioner.rotation_degrees.y += delta * rotation_speed

func _apply_pickup_effect() -> void:
	SoundBus.pickup.play()
	match pickup_type:
		
		PICKUP_TYPE.HEALTH:
			if player.player_ui.validate_full_health():
				return
			var heal_amount := player.player_max_health * health_fill_factor
			player.heal(heal_amount)
			player.player_ui.animate_health(heal_amount) 
		
		PICKUP_TYPE.AMMO:
			for gun in player.weapon_holder.get_children():
				gun.replenish_ammo()
				player.animate_max_ammo()
		
		PICKUP_TYPE.METER:
			if player.player_ui.validate_full_meter():
				return
			player.build_meter(meter_fill_value)
			player.player_ui.animate_meter(meter_fill_value)
		_:
			descriptor.text = 'ERROR'

func _animate_deletion(deletion_time: float) -> void:
	if tween:
		tween.kill()
	
	tween = get_tree().create_tween()
	tween.tween_property(self, "visible", false, deletion_time)
	tween.tween_property(self, "visible", true, deletion_time)
	tween.tween_property(self, "visible", false, deletion_time)
	tween.tween_property(self, "visible", true, deletion_time)
	await tween.finished
	call_deferred("queue_free")

func _on_player_detection_body_entered(body: Node3D) -> void:
	if body is Player:
		_apply_pickup_effect()
		_animate_deletion(0.1)
