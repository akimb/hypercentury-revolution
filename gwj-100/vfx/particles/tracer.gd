class_name Tracer extends MeshInstance3D

@export var lifetime := 0.08
@export var width := 0.025

static var mats: Dictionary[Color, Material] = {}

func fire(from: Vector3, to: Vector3, color := Color.WHITE) -> void:
	var dir := to - from
	global_position = from + dir * 0.5
	look_at(to, Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT)
	scale = Vector3(width, width, dir.length())

	if color not in mats:
		var mat := mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		mat.albedo_color = color
		mats[color] = mat
	material_override = mats[color]

	var t := create_tween()
	t.tween_property(self, "transparency", 1.0, lifetime)
	t.tween_callback(queue_free)
