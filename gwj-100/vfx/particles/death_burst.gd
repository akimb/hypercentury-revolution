class_name DeathBurst extends Node3D

const BOOM := preload("uid://baohiquro01fy")
const COLOR := Color("#3FB8FF")
const SMOKE_TIME := 1.5

@onready var flash: MeshInstance3D = $"Blast Flash"
@onready var wave: MeshInstance3D = $Shockwave
@onready var debris: CPUParticles3D = $Debris
@onready var smoke: CPUParticles3D = $Smoke

func _ready() -> void:
	var boom := BOOM.instantiate() as Base_Explosion
	boom.radius = 0.8
	boom.duration = 0.45
	boom.damage = 0.0
	boom.set_color(COLOR)
	add_child(boom)
	boom.damage_area.collision_mask = 0

	debris.restart()
	for p in [[flash, 2.5, 0.25], [wave, 4.0, 0.4]]:
		var m: MeshInstance3D = p[0]
		var t := create_tween().set_parallel()
		t.tween_property(m, "scale", Vector3.ONE * p[1], p[2]).from(Vector3.ONE * p[1] * 0.15)\
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.tween_property(m, "transparency", 1.0, p[2]).from(0.0)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(m.hide)

	smoke.emitting = true
	await get_tree().create_timer(SMOKE_TIME, false).timeout
	smoke.emitting = false
	await get_tree().create_timer(maxf(smoke.lifetime, debris.lifetime), false).timeout
	queue_free()
