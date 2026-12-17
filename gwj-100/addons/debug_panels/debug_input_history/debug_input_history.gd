extends PanelContainer

## Panel de debug (F2): historial de los últimos inputs. Si el mismo input se
## repite seguido se colapsa en una sola fila ("W", "W x2", "W x3"...).
## Va en la columna derecha del HUD, apilado con DebugStats (F3). Registra
## siempre, aunque esté oculto, así al abrirlo ya hay historial. Oculto no ocupa
## lugar en la columna.
## El checkbox "Glifos" cambia el texto de cada fila por el icono del input
## (autoload InputIconManager, opcional) cuando el input está mapeado; si no, queda
## el texto. Sin ese autoload el checkbox se oculta.

const Row := preload("history_row.gd")

@export var toggle_key: Key = KEY_F2
const MAX_ENTRIES: int = 10

# Cada entrada: {"label": String, "count": int, "action_id": String,
# "platform": String, "joy_button": int}. La más nueva va al final. La plataforma se fija al
# registrar, así un input de teclado no cambia de icono si después se usa un mando.
var _entries: Array[Dictionary] = []
var _use_glyphs: bool = true
var _rows: Array[Row] = []
## Null si el juego no tiene el autoload: el panel muestra solo texto.
var _icons: Node

@export var row_scene: PackedScene

@onready var _title: Label = %Title
@onready var _glyph_check: CheckBox = %GlyphCheck
@onready var _rows_box: VBoxContainer = %Rows


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	# Sigue vivo en pausa: sirve justamente para ver qué se apretó.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_icons = get_node_or_null(^"/root/InputIconManager")
	_setup()
	visible = false
	_refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == toggle_key:
		visible = not visible
		get_viewport().set_input_as_handled()
		return
	var label := _label_for(event)
	if not label.is_empty():
		_record(label, _glyph_info_for(event))


## El layout y el estilo están en la escena; acá solo van los textos dinámicos y las filas.
func _setup() -> void:
	_title.text = "%s  [%s]" % ["Input history", OS.get_keycode_string(toggle_key)]
	_glyph_check.visible = _icons != null
	_glyph_check.button_pressed = _use_glyphs
	_glyph_check.toggled.connect(_on_glyphs_toggled)
	for i in MAX_ENTRIES:
		var row := row_scene.instantiate() as Row
		_rows_box.add_child(row)
		_rows.append(row)


## Devuelve "" para eventos que no son una pulsación (soltar, eco, movimiento).
func _label_for(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		return OS.get_keycode_string(event.physical_keycode)
	if event is InputEventMouseButton and event.pressed:
		return "Mouse %d" % event.button_index
	if event is InputEventJoypadButton and event.pressed:
		return "Pad %d" % event.button_index
	return ""


## Qué icono le toca a un evento: action_id del mapa y plataforma del
## dispositivo que lo generó. action_id vacío = sin icono (se muestra texto).
func _glyph_info_for(event: InputEvent) -> Dictionary:
	if _icons == null:
		return {"action_id": "", "platform": "", "joy_button": -1}
	var is_pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	return {
		"action_id": _icons.get_action_id_for_event(event),
		"platform": _icons.get_gamepad_platform_id() if is_pad else "keyboard",
		# Botones de mando: se muestra el botón físico, no la acción contextual.
		"joy_button": event.button_index if event is InputEventJoypadButton else -1,
	}


func _on_glyphs_toggled(pressed: bool) -> void:
	_use_glyphs = pressed
	_refresh()


func _record(label: String, glyph_info: Dictionary) -> void:
	if not _entries.is_empty() and _entries[-1]["label"] == label:
		_entries[-1]["count"] += 1
	else:
		_entries.append({
			"label": label,
			"count": 1,
			"action_id": glyph_info["action_id"],
			"platform": glyph_info["platform"],
			"joy_button": glyph_info["joy_button"],
		})
		if _entries.size() > MAX_ENTRIES:
			_entries.pop_front()
	_refresh()


func _refresh() -> void:
	if _rows.is_empty():
		return
	# Más reciente arriba.
	for row in MAX_ENTRIES:
		var index: int = _entries.size() - 1 - row
		if index < 0:
			_rows[row].clear()
			continue
		var entry := _entries[index]
		var glyph: Texture2D = null
		if _use_glyphs and _icons != null:
			if entry["joy_button"] >= 0:
				glyph = _icons.get_joy_button_texture(entry["joy_button"], entry["platform"])
			elif not entry["action_id"].is_empty():
				glyph = _icons.get_icon_texture(entry["action_id"], entry["platform"])
		_rows[row].show_entry(entry["label"], glyph, entry["count"])
