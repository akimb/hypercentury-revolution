extends HBoxContainer

## Una fila del historial de inputs: icono (opcional), texto del input y contador de repeticiones.

@onready var _glyph: TextureRect = %Glyph
@onready var _key: Label = %Key
@onready var _count: Label = %Count


## Con `glyph` el icono reemplaza al texto. `count` 1 no se muestra.
func show_entry(text: String, glyph: Texture2D, count: int) -> void:
	_glyph.texture = glyph
	_glyph.visible = glyph != null
	_key.text = "" if glyph != null else text
	_count.text = "" if count == 1 else "x%d" % count


func clear() -> void:
	_glyph.visible = false
	_key.text = ""
	_count.text = ""
