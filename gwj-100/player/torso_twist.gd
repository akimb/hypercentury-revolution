class_name TorsoTwist extends SkeletonModifier3D

const FWD := &"shoot backward"
const BACK := &"shoot forward(0-8)"

@export var holder: Node3D
@export var max_deg := 45.0
@export var blend := 0.25

var amt := 0.0
var aim := Vector3.ZERO
var bones: Array[int] = []

@onready var body: Player = owner

func _ready() -> void:
	for b in ["ORG-spine.003", "DEF-spine.003"]:
		bones.append(get_skeleton().find_bone(b))
	get_skeleton().skeleton_updated.connect(_aim_gun)

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not body.animation_player:
		return
	var mid := get_viewport().get_visible_rect().size / 2.0
	var o := cam.project_ray_origin(mid)
	aim = o + cam.project_ray_normal(mid) * 100.0
	var q := PhysicsRayQueryParameters3D.create(o, aim, 0xFFFFFFFF & ~(1 << 4))
	q.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		aim = hit.position

	var d := body.global_basis.inverse() * (aim - body.global_position)
	var yaw := atan2(-d.x, -d.z)
	var ap := body.animation_player
	var cur := ap.assigned_animation
	if not body.is_spinning_attack and (cur == FWD or cur == BACK or cur == &""):
		var want := BACK if absf(yaw) > deg_to_rad(80.0 if cur == BACK else 100.0) else FWD
		if want != cur:
			ap.play(want, blend)

	var base := PI if ap.assigned_animation == BACK else 0.0
	var lim := deg_to_rad(max_deg)
	var goal := 0.0 if body.is_spinning_attack else clampf(wrapf(yaw - base, -PI, PI), -lim, lim)
	amt = lerp_angle(amt, goal, 1.0 - exp(-10.0 * delta))

func _process_modification() -> void:
	var s := get_skeleton()
	var up := (s.global_basis.inverse() * body.global_basis.y).normalized()
	var r := Basis(up, amt)
	var piv := s.get_bone_global_pose(bones[0]).origin
	for b in bones:
		var p := s.get_bone_global_pose(b)
		s.set_bone_global_pose(b, Transform3D(r * p.basis, piv + r * (p.origin - piv)))

func _aim_gun() -> void:
	var dir := aim - holder.global_position
	if body.is_spinning_attack or dir.length() < 0.2:
		return
	dir = dir.normalized()
	var up := body.global_basis.y
	holder.global_basis = Basis.looking_at(dir, up if absf(dir.dot(up)) < 0.99 else body.global_basis.z).scaled(holder.global_basis.get_scale())
