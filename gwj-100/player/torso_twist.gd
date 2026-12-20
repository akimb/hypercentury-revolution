class_name TorsoTwist extends SkeletonModifier3D

const FWD := &"shoot backward"
const BACK := &"shoot forward(0-8)"

@export var holder: Node3D
@export var max_twist := 45.0
@export var blend := 0.25

var twist := 0.0
var tilt := 0.0
var facing := 0.0
var aim := Vector3.ZERO
var bones: Array[int] = []

@onready var body: Player = owner

func _ready() -> void:
	var skel := get_skeleton()
	bones.append(skel.find_bone("ORG-spine.003"))
	bones.append(skel.find_bone("DEF-spine.003"))
	skel.skeleton_updated.connect(_aim_gun)

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not body.animation_player:
		return

	var mid := get_viewport().get_visible_rect().size / 2.0
	var from := cam.project_ray_origin(mid)
	var look := cam.project_ray_normal(mid)
	var skip := look.dot(body.global_position - from) - 1.0
	if skip > 0.0:
		from += look * skip
	aim = from + look * 100.0

	var q := PhysicsRayQueryParameters3D.create(from, aim)
	q.collision_mask = 0xFFFFFFFF & ~(1 << 4) & ~(1 << 1)
	q.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		aim = hit.position

	var local := body.global_basis.inverse() * (aim - body.global_position)
	var yaw := atan2(-local.x, -local.z)
	var pitch := asin(clampf((body.global_basis.inverse() * look).normalized().y, -1.0, 1.0))

	var anim := body.animation_player
	var cur := anim.assigned_animation
	if body.is_spinning_attack:
		if cur != &"spin":
			anim.play(&"spin", blend)
	elif cur in [FWD, BACK, &"spin", &""]:
		var limit := 80.0 if cur == BACK else 100.0
		var want := BACK if absf(yaw) > deg_to_rad(limit) else FWD
		if want != cur:
			anim.play(want, blend)

	facing = PI if anim.assigned_animation == BACK else 0.0

	var goal_twist := 0.0
	var goal_tilt := 0.0
	if not body.is_spinning_attack:
		var max_t := deg_to_rad(max_twist)
		goal_twist = clampf(wrapf(yaw - facing, -PI, PI), -max_t, max_t)
		goal_tilt = clampf(pitch * 0.5, deg_to_rad(-25.0), deg_to_rad(25.0))

	var w := 1.0 - exp(-10.0 * delta)
	twist = lerp_angle(twist, goal_twist, w)
	tilt = lerpf(tilt, goal_tilt, w)

func _process_modification() -> void:
	var skel := get_skeleton()
	var to_skel := skel.global_basis.inverse() * body.global_basis
	var ang := facing + twist
	var fwd := Vector3(-sin(ang), 0.0, -cos(ang))
	var up := (to_skel * Vector3.UP).normalized()
	var side := (to_skel * fwd.cross(Vector3.UP)).normalized()
	var rot := Basis(side, tilt) * Basis(up, twist)

	var pivot := skel.get_bone_global_pose(bones[0]).origin
	for b in bones:
		var pose := skel.get_bone_global_pose(b)
		pose.basis = rot * pose.basis
		pose.origin = pivot + rot * (pose.origin - pivot)
		skel.set_bone_global_pose(b, pose)

func _aim_gun() -> void:
	if not is_inside_tree() or body.is_spinning_attack:
		return
	var dir := aim - holder.global_position
	if dir.length() < 0.2:
		return

	var b := body.global_basis.orthonormalized()
	var local := b.inverse() * dir.normalized()
	var ang := facing + twist
	var yaw := ang + clampf(wrapf(atan2(-local.x, -local.z) - ang, -PI, PI), deg_to_rad(-50.0), deg_to_rad(50.0))
	var pitch := clampf(asin(clampf(local.y, -1.0, 1.0)), deg_to_rad(-40.0), deg_to_rad(40.0))

	dir = b * Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	holder.global_basis = Basis.looking_at(dir, b.y).scaled(holder.global_basis.get_scale())
