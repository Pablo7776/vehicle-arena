extends Label

## FPS, triángulos y draw calls (arriba a la izquierda de la arena).
## Se prende y se apaga desde el menú de la partida (engranaje, arriba a la derecha):
## "Mostrar FPS y triángulos". Queda guardado entre sesiones. Arranca apagado.

const CLAVE_FPS := "debug.fps_visible"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # que se siga viendo con el menú abierto en Práctica
	var settings := get_node_or_null("/root/Settings")
	_mostrar(settings != null and bool(settings.get_value(CLAVE_FPS, false)))
	if settings != null:
		settings.setting_changed.connect(_al_cambiar_opcion)


func _al_cambiar_opcion(clave: String, valor) -> void:
	if clave == CLAVE_FPS:
		_mostrar(bool(valor))


func _mostrar(activo: bool) -> void:
	visible = activo
	set_process(activo)


func _process(_delta):
	var prim = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	text = "FPS: %d\nTriángulos: %d\nDraw calls: %d" % [Engine.get_frames_per_second(), prim, calls]
