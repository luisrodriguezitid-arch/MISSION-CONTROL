extends Control
## Selección de destino y misión, con el detalle de cada una.

const UI = preload("res://scripts/ui.gd")

var planet_box: VBoxContainer
var mission_box: VBoxContainer
var detail_box: VBoxContainer
var credits_label: Label
var selected_planet: String = ""
var selected_mission: String = ""

func _ready() -> void:
    if Game.planets.is_empty():
        get_tree().change_scene_to_file.call_deferred("res://scenes/menu/menu_principal.tscn")
        return
    UI.add_backdrop(self)
    var root := UI.page(self)

    var head := HBoxContainer.new()
    root.add_child(head)
    var back := UI.button("< Menú", 120, 40)
    back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu/menu_principal.tscn"))
    head.add_child(back)
    var title := UI.label("Selección de misión", 30)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    head.add_child(title)
    credits_label = UI.label("", 18, UI.COL_WARN)
    head.add_child(credits_label)

    var cols := HBoxContainer.new()
    cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
    cols.add_theme_constant_override("separation", 16)
    root.add_child(cols)
    planet_box = UI.column(cols, 240, "Destinos")
    mission_box = UI.column(cols, 340, "Misiones")
    detail_box = UI.column(cols, 0, "Detalle de la misión")

    credits_label.text = "%s  |  Créditos: %d" % [Game.player_name, Game.credits()]

    selected_planet = Game.selected_planet_id
    if selected_planet == "":
        for p in Game.planets:
            if Game.is_planet_unlocked(p):
                selected_planet = str(p["id"])
                break
    selected_mission = Game.selected_mission_id
    if selected_mission == "":
        selected_mission = _first_open_mission(selected_planet)
    _refresh_planets()
    _refresh_missions()
    _refresh_detail()

func _planet_missions(pid: String) -> Array:
    var arr: Array = []
    for mid in Game.missions:
        if str(Game.missions[mid]["planetId"]) == pid:
            arr.append(Game.missions[mid])
    arr.sort_custom(func(a, b): return int(str(a["id"]).split("_")[-1]) < int(str(b["id"]).split("_")[-1]))
    return arr

func _first_open_mission(pid: String) -> String:
    var list: Array = _planet_missions(pid)
    for m in list:
        if Game.is_mission_unlocked(str(m["id"])) and not Game.completed.has(m["id"]):
            return str(m["id"])
    return str(list[0]["id"]) if list.size() > 0 else ""

func _refresh_planets() -> void:
    UI.clear(planet_box)
    for p in Game.planets:
        var unlocked: bool = Game.is_planet_unlocked(p)
        var b := UI.button(str(p["name"]) + ("" if unlocked else "  [bloqueado]"), 200, 46)
        if str(p["id"]) == selected_planet:
            b.add_theme_stylebox_override("normal", UI.box(Color("2a3d7a"), 10, UI.COL_ACCENT, 2))
        b.icon = load("res://assets/planet_%s.png" % str(p["id"]))
        b.expand_icon = true
        b.add_theme_constant_override("icon_max_width", 34)
        if not unlocked:
            b.modulate = Color(1, 1, 1, 0.6)
        b.pressed.connect(_pick_planet.bind(str(p["id"])))
        planet_box.add_child(b)

func _pick_planet(pid: String) -> void:
    selected_planet = pid
    selected_mission = _first_open_mission(pid)
    _refresh_planets()
    _refresh_missions()
    _refresh_detail()

func _refresh_missions() -> void:
    UI.clear(mission_box)
    var list: Array = _planet_missions(selected_planet)
    if list.is_empty():
        mission_box.add_child(UI.label("Próximamente: las misiones de este destino están en diseño.", 16, UI.COL_DIM, true))
        return
    for m in list:
        var mid: String = str(m["id"])
        var tag: String = "DISPONIBLE"
        if Game.completed.has(mid):
            tag = "COMPLETADA"
        elif not Game.is_mission_unlocked(mid):
            tag = "BLOQUEADA"
        var b := UI.button("%s\n[%s]" % [m["title"], tag], 300, 64)
        if mid == selected_mission:
            b.add_theme_stylebox_override("normal", UI.box(Color("2a3d7a"), 10, UI.COL_ACCENT, 2))
        b.pressed.connect(_pick_mission.bind(mid))
        mission_box.add_child(b)

func _pick_mission(mid: String) -> void:
    selected_mission = mid
    _refresh_missions()
    _refresh_detail()

func _refresh_detail() -> void:
    UI.clear(detail_box)
    if selected_mission == "" or not Game.missions.has(selected_mission):
        detail_box.add_child(UI.label("Elige una misión de la lista.", 18, UI.COL_DIM, true))
        return
    var m: Dictionary = Game.missions[selected_mission]
    detail_box.add_child(UI.label(str(m["title"]), 26, UI.COL_TEXT, true))
    detail_box.add_child(UI.label(str(m["description"]), 18, UI.COL_DIM, true))

    var reward: String = "Tiempo: %d s   |   Recompensa: %d créditos" % [int(m["timeLimit"]), int(m["rewardCredits"])]
    var parts: Array = m.get("rewardParts", [])
    if parts.size() > 0:
        var names: Array = []
        for c in parts:
            names.append(Game.part_name(str(c)))
        reward += "   |   Pieza: " + ", ".join(PackedStringArray(names))
    detail_box.add_child(UI.label(reward, 16, UI.COL_WARN, true))

    detail_box.add_child(UI.label("Objetivos", 18, UI.COL_ACCENT))
    for o in m.get("objectives", []):
        detail_box.add_child(UI.label("- " + str(o["text"]), 16, UI.COL_TEXT, true))
    detail_box.add_child(UI.label("La misión falla si...", 18, UI.COL_ACCENT))
    for f in m.get("failConditions", []):
        detail_box.add_child(UI.label("- " + str(f), 16, UI.COL_BAD, true))

    var req: Dictionary = m.get("shipRequirements", {})
    detail_box.add_child(UI.label("Requisitos de la nave", 18, UI.COL_ACCENT))
    detail_box.add_child(UI.label("Combustible mín. %d  |  Carga mín. %d  |  Casco mín. %d" % [int(req.get("minFuel", 0)), int(req.get("minCargo", 0)), int(req.get("minHull", 0))], 16, UI.COL_TEXT, true))
    var names2: Array = []
    for c in req.get("requiredParts", []):
        names2.append(Game.part_name(str(c)))
    detail_box.add_child(UI.label("Piezas: " + ", ".join(PackedStringArray(names2)), 16, UI.COL_TEXT, true))

    detail_box.add_child(UI.label("Eventos posibles", 18, UI.COL_ACCENT))
    for e in m.get("events", []):
        var line: String = "- %s (%d%%)" % [e["text"], int(round(float(e["chance"]) * 100.0))]
        if e.get("counterPart") != null:
            line += " Se evita con: " + Game.part_name(str(e["counterPart"]))
        detail_box.add_child(UI.label(line, 16, UI.COL_TEXT, true))

    var unlocked: bool = Game.is_mission_unlocked(selected_mission)
    var go := UI.button("Construir nave y despegar" if unlocked else "Misión bloqueada", 320, 50)
    go.disabled = not unlocked
    go.pressed.connect(func():
        Game.selected_planet_id = selected_planet
        Game.selected_mission_id = selected_mission
        get_tree().change_scene_to_file("res://scenes/ship/ship_builder.tscn"))
    detail_box.add_child(go)
