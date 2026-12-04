class_name MainMenuUI
extends Control

signal play_pressed
signal quit_pressed

@export var theme_data: MenuTheme
@export_file("*.tscn") var play_scene_path: String = ""
@export var show_options: bool = true
@export var show_credits: bool = true
@export var show_quit: bool = true
var _sala_input: LineEdit
var _status_label: Label
var _options_layer: CanvasLayer
var _credits_layer: CanvasLayer
var _options_ui: OptionsMenuUI
var _credits_ui: CreditsUI
var _test_button: Button
var _first_button: Button
var _btn_join: Button
var _focus_return: Control

# Nombres de los modos de juego (cambialos acá si querés otros)
const TEXTO_SOLO := "Práctica"
const TEXTO_GRUPO := "Cacería en grupo"

# Dos "pantallas" dentro del mismo panel: la principal y la de cazar en grupo
var _pantalla_principal: VBoxContainer
var _pantalla_grupo: VBoxContainer
var _btn_solo: Button

func _ready() -> void:
	if theme_data == null:
		theme_data = MenuTheme.new()
	_build()
	_apply_font_scale()
	focus_default()

	# La red la maneja el autoload NetworkManager; el menú solo muestra lo que pasa
	NetworkManager.estado_cambiado.connect(_actualizar_log)
	NetworkManager.entraste_a_sala.connect(hide)        # pasa a verse la sala de espera
	NetworkManager.partida_iniciada.connect(hide)       # (botón Test)
	NetworkManager.saliste_de_sala.connect(_al_volver_al_menu)
	NetworkManager.conexion_fallida.connect(_bloquear_menu.bind(false))

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _first_button != null and is_visible_in_tree():
		focus_default()

func focus_default() -> void:
	var foco: Control = _btn_solo
	if _pantalla_grupo != null and _pantalla_grupo.visible:
		foco = _first_button
	if foco != null:
		call_deferred("_grab_if_shown", foco)

func _grab_if_shown(c: Control) -> void:
	if is_instance_valid(c) and c.is_visible_in_tree():
		c.grab_focus()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = theme_data.bg_color
	bg.anchor_right = 1
	bg.anchor_bottom = 1
	add_child(bg)
	if theme_data.background_texture != null:
		var bg_tex := TextureRect.new()
		bg_tex.texture = theme_data.background_texture
		bg_tex.anchor_right = 1
		bg_tex.anchor_bottom = 1
		bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.modulate = Color(1, 1, 1, 0.6)
		add_child(bg_tex)

	var center := CenterContainer.new()
	center.anchor_right = 1
	center.anchor_bottom = 1
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", theme_data.panel_stylebox())
	panel.custom_minimum_size = Vector2(theme_data.menu_max_width, 0)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)   # era 14: así entra en la pantalla horizontal
	panel.add_child(col)

	var title := Label.new()
	title.text = theme_data.game_title
	title.add_theme_font_size_override("font_size", theme_data.title_font_size)
	title.add_theme_color_override("font_color", theme_data.text)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	if theme_data.game_subtitle != "":
		var sub := Label.new()
		sub.text = theme_data.game_subtitle
		sub.add_theme_font_size_override("font_size", theme_data.body_font_size)
		sub.add_theme_color_override("font_color", theme_data.text_dim)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(theme_data.menu_max_width - 32, 0)
		col.add_child(sub)

	col.add_child(_spacer(4))
	
	# --- Pantalla principal: [Cazar solo] [Cazar en grupo] [Salir] ---
	_pantalla_principal = VBoxContainer.new()
	_pantalla_principal.add_theme_constant_override("separation", 5)
	col.add_child(_pantalla_principal)
	_btn_solo = _add_button(_pantalla_principal, TEXTO_SOLO, _on_test)   # vos solo contra el jabalí
	_test_button = _btn_solo
	_add_button(_pantalla_principal, TEXTO_GRUPO, _mostrar_grupo)

	# --- Pantalla "Cazar en grupo": [sala][Crear] [Unirse] [Volver] ---
	_pantalla_grupo = VBoxContainer.new()
	_pantalla_grupo.add_theme_constant_override("separation", 5)
	_pantalla_grupo.visible = false
	col.add_child(_pantalla_grupo)

	# Fila: [ nombre de la sala ][ Crear Sala ]
	var fila_sala := HBoxContainer.new()
	fila_sala.add_theme_constant_override("separation", 5)
	_pantalla_grupo.add_child(fila_sala)
	_sala_input = LineEdit.new()
	_sala_input.placeholder_text = "Nombre de la sala"
	_sala_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sala_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # ocupa el espacio que deja el botón
	_sala_input.add_theme_font_size_override("font_size", theme_data.button_font_size)
	# Mismo estilo que los botones (contorno neón, sin el azul por defecto de Godot)
	_sala_input.add_theme_stylebox_override("normal", theme_data.button_normal_stylebox())
	_sala_input.add_theme_stylebox_override("focus", theme_data.button_hover_stylebox())
	_sala_input.add_theme_color_override("font_color", theme_data.text)
	_sala_input.add_theme_color_override("font_placeholder_color", theme_data.text_dim)
	_sala_input.add_theme_color_override("caret_color", theme_data.accent)
	_sala_input.add_theme_color_override("selection_color", Color(theme_data.accent, 0.35))
	fila_sala.add_child(_sala_input)
	_first_button = _add_button(fila_sala, "Crear Sala", _on_host)

	_btn_join = _add_button(_pantalla_grupo, "Unirse a Partida", _on_join)
	_add_button(_pantalla_grupo, "Volver", _mostrar_principal)

	if show_options:
		_add_button(_pantalla_principal, "Opciones", _open_options)
	if show_credits:
		_add_button(_pantalla_principal, "Créditos", _open_credits)
	if show_quit:
		_add_button(_pantalla_principal, "Salir", _on_quit)

	col.add_child(_spacer(4))
	
	# Label para los logs de red (Reemplaza label_log)
	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_font_size_override("font_size", theme_data.body_font_size)
	_status_label.add_theme_color_override("font_color", theme_data.text_dim)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status_label)

func _add_button(parent: Container, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	theme_data.apply_to_button(b)
	parent.add_child(b)
	return b

func _spacer(h: int) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(0, h)
	return s

func _apply_font_scale() -> void:
	var settings := get_node_or_null("/root/Settings")
	if settings == null: return
	var scale: float = settings.get_font_scale()
	if not is_equal_approx(scale, 1.0):
		_scale_fonts(self, scale)

func _scale_fonts(node: Node, scale: float) -> void:
	if node is Label or node is Button:
		var fs: int = int(node.get_theme_font_size("font_size"))
		if fs > 0:
			node.add_theme_font_size_override("font_size", maxi(8, int(round(fs * scale))))
	for c in node.get_children():
		_scale_fonts(c, scale)

# ---- Acciones UI Base --------------------------------------------------------

func _on_quit() -> void:
	quit_pressed.emit()
	get_tree().quit()

func _open_options() -> void:
	_focus_return = get_viewport().gui_get_focus_owner()
	if _options_layer == null:
		_options_layer = CanvasLayer.new()
		add_child(_options_layer)
		_options_ui = OptionsMenuUI.new()
		_options_ui.theme_data = theme_data
		_options_ui.close_requested.connect(_close_options)
		_options_layer.add_child(_options_ui)
	_options_layer.visible = true
	if _options_ui != null:
		_options_ui.visible = true
		_options_ui.focus_default()

func _close_options() -> void:
	if _options_layer != null: _options_layer.visible = false
	if _options_ui != null: _options_ui.visible = false
	_restore_focus()

func _open_credits() -> void:
	_focus_return = get_viewport().gui_get_focus_owner()
	if _credits_layer == null:
		_credits_layer = CanvasLayer.new()
		add_child(_credits_layer)
		_credits_ui = CreditsUI.new()
		_credits_ui.theme_data = theme_data
		_credits_ui.close_requested.connect(_close_credits)
		_credits_layer.add_child(_credits_ui)
	_credits_layer.visible = true
	if _credits_ui != null:
		_credits_ui.visible = true
		_credits_ui.focus_default()

func _close_credits() -> void:
	if _credits_layer != null: _credits_layer.visible = false
	if _credits_ui != null: _credits_ui.visible = false
	_restore_focus()

func _restore_focus() -> void:
	if is_instance_valid(_focus_return):
		_focus_return.grab_focus()
	elif _first_button != null:
		_first_button.grab_focus()
	_focus_return = null

# ---- Red: todo lo hace NetworkManager ----------------------------------------

func _bloquear_menu(bloqueado: bool) -> void:
	if _first_button: _first_button.disabled = bloqueado
	if _btn_join: _btn_join.disabled = bloqueado
	if _sala_input: _sala_input.editable = not bloqueado

func _on_test() -> void:
	NetworkManager.probar_offline()


func _mostrar_grupo() -> void:
	_pantalla_principal.visible = false
	_pantalla_grupo.visible = true
	focus_default()


func _mostrar_principal() -> void:
	_pantalla_grupo.visible = false
	_pantalla_principal.visible = true
	focus_default()

func _on_host() -> void:
	_bloquear_menu(true)
	NetworkManager.crear_sala(_sala_input.text)

func _on_join() -> void:
	_bloquear_menu(true)
	NetworkManager.unirse_a_sala(_sala_input.text)

func _al_volver_al_menu() -> void:
	show()
	_bloquear_menu(false)
	_mostrar_principal()

func _actualizar_log(texto: String) -> void:
	if _status_label:
		_status_label.text = texto
