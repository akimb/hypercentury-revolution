extends Node3D
@onready var shop_ui: Control = $"Shop UI"

var shop_weapons = GameManager.unowned()

func _ready() -> void:
	shop_ui.hide()
	pass


func _process(_delta: float) -> void:
	pass
