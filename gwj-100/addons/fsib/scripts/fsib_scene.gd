extends Control

@export_category("Settings")
@export var next_scene : PackedScene
@export var batch_size : int = 2
@export var force_warmup : bool = false
@export_category("Nodes")
@export var fsib_main : FSIB_Main
@export var label : Label
@export var label_bar : Label
@export var progress_bar : ProgressBar
@export var spawn_root : Node

@export var preload_resources : Array[Resource] = []

func _ready() -> void:
	fsib_main.status_updated.connect(_status_updated)
	fsib_main.progress_updated.connect(_progress_updated)
	fsib_main.done.connect(warmup_done)
	
	await _prewarm_resources()
	
	fsib_main.warmup(FSIB_Tools.get_all_resources(), spawn_root, batch_size, force_warmup)

func _prewarm_resources() -> void:
	for res in preload_resources:
		if res == null:
			continue

		var node : Node = null

		if res is PackedScene:
			node = res.instantiate()
		elif res is Material:
			# Materials only compile when drawn, so put them on a mesh
			var mi := MeshInstance3D.new()
			mi.mesh = SphereMesh.new()
			mi.material_override = res
			node = mi
		elif res is Mesh:
			var mi := MeshInstance3D.new()
			mi.mesh = res
			node = mi

		if node == null:
			continue

		spawn_root.add_child(node)
		_start_particles(node)

		await get_tree().process_frame
		await get_tree().process_frame
		print(node.name + " has been loaded successfully.")
		node.queue_free()

func _start_particles(root: Node) -> void:
	for n in root.find_children("*", "GPUParticles3D", true, false):
		n.emitting = true
	for n in root.find_children("*", "GPUParticles2D", true, false):
		n.emitting = true
	for n in root.find_children("*", "CPUParticles3D", true, false):
		n.emitting = true
	for n in root.find_children("*", "CPUParticles2D", true, false):
		n.emitting = true
	if "emitting" in root:
		root.emitting = true

func _status_updated(status : String) -> void:
	if label: label.text = status

func _progress_updated(done : int, overral : int) -> void:
	if progress_bar and label_bar: 
		progress_bar.value = done
		progress_bar.max_value = overral
		
		label_bar.text = "%s/%s" %[done, overral]


func warmup_done() -> void:
	label.text = "Done!"
	if next_scene:
		get_tree().change_scene_to_packed(next_scene)
