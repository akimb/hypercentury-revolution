extends PanelContainer

const DEBUG_BAD: Color = Color(1.0, 0.4, 0.4)
const DEBUG_DIM: Color = Color(0.92, 0.95, 1.0, 0.55)
const DEBUG_GOOD: Color = Color(0.35, 1.0, 0.65)
const DEBUG_GRAPH: Color = Color(0.25, 0.6, 1.0)
const DEBUG_GRID: Color = Color(1, 1, 1, 0.12)
const DEBUG_WARN: Color = Color(1.0, 0.85, 0.3)

## Panel de estadísticas de debug: resolución, driver gráfico, memoria, FPS,
## tiempo de GPU y un gráfico del intervalo entre frames. Es autosuficiente:
## alcanza con instanciar la escena adentro de cualquier CanvasLayer (el HUD) y
## funciona solo, sin autoloads ni otros nodos. En una build de release se
## libera solo; en debug se muestra/oculta con `toggle_key`.

## Tecla que lo muestra/oculta (0 = sin atajo).
@export var toggle_key: Key = KEY_F3
@export var start_visible: bool = false

const GRAPH_SAMPLES: int = 120
## Cada cuánto se refrescan los textos (el gráfico se actualiza en cada frame).
const TEXT_INTERVAL: float = 0.2
const RENDERERS: Dictionary = {
	"gl_compatibility": "Compat", "forward_plus": "Forward+", "mobile": "Mobile",
}
const DRIVERS: Dictionary = {
	"opengl3": "OpenGL", "opengl3_angle": "ANGLE", "opengl3_es": "GLES3",
	"d3d12": "D3D12", "vulkan": "Vulkan", "metal": "Metal",
}

var _samples: PackedFloat32Array = PackedFloat32Array()
var _last_usec: int = 0
var _text_timer: float = 0.0
var _viewport_rid: RID

@onready var _title: Label = %Title
@onready var _resolution_label: Label = %ResolutionLabel
@onready var _renderer_label: Label = %RendererLabel
@onready var _driver_label: Label = %DriverLabel
@onready var _memory_label: Label = %MemoryLabel
@onready var _fps_value: Label = %FpsValue
@onready var _gpu_value: Label = %GpuValue
@onready var _frame_value: Label = %FrameValue
@onready var _graph: Control = %Graph


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	# Por encima de todo y vivo en pausa: sirve justamente para mirar los tirones.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_viewport_rid = get_viewport().get_viewport_rid()
	_samples.resize(GRAPH_SAMPLES)
	_samples.fill(0.0)
	_setup()
	visible = start_visible
	_set_measuring(visible)
	_last_usec = Time.get_ticks_usec()
	_refresh_static()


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
	_samples.remove_at(0)
	_samples.append(frame_ms)
	_graph.queue_redraw()
	_text_timer += frame_ms / 1000.0
	if _text_timer >= TEXT_INTERVAL:
		_text_timer = 0.0
		_refresh_dynamic(frame_ms)


## El layout y el estilo están en la escena; acá solo el título con la tecla y el gráfico.
func _setup() -> void:
	_title.text = "FastDebugMonitor  [%s]" % OS.get_keycode_string(toggle_key)
	_graph.draw.connect(_draw_graph)


## Lo que no cambia entre frames (o cambia solo al redimensionar la ventana).
func _refresh_static() -> void:
	var method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	_renderer_label.text = RENDERERS.get(method, method)
	var driver: String = RenderingServer.get_current_rendering_driver_name()
	_driver_label.text = DRIVERS.get(driver, driver)


func _refresh_dynamic(frame_ms: float) -> void:
	var size_px: Vector2i = DisplayServer.window_get_size()
	_resolution_label.text = "%dx%d" % [size_px.x, size_px.y]
	var video_mem: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	_driver_label.text = "%s: %s" % [
		DRIVERS.get(RenderingServer.get_current_rendering_driver_name(),
			RenderingServer.get_current_rendering_driver_name()), _format_bytes(video_mem)]
	_memory_label.text = "App: %s" % _format_bytes(OS.get_static_memory_usage())
	var fps: float = Engine.get_frames_per_second()
	_fps_value.text = "%.2f" % fps
	_fps_value.add_theme_color_override("font_color",
		DEBUG_GOOD if fps >= 55 else (DEBUG_WARN if fps >= 30 else DEBUG_BAD))
	var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(_viewport_rid)
	# El renderer Compatibility no mide GPU: queda en 0.
	_gpu_value.text = "%.2fms" % gpu_ms if gpu_ms > 0.0 else "n/a"
	_frame_value.text = "%.2fms" % frame_ms


func _set_measuring(enabled: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(_viewport_rid, enabled)


func _draw_graph() -> void:
	var rect := Rect2(Vector2.ZERO, _graph.size)
	var peak: float = 33.4
	for sample in _samples:
		peak = maxf(peak, sample)
	var top: float = peak * 1.1
	# Líneas de referencia: 60 y 30 FPS.
	for ref_ms: float in [16.67, 33.33]:
		var y: float = rect.size.y - ref_ms / top * rect.size.y
		_graph.draw_line(Vector2(0, y), Vector2(rect.size.x, y), DEBUG_GRID)
	var points := PackedVector2Array()
	var step: float = rect.size.x / float(GRAPH_SAMPLES - 1)
	for i in GRAPH_SAMPLES:
		points.append(Vector2(i * step, rect.size.y - _samples[i] / top * rect.size.y))
	_graph.draw_polyline(points, DEBUG_GRAPH, 1.5)
	_graph.draw_line(Vector2(0, rect.size.y), rect.size, DEBUG_DIM)


static func _format_bytes(bytes: float) -> String:
	var mb: float = bytes / 1048576.0
	return "%.2fGB" % (mb / 1024.0) if mb >= 1024.0 else "%.0fMB" % mb
