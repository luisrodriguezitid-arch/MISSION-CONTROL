extends Control
## Resultados de la misión: puntuación, recompensa y envío a la API.

const UI = preload("res://scripts/ui.gd")

var sync_label: Label

func _ready() -> void:
    var run: Dictionary = Game.last_run
    if run.is_empty():
        get_tree().change_scene_to_file.call_deferred("res://scenes/menu/menu_principal.tscn")
        return
    UI.add_backdrop(self)
    var mission: Dictionary = Game.missions.get(str(run["missionId"]), {})
    var first_time: bool = Game.record_result(run)

    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(center)
    var p := UI.panel()
    p.custom_minimum_size = Vector2(760, 0)
    center.add_child(p)
    var v := VBoxContainer.new()
    v.add_theme_constant_override("separation", 10)
    p.add_child(v)

    var status: String = str(run["status"])
    var title_text: String = "MISIÓN COMPLETADA"
    var title_col: Color = UI.COL_GOOD
    if status == "failed":
        title_text = "MISIÓN FALLIDA"
        title_col = UI.COL_BAD
    elif status == "aborted":
        title_text = "MISIÓN ABORTADA"
        title_col = UI.COL_WARN
    var t := UI.label(title_text, 40, title_col)
    t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(t)
    var mt := UI.label(str(mission.get("title", run["missionId"])), 22, UI.COL_TEXT)
    mt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(mt)
    if status != "completed" and str(run["failReason"]) != "":
        var fr := UI.label("Motivo: " + str(run["failReason"]), 18, UI.COL_BAD, true)
        fr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        v.add_child(fr)

    var sc := UI.label("Puntuación: %d" % int(run["score"]), 34, UI.COL_WARN)
    sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    v.add_child(sc)
    v.add_child(UI.label("Combustible restante: %d%%   Energía: %d%%   Casco: %d%%   Tiempo: %d s" % [int(run["fuelRemaining"]), int(run["energyRemaining"]), int(run["hull"]), int(run["durationSeconds"])], 17, UI.COL_TEXT, true))

    v.add_child(UI.label("Objetivos", 18, UI.COL_ACCENT))
    for o in run["objectives"]:
        var done: bool = int(o["progress"]) >= int(o["target"])
        v.add_child(UI.label("%s %s (%d/%d)" % ["[X]" if done else "[ ]", o["text"], int(o["progress"]), int(o["target"])], 16, UI.COL_GOOD if done else UI.COL_DIM, true))

    if status == "completed":
        var r: String = "Recompensa: +%d créditos" % int(mission.get("rewardCredits", 0)) if first_time else "Recompensa ya reclamada en una partida anterior."
        for part in mission.get("rewardParts", []):
            if first_time:
                r += "   Pieza desbloqueada: " + Game.part_name(str(part))
        var next_id = mission.get("unlocksMissionId")
        if first_time and next_id != null and Game.missions.has(str(next_id)):
            r += "\nNueva misión desbloqueada: " + str(Game.missions[str(next_id)]["title"])
        v.add_child(UI.label(r, 18, UI.COL_GOOD, true))

    sync_label = UI.label("Guardando resultado...", 15, UI.COL_DIM, true)
    v.add_child(sync_label)

    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 12)
    v.add_child(row)
    var b1 := UI.button("Misiones", 200, 46)
    b1.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/missions/planet_selection.tscn"))
    row.add_child(b1)
    var b2 := UI.button("Reintentar", 200, 46)
    b2.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ship/ship_builder.tscn"))
    row.add_child(b2)
    var b3 := UI.button("Menú", 200, 46)
    b3.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu/menu_principal.tscn"))
    row.add_child(b3)

    _upload(run)

func _upload(run: Dictionary) -> void:
    if not (Game.online and Game.user_id > 0 and int(Game.ship.get("id", -1)) > 0):
        sync_label.text = "Resultado guardado solo en este equipo (modo sin conexión)."
        return
    var body: Dictionary = {
        "userId": Game.user_id,
        "missionId": run["missionId"],
        "shipId": Game.ship["id"],
        "score": run["score"],
        "status": run["status"],
        "fuelRemaining": run["fuelRemaining"],
        "energyRemaining": run["energyRemaining"],
        "durationSeconds": run["durationSeconds"],
        "clientRef": "u%d-%d-%d" % [Game.user_id, int(Time.get_unix_time_from_system()), randi() % 100000],
    }
    var r: Dictionary = await Api.post_json("/results", body)
    if r["ok"]:
        sync_label.text = "Resultado guardado en la base de datos (MySQL)."
        sync_label.add_theme_color_override("font_color", UI.COL_GOOD)
    else:
        sync_label.text = "No se pudo guardar en el servidor: " + Api.error_text(r)
        sync_label.add_theme_color_override("font_color", UI.COL_BAD)
