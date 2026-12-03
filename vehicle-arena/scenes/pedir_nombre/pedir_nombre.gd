extends CanvasLayer

## La primera vez que se abre el juego, pide el nombre del jugador y lo guarda
## en el celular (NetworkManager.guardar_nombre). Las veces siguientes no aparece.
## El nombre se puede cambiar después desde la sala de espera.
## Va en menu.tscn; se arma por código.

const LARGO_MAXIMO := 16

var _campo := LineEdit.new()
var _boton := Button.new()


func _ready() -> void:
	layer = 20   # por encima del menú
	if not NetworkManager.nombre_jugador.is_empty():
		queue_free()   # ya tenía nombre guardado
		return
	_armar()


func _armar() -> void:
	# Fondo oscuro que tapa el menú (y no deja tocarlo hasta elegir nombre)
	var fondo := ColorRect.new()
	fondo.color = Color(0.03, 0.04, 0.06, 0.85)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	# Arriba de la pantalla (no en el centro): en el celular el teclado tapa
	# la mitad de abajo, y así el campo queda siempre a la vista.
	var arriba := MarginContainer.new()
	arriba.set_anchors_preset(Control.PRESET_TOP_WIDE)
	arriba.add_theme_constant_override("margin_top", 10)
	add_child(arriba)

	var centro := CenterContainer.new()
	arriba.add_child(centro)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	columna.custom_minimum_size = Vector2(220, 0)
	centro.add_child(columna)

	var titulo := Label.new()
	titulo.text = "¿Cómo te llamás?"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 16)
	columna.add_child(titulo)

	_campo.placeholder_text = "Tu nombre"
	_campo.max_length = LARGO_MAXIMO
	_campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_campo.text_changed.connect(func(_t): _actualizar_boton())
	_campo.text_submitted.connect(func(_t): _confirmar())
	columna.add_child(_campo)

	_boton.text = "Listo"
	_boton.pressed.connect(_confirmar)
	columna.add_child(_boton)
	_actualizar_boton()
	# No le damos el foco al campo solo: en el celular eso abría el teclado
	# mientras todavía se veía el logo de Godot. El teclado se abre cuando
	# el jugador toca el campo.


func _actualizar_boton() -> void:
	_boton.disabled = _campo.text.strip_edges().is_empty()


func _confirmar() -> void:
	var nombre := _campo.text.strip_edges()
	if nombre.is_empty():
		return
	NetworkManager.guardar_nombre(nombre)
	queue_free()
