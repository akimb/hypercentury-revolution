class_name PlayerUI extends Control

@onready var player_healthbar: Control = $"Player Healthbar"
@onready var meter_progressbar: Control = $"Meter Progressbar"
@onready var coins: Control = $Coins
@onready var ammo: Control = $Ammo
@onready var weapon_wheel: Control = $"Weapon Wheel"
@onready var level_timer: Control = $"Level Timer"
@onready var coins_total: Label = $Coins/CoinsTotal
@onready var spin_combo_label: Label = $SpinComboLabel
@onready var combo_fire: Panel = $ComboFire
@onready var spin_combo_bar: ProgressBar = $SpinComboBar
@onready var spam_label: Label = $SpinComboBar/SpamLabel
@onready var timer_countdown: Label = $"Level Timer/Timer Countdown"

var player : Player
var tween : Tween
var combo_tween : Tween
var bar_tween : Tween
var scale_tween : Tween
var flash_tween : Tween

var gain: Label
var fade: Tween
var beep: AudioStreamPlayer
var pending := 0
var pending_start := 0
var idle := 0.0
var tick := 0.0

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	player_healthbar._initialize_healthbar(player.player_max_health)
	GameManager.connect("on_coins_changed", set_coin_text)
	GameManager.update_timer.connect(_display_time_left)

	coins_total.text = str( GameManager.total_money)

	gain = coins_total.duplicate()
	coins_total.add_child(gain)
	gain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gain.offset_top = 34.0
	gain.offset_bottom = 34.0
	gain.hide()
	GameManager.money_gained.connect(_on_money_gained)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var n := 700
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := sin(TAU * 660.0 * i / 22050.0) * (1.0 - float(i) / n) * 0.35
		data.encode_s16(i * 2, int(v * 32767.0))
	wav.data = data
	beep = AudioStreamPlayer.new()
	beep.stream = wav
	beep.bus = &"UI SFX"
	beep.max_polyphony = 4
	add_child(beep)

	player.spin_combo_changed.connect(on_spin_combo_changed)
	player.spin_progress_changed.connect(on_spin_progress_changed)
	spin_combo_label.hide()
	combo_fire.hide()
	spin_combo_bar.hide()

	spam_label.pivot_offset_ratio = Vector2(0.5, 0.5)
	# pulse loops twice for every wiggle, so they're separate tweens
	var pulse := create_tween().set_loops()
	pulse.tween_property(spam_label, "scale", Vector2.ONE * 1.15, 0.12).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(spam_label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)
	var wiggle := create_tween().set_loops()
	wiggle.tween_property(spam_label, "rotation", deg_to_rad(4.0), 0.24).set_trans(Tween.TRANS_SINE)
	wiggle.tween_property(spam_label, "rotation", deg_to_rad(-4.0), 0.24).set_trans(Tween.TRANS_SINE)

func on_spin_progress_changed(progress: float) -> void:
	if bar_tween:
		bar_tween.kill()
	bar_tween = create_tween()
	bar_tween.tween_property(spin_combo_bar, "value", progress, 0.08)

	# flash blue on every press so you know it counted
	if flash_tween:
		flash_tween.kill()
	flash_tween = create_tween()
	flash_tween.tween_property(spam_label, "self_modulate", Color(0.59, 0.87, 1.0), 0.03)
	flash_tween.tween_property(spam_label, "self_modulate", Color.WHITE, 0.15)

func on_spin_combo_changed(combo: int, window: float) -> void:
	if combo_tween:
		combo_tween.kill()
	if combo <= 0:
		combo_tween = create_tween().set_parallel()
		combo_tween.tween_property(spin_combo_label, "modulate:a", 0.0, 0.3)
		combo_tween.tween_property(spin_combo_bar, "modulate:a", 0.0, 0.3)

		combo_tween.tween_property(combo_fire.material, "shader_parameter/ball_size", 0.01, 0.3)
		combo_tween.chain().tween_callback(func() -> void:
			spin_combo_label.hide()
			combo_fire.hide()
			spin_combo_bar.hide()
		)
		return

	spin_combo_label.show()
	combo_fire.show()
	spin_combo_bar.show()
	spin_combo_label.modulate.a = 1.0
	spin_combo_bar.modulate.a = 1.0
	if bar_tween:
		bar_tween.kill()

	if combo >= player.spin_max_combo:
		spin_combo_bar.value = 1.0
	else:
		spin_combo_bar.value = 0.0
	spam_label.visible = combo < player.spin_max_combo

	spin_combo_label.text = str(combo) + "x"
	spin_combo_label.pivot_offset = spin_combo_label.size / 2.0

	var label_mat: ShaderMaterial = spin_combo_label.material
	var fire_mat: ShaderMaterial = combo_fire.material
	var h: float = spin_combo_label.size.y
	label_mat.set_shader_parameter("label_height", h)

	var font: Font = spin_combo_label.label_settings.font
	var font_size: int = spin_combo_label.label_settings.font_size
	var text_top: float = (h - font.get_height(font_size)) / 2.0
	var baseline: float = text_top + font.get_ascent(font_size)
	var full: float = 1.0 - text_top / h
	var empty: float = 1.0 - baseline / h

	var t: float = float(combo - 1.0) / (player.spin_max_combo - 1)
	if combo == 1:
		fire_mat.set_shader_parameter("ball_size", 0.01)

	combo_tween = create_tween().set_parallel()

	combo_tween.tween_property(label_mat, "shader_parameter/fill", empty, window).from(full)
	combo_tween.tween_property(fire_mat, "shader_parameter/ball_size", lerp(0.5, 1.2, t), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


	if scale_tween:
		scale_tween.kill()
	spin_combo_label.scale = Vector2.ONE * lerp(1.3, 2.2, t)

	spin_combo_label.rotation = deg_to_rad(randf_range(-10.0, 10.0))
	scale_tween = create_tween()
	scale_tween.tween_property(spin_combo_label, "scale", Vector2.ONE * 0.9, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	scale_tween.tween_property(spin_combo_label, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func show_trick(text: String, money: int) -> void:
	##animate trick text
	
	pass

func set_coin_text():
	coins_total.text = str(GameManager.total_money - pending)

func _on_money_gained(amount: int) -> void:
	if fade:
		fade.kill()
	pending += amount
	pending_start = pending
	idle = 0.0
	gain.text = "+" + str(pending)
	gain.horizontal_alignment = coins_total.horizontal_alignment
	gain.modulate.a = 1.0
	gain.show()
	set_coin_text()

func _process(delta: float) -> void:
	if pending <= 0:
		return
	idle += delta
	if idle < 1.2:
		return
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.03
	pending = maxi(pending - maxi(1, ceili(pending_start / 25.0)), 0)
	beep.pitch_scale = lerpf(1.0, 2.2, 1.0 - float(pending) / pending_start)
	beep.play()
	set_coin_text()
	gain.text = "+" + str(pending)
	if pending == 0:
		fade = create_tween()
		fade.tween_property(gain, "modulate:a", 0.0, 0.25)
		fade.tween_callback(gain.hide)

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

func _display_time_left(time_left : float) -> void:
	timer_countdown.text = str("%.2f" % time_left)
