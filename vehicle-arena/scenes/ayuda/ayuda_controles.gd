extends Control

## Cartel "Cómo se juega": explica los controles del celular con dibujos simples.
##   - Mitad izquierda (verde): acelerar y frenar.
##   - Mitad derecha (verde agua, el color del arma): apuntar, disparar, ráfaga, explotar.
##   - Arriba: inclinar el celular para girar.
## Todo se dibuja por código (no usa imágenes), así se adapta a cualquier pantalla.
## Se usa en la sala de espera (botón "Cómo se juega") y en la pantalla de carga.

signal cerrado

## Si está activado, tocar en cualquier lado lo cierra (en la sala de espera)
@export var se_cierra_al_tocar := false

const VERDE := Color(0.4, 1.0, 0.27)          # manejo (el verde del rastro)
const VERDE_AGUA := Color(0.106, 0.89, 0.79)  # arma (el color de la bala)
const TEXTO := Color(0.92, 0.95, 1.0)
const TENUE := Color(0.92, 0.95, 1.0, 0.6)

var _fuente: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # que los toques no pasen al juego
	_fuente = get_theme_default_font()
	resized.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if not se_cierra_al_tocar:
		return
	var toque: bool = event is InputEventScreenTouch and event.pressed
	var clic: bool = event is InputEventMouseButton and event.pressed
	if toque or clic:
		hide()
		cerrado.emit()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Fondo
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.06, 0.92))
	# Línea que divide las dos mitades de la pantalla
	draw_dashed_line(Vector2(w / 2, h * 0.30), Vector2(w / 2, h * 0.94), TENUE, 1.0, 6.0)

	# --- Arriba: título y "inclinalo para girar" ---
	_texto("CÓMO SE JUEGA", Vector2(w / 2, h * 0.07), 18, TEXTO)
	_texto("Seguí el rastro y cazá al jabalí antes de que se acabe el tiempo", Vector2(w / 2, h * 0.14), 11, VERDE)
	_celular_inclinado(Vector2(w / 2 - 70, h * 0.235), h * 0.065)
	_texto("Inclinalo para girar", Vector2(w / 2 + 25, h * 0.245), 12, TEXTO)

	# --- Mitad izquierda: manejar ---
	var xi := w * 0.25
	_texto("LADO IZQUIERDO", Vector2(xi, h * 0.36), 11, TENUE)
	_dedo(Vector2(xi - w * 0.16, h * 0.50), VERDE, 0)
	_texto_izq("Tocá y mantené: acelerar", Vector2(xi - w * 0.11, h * 0.515), 11, TEXTO)
	_dedo(Vector2(xi - w * 0.16, h * 0.68), VERDE, 1)
	_texto_izq("Deslizá hacia abajo:", Vector2(xi - w * 0.11, h * 0.665), 11, TEXTO)
	_texto_izq("frenar / marcha atrás", Vector2(xi - w * 0.11, h * 0.725), 11, TENUE)

	# --- Mitad derecha: arma ---
	var xd := w * 0.75
	_texto("LADO DERECHO", Vector2(xd, h * 0.36), 11, TENUE)
	var x_icono := xd - w * 0.17
	var x_txt := xd - w * 0.12
	_dedo(Vector2(x_icono, h * 0.445), VERDE_AGUA, 2)
	_texto_izq("Arrastrá para apuntar,", Vector2(x_txt, h * 0.455), 11, TEXTO)
	_texto_izq("soltá para disparar", Vector2(x_txt, h * 0.51), 11, TENUE)
	_aro(Vector2(x_icono, h * 0.64), VERDE_AGUA)
	_texto_izq("Mantené el círculo cerrado:", Vector2(x_txt, h * 0.625), 11, TEXTO)
	_texto_izq("ráfaga de 3 disparos", Vector2(x_txt, h * 0.68), 11, TENUE)
	_dedo(Vector2(x_icono, h * 0.82), VERDE_AGUA, 3)
	_texto_izq("Toque rápido:", Vector2(x_txt, h * 0.805), 11, TEXTO)
	_texto_izq("explotar tus balas", Vector2(x_txt, h * 0.86), 11, TENUE)

	if se_cierra_al_tocar:
		_texto("Tocá en cualquier lado para cerrar", Vector2(w / 2, h * 0.965), 9, TENUE)


# ---- Dibujitos ---------------------------------------------------------------

# Un dedo (círculo) con una marca según la acción:
# 0 = mantener (anillo), 1 = deslizar abajo (flecha), 2 = apuntar tipo gomera
# (flecha hacia abajo: se estira para atrás y se suelta), 3 = toque (destello)
func _dedo(c: Vector2, color: Color, tipo: int) -> void:
	var r := 9.0
	draw_circle(c, r, Color(color, 0.25))
	draw_arc(c, r, 0, TAU, 24, color, 1.5)
	match tipo:
		0:
			draw_arc(c, r + 5, 0, TAU, 24, Color(color, 0.5), 1.0)
		1:
			_flecha(c + Vector2(0, r + 2), c + Vector2(0, r + 20), color)
		2:
			_flecha(c + Vector2(0, r + 2), c + Vector2(0, r + 15), color)
		3:
			for i in 6:
				var a := TAU * i / 6.0
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * (r + 3), c + d * (r + 8), color, 1.5)


func _flecha(desde: Vector2, hasta: Vector2, color: Color) -> void:
	draw_line(desde, hasta, color, 2.0)
	var dir := (hasta - desde).normalized()
	var lado := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([
		hasta + dir * 4, hasta - dir * 4 + lado * 4, hasta - dir * 4 - lado * 4]), color)


# El aro del indicador de apuntado, cerrado y brillando
func _aro(c: Vector2, color: Color) -> void:
	draw_arc(c, 13, 0, TAU, 32, Color(color, 0.35), 5.0)
	draw_arc(c, 13, 0, TAU, 32, color, 1.5)


# Un celular apaisado, inclinado, con flechas de giro
func _celular_inclinado(c: Vector2, alto: float) -> void:
	var ancho := alto * 1.9
	var giro := deg_to_rad(-14)
	var esquinas := PackedVector2Array()
	for p in [Vector2(-ancho / 2, -alto / 2), Vector2(ancho / 2, -alto / 2),
			Vector2(ancho / 2, alto / 2), Vector2(-ancho / 2, alto / 2), Vector2(-ancho / 2, -alto / 2)]:
		esquinas.append(c + p.rotated(giro))
	draw_polyline(esquinas, VERDE, 1.5)
	draw_arc(c, ancho * 0.75, deg_to_rad(-60), deg_to_rad(-30), 10, Color(VERDE, 0.7), 1.5)
	draw_arc(c, ancho * 0.75, deg_to_rad(-150), deg_to_rad(-120), 10, Color(VERDE, 0.7), 1.5)


func _texto(t: String, centro: Vector2, tam: int, color: Color) -> void:
	var ancho := _fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(_fuente, centro + Vector2(-ancho / 2, tam * 0.35), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _texto_izq(t: String, pos: Vector2, tam: int, color: Color) -> void:
	draw_string(_fuente, pos + Vector2(0, tam * 0.35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
