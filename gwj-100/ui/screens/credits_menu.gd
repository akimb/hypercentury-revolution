extends Control


func _on_credits_back_button_pressed() -> void:
	SoundBus.close_button.play()
	get_parent_control().swap_screens(get_parent_control().main_menu)
