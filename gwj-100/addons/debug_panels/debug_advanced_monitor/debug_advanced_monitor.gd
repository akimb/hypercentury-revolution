extends PanelContainer

const DEBUG_BAD: Color = Color(1.0, 0.4, 0.4)
const DEBUG_DIM: Color = Color(0.92, 0.95, 1.0, 0.55)
const DEBUG_GOOD: Color = Color(0.35, 1.0, 0.65)
const DEBUG_GRAPH: Color = Color(0.25, 0.6, 1.0)
const DEBUG_GRID: Color = Color(1, 1, 1, 0.12)
const DEBUG_PHYSICS: Color = Color(1.0, 0.65, 0.25)
const DEBUG_TEXT: Color = Color(0.92, 0.95, 1.0)
const DEBUG_WARN: Color = Color(1.0, 0.85, 0.3)

## Monitor de debug completo, en secciones plegables: render, tiempos, memoria y
## escena, física, audio, sistema y herramientas (wireframe, overdraw, time scale,
## snapshot). Es autosuficiente: se instancia dentro de cualquier CanvasLayer y
## funciona solo, sin autoloads. En una build de release se libera solo; en
## debug se muestra/oculta con `toggle_key`.

@export var toggle_key: Key = KEY_F4
@export var start_visible: bool = false
## Frames por encima de este tiempo cuentan como "tirón".
@export var stutter_ms: float = 33.0
## Umbrales que pintan un valor en rojo.
@export var warn_draw_calls: int = 500
@export var warn_orphans: int = 1

## Historial de frames: alimenta el gráfico y las estadísticas (promedio, 1% low).
const Row := preload("monitor_row.gd")
const Section := preload("monitor_section.gd")
const HISTORY: int = 300
const GRAPH_SAMPLES: int = 120
const TEXT_INTERVAL: float = 0.25
const STUTTER_WINDOW_SEC: float = 10.0
const TIME_SCALES: Array[float] = [0.1, 0.5, 1.0, 2.0]
const DRIVERS: Dictionary = {
	"opengl3": "OpenGL", "opengl3_angle": "ANGLE", "opengl3_es": "GLES3",
	"d3d12": "D3D12", "vulkan": "Vulkan", "metal": "Metal",
}
const RENDERERS: Dictionary = {
	"gl_compatibility": "Compat", "forward_plus": "Forward+", "mobile": "Mobile",
}

var _frame_ms: PackedFloat32Array = PackedFloat32Array()
var _physics_ms: PackedFloat32Array = PackedFloat32Array()
var _stutters: PackedFloat64Array = PackedFloat64Array()
var _values: Dictionary[StringName, Row] = {}
var _last_usec: int = 0
## Los primeros frames (carga de la escena) son outliers que ensucian min/max/1% low.
var _warmup_frames: int = 10
var _text_timer: float = 0.0
var _viewport_rid: RID

@onready var _title: Label = %Title
@onready var _graph: Control = %Graph
@onready var _scroll: ScrollContainer = %Scroll
@onready var _content: MarginContainer = %Content
@onready var _wireframe_button: CheckButton = %WireframeButton
@onready var _overdraw_button: CheckButton = %OverdrawButton
@onready var _time_scale_row: HBoxContainer = %TimeScaleRow
@onready var _snapshot_button: Button = %SnapshotButton


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_viewport_rid = get_viewport().get_viewport_rid()
	# Hace falta generar las mallas de wireframe antes de poder usar ese modo.
	RenderingServer.set_debug_generate_wireframes(true)
	_setup()
	visible = start_visible
	_set_measuring(visible)
	_last_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	# Que cerrar el monitor no deje el juego en wireframe o en cámara lenta.
	var viewport := get_viewport()
	if viewport != null:
		viewport.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if toggle_key == KEY_NONE:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == toggle_key:
		visible = not visible
		_set_measuring(visible)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _last_usec) / 1000.0
	_last_usec = now
	if _warmup_frames > 0:
		_warmup_frames -= 1
		return
	_push(_frame_ms, frame_ms)
	_push(_physics_ms, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if frame_ms > stutter_ms:
		_stutters.append(Time.get_ticks_msec() / 1000.0)
	_graph.queue_redraw()
	_text_timer += frame_ms / 1000.0
	if _text_timer >= TEXT_INTERVAL:
		_text_timer = 0.0
		_refresh(frame_ms)


# --- Montaje --------------------------------------------------------------------

## El layout, el estilo y las secciones están en la escena; acá solo se cargan las filas
## (datos), los textos con la tecla y las conexiones.
func _setup() -> void:
	_title.text = "ADVANCED MONITOR  [%s]" % OS.get_keycode_string(toggle_key)
	_graph.draw.connect(_draw_graph)

	_add_rows(%RenderSection, [
		[&"resolution", "Resolution"], [&"renderer", "Renderer"], [&"gpu", "GPU"],
		[&"draw_calls", "Draw calls"], [&"objects", "Objects"], [&"primitives", "Primitives"],
		[&"scale", "3D scale"], [&"msaa", "MSAA"],
	])
	_add_rows(%TimingSection, [
		[&"fps", "FPS"], [&"frame", "Frame"], [&"avg", "Avg / Min / Max"], [&"low", "1% low"],
		[&"process", "Process"], [&"physics", "Physics"], [&"stutters", "Stutters (10s)"],
	])
	_add_rows(%MemorySection, [
		[&"static", "Static mem"], [&"static_peak", "Static peak"], [&"video", "Video mem"],
		[&"texture", "Texture mem"], [&"buffer", "Buffer mem"], [&"nodes", "Nodes"],
		[&"orphans", "Orphan nodes"], [&"objects_total", "Objects"], [&"resources", "Resources"],
		[&"scene", "Scene"],
	])
	_add_rows(%PhysicsSection, [
		[&"p_active", "Active objects"], [&"p_pairs", "Collision pairs"], [&"p_islands", "Islands"],
		[&"p_tps", "Ticks/sec"],
	])
	_add_rows(%AudioSection, [
		[&"a_latency", "Output latency"], [&"a_rate", "Mix rate"], [&"a_master", "Master peak"],
	])
	_add_rows(%SystemSection, [
		[&"os", "OS"], [&"cpu", "CPU"], [&"build", "Build"], [&"input", "Input device"],
	])

	_wireframe_button.toggled.connect(func(on: bool) -> void:
		_set_debug_draw(Viewport.DEBUG_DRAW_WIREFRAME, on, _overdraw_button))
	_overdraw_button.toggled.connect(func(on: bool) -> void:
		_set_debug_draw(Viewport.DEBUG_DRAW_OVERDRAW, on, _wireframe_button))
	var scale_buttons := _time_scale_row.get_children().filter(func(n: Node) -> bool: return n is Button)
	for i in mini(scale_buttons.size(), TIME_SCALES.size()):
		var factor: float = TIME_SCALES[i]
		var button := scale_buttons[i] as Button
		button.text = "x%s" % str(factor)
		button.pressed.connect(func() -> void: Engine.time_scale = factor)
	_snapshot_button.pressed.connect(_print_snapshot)

	_content.minimum_size_changed.connect(_fit_height)
	get_viewport().size_changed.connect(_fit_height)
	_fit_height.call_deferred()


func _add_rows(section: Section, rows: Array) -> void:
	var added := section.add_rows(rows)
	for key: StringName in added:
		_values[key] = added[key]


## Limita el alto del scroll a lo que queda de pantalla debajo del panel; si el contenido
## entra, el panel no ocupa de más.
func _fit_height() -> void:
	if _scroll == null or not is_instance_valid(_content):
		return
	var margin: float = 16.0
	var available: float = get_viewport_rect().size.y - global_position.y - margin \
			- 2.0 * 10.0 # márgenes internos del StyleBox
	_scroll.custom_minimum_size.y = maxf(80.0, minf(_content.get_combined_minimum_size().y, available))


# --- Actualización --------------------------------------------------------------

func _refresh(frame_ms: float) -> void:
	var viewport := get_viewport()
	var size_px: Vector2i = DisplayServer.window_get_size()
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	var driver: String = RenderingServer.get_current_rendering_driver_name()
	_put(&"resolution", "%dx%d" % [size_px.x, size_px.y])
	_put(&"renderer", "%s / %s" % [RENDERERS.get(method, method), DRIVERS.get(driver, driver)])
	_put(&"gpu", RenderingServer.get_video_adapter_name().left(24))
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_put(&"draw_calls", str(draw_calls), DEBUG_BAD if draw_calls > warn_draw_calls else DEBUG_TEXT)
	_put(&"objects", str(int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))))
	_put(&"primitives", _compact(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	_put(&"scale", "%.2f" % viewport.scaling_3d_scale)
	_put(&"msaa", "off" if viewport.msaa_3d == Viewport.MSAA_DISABLED else "x%d" % (1 << viewport.msaa_3d))

	var fps: int = int(Engine.get_frames_per_second())
	_put(&"fps", str(fps), DEBUG_GOOD if fps >= 55 else (DEBUG_WARN if fps >= 30 else DEBUG_BAD))
	_put(&"frame", "%.2f ms" % frame_ms)
	if _frame_ms.is_empty():
		return
	var sorted: PackedFloat32Array = _frame_ms.duplicate()
	sorted.sort()
	var total: float = 0.0
	for sample in sorted:
		total += sample
	_put(&"avg", "%.1f / %.1f / %.1f" % [total / sorted.size(), sorted[0], sorted[sorted.size() - 1]])
	# 1% low: FPS promedio del 1% de frames más lentos.
	@warning_ignore("integer_division")
	var worst: int = maxi(1, sorted.size() / 100)
	var worst_sum: float = 0.0
	for i in worst:
		worst_sum += sorted[sorted.size() - 1 - i]
	_put(&"low", "%.0f fps" % (1000.0 / maxf(worst_sum / worst, 0.001)))
	_put(&"process", "%.2f ms" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0))
	_put(&"physics", "%.2f ms" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0))
	var cutoff: float = Time.get_ticks_msec() / 1000.0 - STUTTER_WINDOW_SEC
	while not _stutters.is_empty() and _stutters[0] < cutoff:
		_stutters.remove_at(0)
	_put(&"stutters", str(_stutters.size()), DEBUG_WARN if _stutters.size() > 0 else DEBUG_TEXT)

	_put(&"static", _bytes(Performance.get_monitor(Performance.MEMORY_STATIC)))
	_put(&"static_peak", _bytes(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)))
	_put(&"video", _bytes(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
	_put(&"texture", _bytes(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))
	_put(&"buffer", _bytes(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)))
	_put(&"nodes", str(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))))
	var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_put(&"orphans", str(orphans), DEBUG_BAD if orphans >= warn_orphans else DEBUG_TEXT)
	_put(&"objects_total", str(int(Performance.get_monitor(Performance.OBJECT_COUNT))))
	_put(&"resources", str(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))))
	var scene: Node = get_tree().current_scene
	_put(&"scene", str(scene.name) if scene != null else "-")

	_put(&"p_active", str(int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))))
	_put(&"p_pairs", str(int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS))))
	_put(&"p_islands", str(int(Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT))))
	_put(&"p_tps", str(Engine.physics_ticks_per_second))

	_put(&"a_latency", "%.1f ms" % (Performance.get_monitor(Performance.AUDIO_OUTPUT_LATENCY) * 1000.0))
	_put(&"a_rate", "%d Hz" % int(AudioServer.get_mix_rate()))
	var peak: float = maxf(AudioServer.get_bus_peak_volume_left_db(0, 0),
		AudioServer.get_bus_peak_volume_right_db(0, 0))
	_put(&"a_master", "%.1f dB" % peak if peak > -80.0 else "silence")

	_put(&"os", "%s%s" % [OS.get_name(), " (web)" if OS.has_feature("web") else ""])
	_put(&"cpu", "%d cores" % OS.get_processor_count())
	_put(&"build", "debug + editor" if OS.has_feature("editor") else "debug")
	var pads: PackedInt32Array = Input.get_connected_joypads()
	_put(&"input", "%d gamepad(s)" % pads.size() if not pads.is_empty() else "keyboard/mouse")


## Nombre distinto de `_set` a propósito: ese es un método virtual de Object.
func _put(key: StringName, text: String, color: Color = DEBUG_TEXT) -> void:
	_values[key].set_value(text, color)


func _set_debug_draw(mode: Viewport.DebugDraw, enabled: bool, other: CheckButton) -> void:
	if enabled:
		other.set_pressed_no_signal(false)
	get_viewport().debug_draw = mode if enabled else Viewport.DEBUG_DRAW_DISABLED


func _set_measuring(enabled: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(_viewport_rid, enabled)


func _print_snapshot() -> void:
	var lines: PackedStringArray = ["[DebugAdvancedMonitor] snapshot @ %s" % Time.get_datetime_string_from_system()]
	for key: StringName in _values:
		lines.append("  %s = %s" % [key, _values[key].get_value()])
	print("\n".join(lines))


func _draw_graph() -> void:
	var rect := Rect2(Vector2.ZERO, _graph.size)
	var start: int = maxi(0, _frame_ms.size() - GRAPH_SAMPLES)
	var frames: PackedFloat32Array = _frame_ms.slice(start)
	var physics: PackedFloat32Array = _physics_ms.slice(start)
	if frames.size() < 2:
		return
	var top: float = 33.4
	for sample in frames:
		top = maxf(top, sample)
	top *= 1.1
	for ref_ms: float in [16.67, 33.33]:
		var y: float = rect.size.y - ref_ms / top * rect.size.y
		_graph.draw_line(Vector2(0, y), Vector2(rect.size.x, y), DEBUG_GRID)
	_graph.draw_polyline(_to_points(physics, rect, top), DEBUG_PHYSICS, 1.0)
	_graph.draw_polyline(_to_points(frames, rect, top), DEBUG_GRAPH, 1.5)
	_graph.draw_line(Vector2(0, rect.size.y), rect.size, DEBUG_DIM)


func _to_points(samples: PackedFloat32Array, rect: Rect2, top: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var step: float = rect.size.x / float(GRAPH_SAMPLES - 1)
	# Alineado a la derecha: mientras se llena el historial crece desde ahí.
	var offset: float = (GRAPH_SAMPLES - samples.size()) * step
	for i in samples.size():
		points.append(Vector2(offset + i * step, rect.size.y - samples[i] / top * rect.size.y))
	return points


func _push(buffer: PackedFloat32Array, value: float) -> void:
	buffer.append(value)
	if buffer.size() > HISTORY:
		buffer.remove_at(0)


static func _bytes(bytes: float) -> String:
	var mb: float = bytes / 1048576.0
	return "%.2f GB" % (mb / 1024.0) if mb >= 1024.0 else "%.0f MB" % mb


static func _compact(value: float) -> String:
	return "%.1fk" % (value / 1000.0) if value >= 1000.0 else str(int(value))
