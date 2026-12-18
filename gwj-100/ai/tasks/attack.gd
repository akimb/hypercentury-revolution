extends LimboState

var shoot_time := 0.0
var shoot_once := true

func _enter() -> void:
	shoot_once = true
	agent.velocity.x = 0.0
	agent.velocity.z = 0.0
	agent.anim_player.play("walk_to_shoot", 0.5)
	shoot_time = agent.shooting_delay_time

func _update(delta: float) -> void:
	if not agent.player_in_range and not shoot_once:
		agent.switch_to(self, agent.chase)
	
	shoot_time -= delta
	if shoot_time <= 0.0:
		shoot_time += agent.shooting_delay_time
		shoot_at_player()

func shoot_at_player() -> void:
	if not agent.enemy_projectile:
		return
	agent.anim_player.play("shoot", 0.5)
	var b := agent.enemy_projectile.instantiate() as Node3D
	b.global_transform = agent.bullet_spawner.global_transform
	b.shooter = agent
	agent.get_tree().current_scene.add_child(b)
	shoot_once = false
	
