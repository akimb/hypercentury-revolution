class_name MuzzleFlash extends Node3D

func _ready() -> void:
	for child in get_children():
		if child is GPUParticles3D:
			child.one_shot = true

func _physics_process(_delta: float) -> void:
	basis.z = -get_parent().basis.z

func play_muzzle_flash() -> void:
	for child in get_children():
		child.emitting = true
