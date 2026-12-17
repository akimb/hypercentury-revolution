@tool
extends EditorPlugin

## Al activar el plugin registra el autoload que monta los paneles en cualquier juego,
## sin tocar sus escenas. En builds de release cada panel se libera solo.

const AUTOLOAD_NAME: String = "DebugPanels"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, get_script().resource_path.get_base_dir() + "/debug_panels.tscn")


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)
