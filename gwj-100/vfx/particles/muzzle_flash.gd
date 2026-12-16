class_name MuzzleFlash extends Node3D

@export var flip_direction : bool = false

func _ready() -> void:
	for child in get_children():
		if child is GPUParticles3D:
			child.one_shot = true

func _physics_process(_delta: float) -> void:
	if flip_direction:
		global_basis.z = get_parent().global_basis.z
	else:
		global_basis.z = -get_parent().global_basis.z

func play_muzzle_flash() -> void:
	for child in get_children():
		child.emitting = true
