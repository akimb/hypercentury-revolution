extends Node

#@export var next_scene : PackedScene
@export var scenes : Array[PackedScene] = []
@export var instatiated_scenes : Array[PackedScene] = []
@export var materials : Array[Resource] = []

var finished_instantiating_scenes : bool = false
var finished_loading_materials : bool = false

func _ready() -> void:
	_instantiate_scenes()

#func _process(_delta: float) -> void:
#	if finished_instantiating_scenes and finished_loading_materials:
#		get_tree().change_scene_to_packed(next_scene)

func _instantiate_scenes() -> void:
	for scene in instatiated_scenes:
		var spawned := scene.instantiate()
		add_child(spawned)
		print("loaded " + spawned.name)
	finished_instantiating_scenes = true
