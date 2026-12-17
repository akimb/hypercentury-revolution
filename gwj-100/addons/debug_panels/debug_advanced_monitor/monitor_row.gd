extends HBoxContainer

const DEBUG_TEXT: Color = Color(0.92, 0.95, 1.0)

## Una fila "nombre ... valor" del monitor avanzado. El valor se pinta con el color que
## le pase quien lo actualiza (rojo si pasó un umbral, etc.).


@onready var _name: Label = %Name
@onready var _value: Label = %Value


## Se llama después de add_child: los %nodos recién existen con la fila en el árbol.
func setup(label_text: String) -> void:
	_name.text = label_text


func set_value(text: String, color: Color = DEBUG_TEXT) -> void:
	_value.text = text
	_value.add_theme_color_override("font_color", color)


func get_value() -> String:
	return _value.text
