class_name TutorialDoor extends MeshInstance3D

var tween : Tween

var opened := false

func _open_door() -> void:
	if opened:
		return
	
	if tween:
		tween.kill()

	opened = true
	tween = get_tree().create_tween()
	tween.tween_property(self, "global_position:y", 10.0, 1.0)
