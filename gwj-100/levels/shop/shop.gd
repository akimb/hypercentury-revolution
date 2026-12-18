extends Node3D
@onready var shop_ui: Control = $"Shop UI"

var shop_weapons = GameManager.unowned()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	shop_ui.hide()
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
