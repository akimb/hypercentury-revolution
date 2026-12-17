extends VBoxContainer

## Sección plegable del monitor avanzado: cabecera con "v/>" + cuerpo. El cuerpo se llena con
## filas (`add_rows`) o con los nodos que cuelguen de la sección en la escena que la instancia
## (se mudan al cuerpo en `_ready`).

const Row := preload("monitor_row.gd")

@export var title: String = ""
@export var open: bool = false
@export var row_scene: PackedScene

@onready var _separator: HSeparator = %Separator
@onready var _header: Button = %Header
@onready var _body: VBoxContainer = %Body


func _ready() -> void:
	for child in get_children():
		if child != _separator and child != _header and child != _body:
			# reparent y no remove+add: conserva el owner, y con él los %nombres únicos.
			child.reparent(_body, false)
	_header.toggled.connect(_apply)
	_header.set_pressed_no_signal(open)
	_apply(open)


## `rows`: [[clave, nombre], ...]. Devuelve clave -> fila para que el monitor actualice los valores.
func add_rows(rows: Array) -> Dictionary[StringName, Row]:
	var result: Dictionary[StringName, Row] = {}
	for def: Array in rows:
		var row := row_scene.instantiate() as Row
		_body.add_child(row)
		row.setup(def[1])
		result[def[0]] = row
	return result


func _apply(pressed: bool) -> void:
	_body.visible = pressed
	_header.text = "%s %s" % ["v" if pressed else ">", title]
