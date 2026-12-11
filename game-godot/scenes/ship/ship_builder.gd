extends Control
## Constructor de naves: elige piezas, revisa requisitos y lanza la misión.

const UI = preload("res://scripts/ui.gd")

var mission: Dictionary = {}
var selection: Dictionary = {}       # código de pieza -> cantidad
var qty_labels: Dictionary = {}
var totals_box: VBoxContainer
var req_box: VBoxContainer
var launch_btn: Button
var status_label: Label
var name_edit: LineEdit
var available: Array = []

func _ready() -> void:
    mission = Game.missions.get(Game.selected_mission_id, {})
    if mission.is_empty():
        get_tree().change_scene_to_file.call_deferred("res://scenes/menu/menu_principal.tscn")
        return
    available = Game.available_codes()
    UI.add_backdrop(self)
    var root := UI.page(self)

    var head := HBoxContainer.new()
    root.add_child(head)
    var back := UI.button("< Misiones", 140, 40)
    back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/missions/planet_selection.tscn"))
    head.add_child(back)
    var title := UI.label("Constructor de naves: " + str(mission["title"]), 26)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_child(title)
    head.add_child(UI.label("Presupuesto: %d créditos" % Game.credits(), 18, UI.COL_WARN))

    var cols := HBoxContainer.new()
    cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cols.add_theme_constant_override("separation", 16)
    root.add_child(cols)

    var parts_box: VBoxContainer = UI.column(cols, 0, "Piezas (máx. %d de cada una)" % Game.MAX_PART_QTY)
    for c in Game.components:
        _add_part_row(parts_box, c)

    var side := UI.panel()
    side.custom_minimum_size = Vector2(400, 0)
    cols.add_child(side)
    var sv := VBoxContainer.new()
    sv.add_theme_constant_override("separation", 6)
    side.add_child(sv)
    var sum_row := HBoxContainer.new()
    sum_row.add_theme_constant_override("separation", 10)
    sv.add_child(sum_row)
    sum_row.add_child(UI.icon("res://assets/ship_shuttle.png", 56))
    sum_row.add_child(UI.label("Resumen de la nave", 20, UI.COL_ACCENT))
    totals_box = VBoxContainer.new()
    sv.add_child(totals_box)
    sv.add_child(UI.label("Requisitos de la misión", 20, UI.COL_ACCENT))
    req_box = VBoxContainer.new()
    sv.add_child(req_box)
    name_edit = LineEdit.new()
    name_edit.placeholder_text = "Nombre de la nave"
    name_edit.max_length = 40
    sv.add_child(name_edit)
    status_label = UI.label("", 15, UI.COL_BAD, true)
    sv.add_child(status_label)
    launch_btn = UI.button("LANZAR MISIÓN", 360, 52)
    launch_btn.pressed.connect(_launch)
    sv.add_child(launch_btn)
    _update()

func _add_part_row(parent: VBoxContainer, c: Dictionary) -> void:
    var code: String = str(c["code"])
    var is_open: bool = available.has(code)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    parent.add_child(row)

    var stats: Array = ["Masa %d" % int(c["mass"]), "Costo %d" % int(c["cost"])]
    if int(c["thrust"]) > 0: stats.append("Empuje %d" % int(c["thrust"]))
    if int(c["fuelCapacity"]) > 0: stats.append("Comb. %d" % int(c["fuelCapacity"]))
    if int(c["cargoCapacity"]) > 0: stats.append("Carga %d" % int(c["cargoCapacity"]))
    if int(c["hullStrength"]) > 0: stats.append("Casco +%d" % int(c["hullStrength"]))
    if int(c["energyUse"]) > 0: stats.append("Consume %d" % int(c["energyUse"]))
    if int(c["energyOutput"]) > 0: stats.append("Energía +%d" % int(c["energyOutput"]))
    var txt: String = "%s\n%s" % [c["name"], "  |  ".join(PackedStringArray(stats))]
    if not is_open:
        txt = "%s  [BLOQUEADA: se gana en una misión]\n%s" % [c["name"], "  |  ".join(PackedStringArray(stats))]
    var l := UI.label(txt, 15, UI.COL_TEXT if is_open else UI.COL_DIM, true)
    row.add_child(l)

    var minus := UI.button("-", 40, 40)
    minus.disabled = not is_open
    minus.pressed.connect(_change.bind(code, -1))
    row.add_child(minus)
    var q := UI.label("0", 20)
    q.custom_minimum_size = Vector2(26, 0)
    q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    row.add_child(q)
    qty_labels[code] = q
    var plus := UI.button("+", 40, 40)
    plus.disabled = not is_open
    plus.pressed.connect(_change.bind(code, 1))
    row.add_child(plus)

func _change(code: String, delta: int) -> void:
    var q: int = clampi(int(selection.get(code, 0)) + delta, 0, Game.MAX_PART_QTY)
    selection[code] = q
    _update()

func _line(text: String, ok: bool) -> Label:
    return UI.label(text, 16, UI.COL_GOOD if ok else UI.COL_BAD, true)

func _update() -> void:
    for code in qty_labels:
        qty_labels[code].text = str(int(selection.get(code, 0)))
    var t: Dictionary = Game.compute_totals(selection)
    var budget: int = Game.credits()
    var mass_ok: bool = int(t["totalMass"]) <= Game.MAX_MASS
    var cost_ok: bool = int(t["totalCost"]) <= budget
    UI.clear(totals_box)
    totals_box.add_child(_line("Masa: %d / %d" % [t["totalMass"], Game.MAX_MASS], mass_ok))
    totals_box.add_child(_line("Costo: %d / %d créditos" % [t["totalCost"], budget], cost_ok))
    totals_box.add_child(UI.label("Empuje: %d   Energía +%d / consumo %d" % [t["thrust"], t["energyOutput"], t["energyUse"]], 15, UI.COL_DIM, true))
    UI.clear(req_box)
    var all_ok: bool = true
    for r in Game.requirement_rows(t, selection, mission):
        req_box.add_child(_line(("[OK] " if r["ok"] else "[  ] ") + str(r["text"]), r["ok"]))
        if not r["ok"]:
            all_ok = false
    var any_part: bool = int(t["totalMass"]) > 0
    launch_btn.disabled = not (all_ok and mass_ok and cost_ok and any_part)
    if not mass_ok:
        status_label.text = "La nave pesa demasiado."
    elif not cost_ok:
        status_label.text = "No te alcanza el presupuesto."
    else:
        status_label.text = ""

func _launch() -> void:
    launch_btn.disabled = true
    status_label.add_theme_color_override("font_color", UI.COL_WARN)
    status_label.text = "Preparando nave..."
    var comps: Array = []
    for code in selection:
        if int(selection[code]) > 0:
            comps.append({"code": code, "quantity": int(selection[code])})
    var ship_name: String = name_edit.text.strip_edges()
    if ship_name == "":
        ship_name = "Nave de " + Game.player_name
    var ship_id: int = -1
    if Game.online and Game.user_id > 0:
        var r: Dictionary = await Api.post_json("/ships", {
            "userId": Game.user_id, "name": ship_name, "missionId": str(mission["id"]), "components": comps})
        if r["ok"]:
            ship_id = int(r["data"]["id"])
        elif int(r["status"]) == 0:
            Game.online = false            # se perdió la conexión: se sigue sin servidor
        else:
            status_label.add_theme_color_override("font_color", UI.COL_BAD)
            status_label.text = Api.error_text(r)
            launch_btn.disabled = false
            return
    Game.ship = {"id": ship_id, "name": ship_name, "selection": selection.duplicate(), "totals": Game.compute_totals(selection)}
    get_tree().change_scene_to_file("res://scenes/gameplay/space_exploration.tscn")
