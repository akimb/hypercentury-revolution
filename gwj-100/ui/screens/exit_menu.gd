extends Control


func _on_back_pressed() -> void:
	SoundBus.close_button.play()
	get_parent_control().swap_screens(get_parent_control().main_menu)


func _on_quit_pressed() -> void:
	get_tree().quit()
