extends LimboState

const AIR_MISS := 1.5

var shoot_time := 0.0
var shoot_once := true
var ready_at := 0

func _enter() -> void:
	shoot_once = true
	agent.velocity.x = 0.0
	agent.velocity.z = 0.0
	var anim: AnimationPlayer = agent.anim_player
	shoot_time = 0.4
	if not firing(anim):
		anim.play(&"shoot", 0.3, 0.0)
	var cooldown := (ready_at - Time.get_ticks_msec()) / 1000.0
	if cooldown > 0.0:
		shoot_time = maxf(shoot_time, cooldown)
		shoot_once = false

func _update(delta: float) -> void:
	var anim: AnimationPlayer = agent.anim_player
	if not agent.player_in_range and not shoot_once and not firing(anim):
		agent.switch_to(self, agent.chase)
		return
	
	if anim.assigned_animation == &"shoot" and not anim.is_playing():
		anim.play(&"shoot", 0.25, 0.0)
	
	shoot_time -= delta
	if shoot_time <= 0.0:
		shoot_time = agent.shooting_delay_time * randf_range(0.8, 1.2)
		ready_at = Time.get_ticks_msec() + int(shoot_time * 1000.0)
		shoot_at_player()

func firing(anim: AnimationPlayer) -> bool:
	return anim.assigned_animation == &"shoot" and anim.is_playing() and anim.get_playing_speed() > 0.0

func shoot_at_player() -> void:
	if not agent.enemy_projectile:
		return
	agent.anim_player.play(&"shoot", 0.1, 1.0)
	var b := agent.enemy_projectile.instantiate() as Node3D
	var xf: Transform3D = agent.bullet_spawner.global_transform
	var aim: Vector3 = agent.player.global_position
	if b is Projectile and b.initial_velocity != Vector3.ZERO:
		var spd: float = b.initial_velocity.length()
		var grav: Vector3 = agent.get_gravity() * b.gravity_scale
		var t := xf.origin.distance_to(aim) / spd
		for i in 2:
			aim = agent.predict(t * agent.conf)
			t = xf.origin.distance_to(aim) / spd
		aim -= 0.5 * grav * t * t
	if not agent.player.is_grounded:
		var fwd := xf.origin.direction_to(aim)
		var side := fwd.cross(Vector3.UP).normalized()
		var up := side.cross(fwd)
		aim += side * randf_range(-AIR_MISS, AIR_MISS) + up * randf_range(-AIR_MISS, AIR_MISS)
	var dir := xf.origin.direction_to(aim)
	if not dir.is_zero_approx():
		xf.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	b.global_transform = xf
	b.shooter = agent
	agent.get_tree().current_scene.add_child(b)
	shoot_once = false
	
