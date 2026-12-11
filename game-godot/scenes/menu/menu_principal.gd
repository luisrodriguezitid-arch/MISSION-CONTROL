extends Control
## Menú principal (diseño de Joaquín). "Jugar" pide el nombre del piloto,
## conecta con el servidor si existe (si no, juega en modo local) y abre la
## selección de misión. Historia y Opciones son escenas aparte.

const UI = preload("res://scripts/ui.gd")
const Data = preload("res://scripts/data.gd")

var overlay: Control
var name_edit: LineEdit
var status: Label
var enter_btn: Button

func _ready() -> void:
	# Primero los botones extra (se duplican de "Jugar"), después se conecta "Jugar".
	_add_extra_button("Instrucciones", 0.34).pressed.connect(_show_text.bind("Instrucciones", Data.HOWTO))
	_add_extra_button("Creditos", 0.66).pressed.connect(_show_text.bind("Créditos", Data.CREDITS))
	$Jugar.pressed.connect(_on_jugar_pressed)

## Botones extra con el mismo estilo que los de Joaquín (se duplica "Jugar").
func _add_extra_button(text: String, x_anchor: float) -> Button:
	var b := $Jugar.duplicate(0) as Button
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	b.anchor_left = x_anchor
	b.anchor_right = x_anchor
	b.anchor_top = 0.92
	b.anchor_bottom = 0.92
	b.offset_left = -95.0
	b.offset_right = 95.0
	b.offset_top = -19.0
	b.offset_bottom = 19.0
	add_child(b)
	return b

func _on_jugar_pressed() -> void:
	_close_overlay()
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0, 0, 0, 0.75)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(460, 0)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("Nombre del piloto", 26, UI.COL_ACCENT))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Escribe tu nombre"
	name_edit.text = Game.player_name if Game.player_name != "" else "Piloto"
	name_edit.max_length = 30
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(0, 44)
	name_edit.add_theme_font_size_override("font_size", 20)
	name_edit.text_submitted.connect(func(_t: String): _on_enter())
	v.add_child(name_edit)
	status = UI.label("Buscando servidor...", 16, UI.COL_DIM, true)
	v.add_child(status)
	enter_btn = UI.button("ENTRAR", 200, 46)
	enter_btn.pressed.connect(_on_enter)
	v.add_child(enter_btn)
	var cancel := UI.button("Cancelar", 200, 40)
	cancel.pressed.connect(_close_overlay)
	v.add_child(cancel)
	name_edit.grab_focus()
	name_edit.select_all()
	await _refresh_server_status()

func _refresh_server_status() -> void:
	await Game.check_server()
	if status == null or not is_instance_valid(status):
		return
	if Game.online:
		status.text = "Servidor conectado: tu progreso se guarda en la base de datos."
		status.add_theme_color_override("font_color", UI.COL_GOOD)
	else:
		status.text = "Modo sin conexión: se usan los datos locales."
		status.add_theme_color_override("font_color", UI.COL_WARN)

func _on_enter() -> void:
	var pname: String = name_edit.text.strip_edges()
	if pname.length() < 2:
		status.text = "Escribe un nombre de al menos 2 letras."
		status.add_theme_color_override("font_color", UI.COL_BAD)
		return
	enter_btn.disabled = true
	status.text = "Cargando misiones..."
	status.add_theme_color_override("font_color", UI.COL_DIM)
	await Game.login(pname)
	await Game.load_catalog()
	get_tree().change_scene_to_file("res://scenes/missions/planet_selection.tscn")

func _close_overlay() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null

func _show_text(title: String, body: String) -> void:
	_close_overlay()
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0, 0, 0, 0.75)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(820, 560)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UI.label(title, 28, UI.COL_ACCENT))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	sc.add_child(UI.label(body, 18, UI.COL_TEXT, true))
	var close := UI.button("Cerrar", 160, 42)
	close.pressed.connect(_close_overlay)
	v.add_child(close)
