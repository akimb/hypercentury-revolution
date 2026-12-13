class_name MuzzleFlash extends Node3D

@onready var muzzle_plane: GPUParticles3D = $"Muzzle Plane"
@onready var muzzle_cone: GPUParticles3D = $"Muzzle Cone"
@onready var beam_flash: GPUParticles3D = $"Beam Flash"
@onready var sparks: GPUParticles3D = $Sparks


func _ready() -> void:
	muzzle_plane.one_shot = true
	muzzle_cone.one_shot = true
	beam_flash.one_shot = true
	sparks.one_shot = true

func _physics_process(_delta: float) -> void:
	basis.z = -get_parent().basis.z

func play_muzzle_flash() -> void:
	for child in get_children():
		child.emitting = true
