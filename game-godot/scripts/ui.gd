extends RefCounted
## Ayudas para armar la interfaz por código con un estilo consistente.

const Backdrop = preload("res://scripts/backdrop.gd")

const COL_PANEL := Color("141c36")
const COL_ACCENT := Color("4aa3ff")
const COL_GOOD := Color("5ee08a")
const COL_BAD := Color("ff6b6b")
const COL_WARN := Color("ffc857")
const COL_TEXT := Color("e8eefc")
const COL_DIM := Color("8fa0c8")

static func box(color: Color, radius: int = 8, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.set_corner_radius_all(radius)
    s.border_color = border
    s.set_border_width_all(bw)
    s.content_margin_left = 14
    s.content_margin_right = 14
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s

static func tex_box(path: String) -> StyleBoxTexture:
    var s := StyleBoxTexture.new()
    s.texture = load(path)
    s.texture_margin_left = 16
    s.texture_margin_right = 16
    s.texture_margin_top = 16
    s.texture_margin_bottom = 16
    s.content_margin_left = 14
    s.content_margin_right = 14
    s.content_margin_top = 8
    s.content_margin_bottom = 8
    return s

static func icon(path: String, size: int) -> TextureRect:
    var t := TextureRect.new()
    t.texture = load(path)
    t.custom_minimum_size = Vector2(size, size)
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    return t

static func label(text: String, size: int = 18, color: Color = COL_TEXT, wrap: bool = false) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    if wrap:
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return l

static func button(text: String, w: int = 220, h: int = 44) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(w, h)
    b.add_theme_font_size_override("font_size", 18)
    for st in ["normal", "hover", "pressed", "disabled"]:
        b.add_theme_stylebox_override(st, tex_box("res://assets/btn_%s.png" % st))
    b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    b.add_theme_color_override("font_color", COL_TEXT)
    b.add_theme_color_override("font_disabled_color", Color("5d6a8f"))
    return b

static func panel(color: Color = COL_PANEL) -> PanelContainer:
    var p := PanelContainer.new()
    p.add_theme_stylebox_override("panel", box(Color(color.r, color.g, color.b, 0.88), 14, Color("3d63c9"), 2))
    return p

static func add_backdrop(parent: Control) -> void:
    var b := Backdrop.new()
    b.set_anchors_preset(Control.PRESET_FULL_RECT)
    parent.add_child(b)
    parent.move_child(b, 0)

## Columna con título y área desplazable. Devuelve el VBox donde se agrega el contenido.
static func column(parent: Control, width: int, title: String) -> VBoxContainer:
    var p := panel()
    if width > 0:
        p.custom_minimum_size = Vector2(width, 0)
    else:
        p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(p)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 8)
    p.add_child(v)
    v.add_child(label(title, 20, COL_ACCENT))
    var sc := ScrollContainer.new()
    sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
    sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    v.add_child(sc)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 8)
    sc.add_child(content)
    return content

static func clear(box_node: Node) -> void:
    for c in box_node.get_children():
        box_node.remove_child(c)
        c.queue_free()

## Contenedor con márgenes que ocupa toda la pantalla. Devuelve el VBox interior.
static func page(parent: Control, margin: int = 24) -> VBoxContainer:
    var m := MarginContainer.new()
    m.set_anchors_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        m.add_theme_constant_override("margin_" + side, margin)
    parent.add_child(m)
    var root := VBoxContainer.new()
    root.add_theme_constant_override("separation", 14)
    m.add_child(root)
    return root
