class_name ElectricHit extends Node3D

@export var flash_on := false
@export var arcs_on := false
@export var big := false

const SEGS := 5
const FLICKER := 0.03

@onready var sparks: CPUParticles3D = $Sparks
@onready var flash: MeshInstance3D = $Flash
@onready var arcs: MeshInstance3D = $Arcs

var im := ImmediateMesh.new()
var dirs: Array[Vector3] = []
var s := 1.0
var age := 0.0
var flicker := 0.0

func _ready() -> void:
	s = 2.2 if big else 1.0
	sparks.restart()
	flash.visible = flash_on
	arcs.visible = arcs_on

	if flash_on:
		var sc := flash.scale
		var t := create_tween().set_parallel()
		t.tween_property(flash, "scale", sc * 1.6, 0.1 * s).from(sc * 0.6)\
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t.tween_property(flash, "transparency", 1.0, 0.1 * s).from(0.0)

	if arcs_on:
		arcs.mesh = im
		for i in (7 if big else 3):
			var d := Vector3.UP + Vector3(randf_range(-1, 1), randf_range(-0.2, 0.6), randf_range(-1, 1))
			dirs.append(d.normalized() * randf_range(0.6, 1.0))

	get_tree().create_timer(sparks.lifetime + 0.1, false).timeout.connect(queue_free)

func _process(delta: float) -> void:
	if not arcs.visible:
		return
	age += delta
	var life := 0.12 * s
	if age >= life:
		arcs.hide()
		return
	flicker -= delta
	if flicker > 0.0:
		return
	flicker = FLICKER

	var cam := get_viewport().get_camera_3d()
	if not cam:
		return
	var eye := arcs.to_local(cam.global_position)
	var reach := 0.45 * s * (1.0 - age / life)
	var w := 0.025 * s

	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for d in dirs:
		var pts: Array[Vector3] = [Vector3.ZERO]
		for i in range(1, SEGS + 1):
			var jit := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.08 * s
			pts.append(d * reach * float(i) / SEGS + jit)
		for i in SEGS:
			var a := pts[i]
			var b := pts[i + 1]
			var wa := w * (1.0 - float(i) / (SEGS + 1))
			var wb := w * (1.0 - float(i + 1) / (SEGS + 1))
			var side := (b - a).cross(eye - a).normalized()
			im.surface_add_vertex(a - side * wa)
			im.surface_add_vertex(a + side * wa)
			im.surface_add_vertex(b + side * wb)
			im.surface_add_vertex(a - side * wa)
			im.surface_add_vertex(b + side * wb)
			im.surface_add_vertex(b - side * wb)
	im.surface_end()
