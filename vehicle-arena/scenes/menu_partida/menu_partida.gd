class_name MenuPartida
extends CanvasLayer

## Menú dentro de la partida: un botón con un engranaje arriba a la derecha que abre
## un panel con:
##   - Mostrar FPS y triángulos (prende o apaga el texto de la arena)
##   - Mostrar consola (log)
##   - Seguir jugando
##   - Salir: en Práctica vuelve al menú; si sos el host termina la partida y vuelven
##     todos a la sala; si sos invitado abandonás la partida y volvés al menú.
##
## Lo crea NetworkManager como hijo de la arena, así que se borra solo con ella.
## Todo se arma por código: no hace falta una escena.
##
## En Práctica el juego se pausa mientras el panel está abierto. En multijugador
## no (los demás siguen jugando), así que conviene no quedarse mucho en el menú.

## Mismas claves que usan Opciones (menú principal), la consola y el texto de FPS
const CLAVE_FPS := "debug.fps_visible"
const CLAVE_CONSOLA := "debug.consola_visible"

const TEMA: MenuTheme = preload("res://resources/menu_inicio.tres")
## Para usar el mismo verde y estilo de botón que la partida
const JUEGO := preload("res://scenes/game/game_manager.gd")

## Tamaño del botón del engranaje (en píxeles de la pantalla base de 576 x 324)
const TAMANO_BOTON := 30.0
const MARGEN := 8.0
## Segundos que espera la confirmación de "Salir" antes de volver al texto normal
const TIEMPO_CONFIRMAR := 3.0

var _boton_menu: Button
var _fondo: ColorRect
var _panel: PanelContainer
var _boton_salir: Button
var _confirmando := false
var _pause_anterior := false
var _casillas := {}   # clave de Settings -> CheckBox


func _ready() -> void:
	layer = 25   # encima del HUD y del resultado, debajo de la pantalla de carga (30)
	process_mode = Node.PROCESS_MODE_ALWAYS   # tiene que andar aunque el juego esté en pausa
	_crear_boton_menu()
	_crear_panel()
	_cerrar()


func _exit_tree() -> void:
	# Si la arena se borra con el menú abierto en Práctica, no dejar el juego pausado
	if _panel != null and _panel.visible and _en_practica():
		get_tree().paused = _pause_anterior


func _unhandled_input(event: InputEvent) -> void:
	# Escape (en la PC) abre y cierra el menú
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		_alternar()
		get_viewport().set_input_as_handled()


# ---- Abrir y cerrar -----------------------------------------------------------

func _alternar() -> void:
	if _panel.visible:
		_cerrar()
	else:
		_abrir()


func _abrir() -> void:
	_actualizar_boton_salir()
	_fondo.show()
	_panel.show()
	_boton_menu.hide()
	if _en_practica():
		_pause_anterior = get_tree().paused
		get_tree().paused = true


func _cerrar() -> void:
	var estaba_abierto := _panel.visible
	_fondo.hide()
	_panel.hide()
	_boton_menu.show()
	_confirmando = false
	if estaba_abierto and _en_practica():
		get_tree().paused = _pause_anterior


# ---- Salir --------------------------------------------------------------------

func _al_tocar_salir() -> void:
	# Primer toque: pide confirmación (así no se sale nadie por accidente)
	if not _confirmando:
		_confirmando = true
		_boton_salir.text = "¿Seguro? Tocá de nuevo"
		await get_tree().create_timer(TIEMPO_CONFIRMAR, true).timeout
		if is_instance_valid(_boton_salir) and _confirmando:
			_confirmando = false
			_actualizar_boton_salir()
		return
	# Segundo toque: salir de verdad
	_cerrar()
	NetworkManager.abandonar_partida()


func _actualizar_boton_salir() -> void:
	if _en_practica():
		_boton_salir.text = "Salir al menú"
	elif GDSync.is_host():
		_boton_salir.text = "Terminar partida (todos a la sala)"
	else:
		_boton_salir.text = "Abandonar partida"


func _en_practica() -> bool:
	return NetworkManager.en_practica()


# ---- Interfaz -----------------------------------------------------------------

func _crear_boton_menu() -> void:
	_boton_menu = Button.new()
	_boton_menu.name = "BotonMenu"
	_boton_menu.focus_mode = Control.FOCUS_NONE
	_boton_menu.custom_minimum_size = Vector2(TAMANO_BOTON, TAMANO_BOTON)
	_boton_menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_boton_menu.offset_left = -MARGEN - TAMANO_BOTON
	_boton_menu.offset_right = -MARGEN
	_boton_menu.offset_top = MARGEN
	_boton_menu.offset_bottom = MARGEN + TAMANO_BOTON
	# Verde neón, igual que "Volver a la sala" y los carteles de la partida
	JUEGO.estilo_boton_verde(_boton_menu)
	_boton_menu.pressed.connect(_abrir)
	add_child(_boton_menu)

	var dibujo := _Engranaje.new()
	dibujo.color = JUEGO.VERDE_NEON
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dibujo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boton_menu.add_child(dibujo)


func _crear_panel() -> void:
	# Fondo oscuro que tapa toda la pantalla: así los toques no llegan al juego
	_fondo = ColorRect.new()
	_fondo.color = Color(0, 0, 0, 0.5)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fondo.gui_input.connect(func(event: InputEvent):
		# Tocar afuera del panel lo cierra
		var toque := event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed
		var clic := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
		if toque or clic:
			_cerrar())
	add_child(_fondo)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", TEMA.panel_stylebox())
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(220, 0)
	add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)

	var titulo := Label.new()
	titulo.text = "Menú"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", TEMA.heading_font_size)
	titulo.add_theme_color_override("font_color", TEMA.accent)
	col.add_child(titulo)

	_agregar_casilla(col, "Mostrar FPS y triángulos", CLAVE_FPS)
	_agregar_casilla(col, "Mostrar consola (log)", CLAVE_CONSOLA)

	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 4)
	col.add_child(espacio)

	var seguir := Button.new()
	seguir.text = "Seguir jugando"
	seguir.focus_mode = Control.FOCUS_NONE
	TEMA.apply_to_button(seguir)
	seguir.pressed.connect(_cerrar)
	col.add_child(seguir)

	_boton_salir = Button.new()
	_boton_salir.focus_mode = Control.FOCUS_NONE
	TEMA.apply_to_button(_boton_salir)
	_boton_salir.pressed.connect(_al_tocar_salir)
	col.add_child(_boton_salir)


## Una fila con texto y casilla. El valor se guarda en Settings (queda entre sesiones)
## y lo escuchan la consola y el texto de FPS.
func _agregar_casilla(padre: Container, texto: String, clave: String) -> void:
	var settings := get_node_or_null("/root/Settings")
	var casilla := CheckBox.new()
	casilla.text = texto
	casilla.focus_mode = Control.FOCUS_NONE
	casilla.add_theme_font_size_override("font_size", TEMA.button_font_size)
	casilla.add_theme_color_override("font_color", TEMA.text)
	casilla.add_theme_color_override("font_hover_color", TEMA.accent_hover)
	casilla.add_theme_color_override("font_pressed_color", TEMA.text)
	TEMA.apply_to_checkbox(casilla)
	if settings != null:
		casilla.button_pressed = bool(settings.get_value(clave, false))
		casilla.toggled.connect(func(activo: bool): settings.set_value(clave, activo))
		_casillas[clave] = casilla
		# Si cambia desde otro lado (F1, Opciones), la casilla se actualiza sola
		if not settings.setting_changed.is_connected(_al_cambiar_opcion):
			settings.setting_changed.connect(_al_cambiar_opcion)
	padre.add_child(casilla)


func _al_cambiar_opcion(clave: String, valor) -> void:
	var casilla: CheckBox = _casillas.get(clave)
	if casilla != null:
		casilla.set_pressed_no_signal(bool(valor))


## Dibuja un engranaje simple (círculo con dientes y agujero en el medio).
class _Engranaje extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		var centro := size / 2.0
		var radio := minf(size.x, size.y) * 0.26
		var dientes := 8
		for i in dientes:
			var angulo := TAU * i / dientes
			var dir := Vector2.from_angle(angulo)
			var lado := dir.orthogonal()
			var ancho := radio * 0.38
			var base := centro + dir * radio * 0.8
			var punta := centro + dir * radio * 1.45
			draw_colored_polygon(PackedVector2Array([
				base - lado * ancho, base + lado * ancho,
				punta + lado * ancho * 0.75, punta - lado * ancho * 0.75]), color)
		draw_circle(centro, radio, color)
		draw_circle(centro, radio * 0.45, Color(0.02, 0.05, 0.06, 1.0))   # agujero
