extends Control
## Vuelo de la misión: alunizaje con física simple, objetivos, eventos y recursos.
## Controles: W/Flecha arriba = propulsor, A/D o flechas = lateral, E (mantener) = extraer/instalar, Esc = abortar.

const UI = preload("res://scripts/ui.gd")

const TEX_SHIP: Texture2D = preload("res://assets/ship_shuttle.png")
const TEX_FLAME: Texture2D = preload("res://assets/flame.png")
const TEX_BG: Texture2D = preload("res://assets/bg_space.png")
const TEX_BOOM: Texture2D = preload("res://assets/boom.png")
const W := 1280.0
const H := 720.0
const PX_PER_M := 10.0        # 10 píxeles = 1 metro
const G := 1.62               # gravedad lunar (m/s^2)
const GROUND_Y := 610.0
const SHIP_H := 40.0
const MAX_LAND := 3.0         # velocidad máxima de aterrizaje (m/s)
const FUEL_BURN := 2.0        # unidades de combustible por segundo con el propulsor
const SIDE_BURN := 0.6
const SIDE_ACCEL := 3.0

var mission: Dictionary = {}
var totals: Dictionary = {}
var selection: Dictionary = {}
var pos: Vector2 = Vector2(640, 110)
var vel: Vector2 = Vector2.ZERO
var landed: bool = false
var landed_once: bool = false
var flame: bool = false
var crashed: bool = false
var fuel: float = 0.0
var fuel_cap: float = 1.0
var energy: float = 100.0
var hull: float = 100.0
var time_limit: float = 1.0
var time_left: float = 0.0
var elapsed: float = 0.0
var thrust_accel: float = 4.0
var dmg_mult: float = 1.0
var pad_x: float = 300.0
var pad_w: float = 220.0
var shadow: bool = false
var state: String = "playing"       # playing | won | lost
var end_timer: float = 0.0
var fail_reason: String = ""
var final_status: String = "failed"
var score: int = 0
var land_speed: float = 3.0
var finished: bool = false
var objectives: Array = []
var samples: Array = []
var ice: Array = []
var action_t: float = 0.0
var events: Array = []
var active_events: Array = []
var event_roll: float = 6.0
var banner: String = ""
var banner_t: float = 0.0
var fail_texts: Array = []
var stars: Array = []
var rng := RandomNumberGenerator.new()
var font: Font

func _ready() -> void:
    mission = Game.missions.get(Game.selected_mission_id, {})
    totals = Game.ship.get("totals", {})
    if mission.is_empty() or totals.is_empty():
        mission = {}
        get_tree().change_scene_to_file.call_deferred("res://scenes/menu/menu_principal.tscn")
        return
    font = ThemeDB.fallback_font
    rng.randomize()
    selection = Game.ship.get("selection", {})
    fuel_cap = maxf(1.0, float(totals["fuelCapacity"]))
    fuel = fuel_cap
    var mass: float = maxf(1.0, float(totals["totalMass"]))
    thrust_accel = G * (1.4 + 11.2 * float(totals["thrust"]) / mass)
    dmg_mult = 100.0 / (100.0 + float(totals["hullStrength"]))
    time_limit = maxf(1.0, float(mission["timeLimit"]))
    time_left = time_limit
    for o in mission["objectives"]:
        objectives.append({"code": str(o["code"]), "text": str(o["text"]), "target": int(o["target"]), "progress": 0})
    for f in mission.get("failConditions", []):
        fail_texts.append(str(f))
    events = mission.get("events", [])
    for i in 120:
        stars.append(Vector3(rng.randf() * W, rng.randf() * (GROUND_Y - 40.0), rng.randf_range(0.7, 2.0)))

    shadow = _has_obj("ice") or _has_obj("land_pole")
    pad_w = 150.0 if shadow else 220.0
    if _has_obj("samples"):
        pad_x = 220.0
        var n: int = int(_obj("samples")["target"])
        for i in n:
            var sx: float = 420.0 + (780.0 / maxf(1.0, float(n - 1))) * float(i) + rng.randf_range(-20.0, 20.0)
            samples.append(Vector2(sx, 0.0))
        pos = Vector2(pad_x, ground_y(pad_x) - SHIP_H * 0.5)
        landed = true
        landed_once = true
        _say("Recolecta las muestras volando bajo sobre ellas y regresa a la plataforma.")
    else:
        pad_x = rng.randf_range(480.0, 800.0)
        pos = Vector2(pad_x + rng.randf_range(-250.0, 250.0), 110.0)
        vel = Vector2(rng.randf_range(-20.0, 20.0), 0.0)
        _say("Desciende con cuidado: menos de 3 m/s para aterrizar.")
    if _has_obj("ice"):
        var offsets: Array = [-150.0, -60.0, 90.0, 140.0, -100.0]
        var n_ice: int = int(_obj("ice")["target"])
        for i in n_ice:
            ice.append(pad_x + float(offsets[i % offsets.size()]))

# ---------------- Utilidades ----------------
func ground_y(x: float) -> float:
    var d: float = absf(x - pad_x)
    var t: float = clampf((d - pad_w * 0.5) / 40.0, 0.0, 1.0)
    var bump: float = sin(x * 0.011) * 14.0 + sin(x * 0.027 + 1.3) * 9.0
    return GROUND_Y - absf(bump) * t

func _on_pad() -> bool:
    return absf(pos.x - pad_x) <= pad_w * 0.5

func _altitude_px() -> float:
    return ground_y(pos.x) - (pos.y + SHIP_H * 0.5)

func _has_obj(code: String) -> bool:
    for o in objectives:
        if o["code"] == code:
            return true
    return false

func _obj(code: String) -> Dictionary:
    for o in objectives:
        if o["code"] == code:
            return o
    return {}

func _obj_done(code: String) -> bool:
    var o: Dictionary = _obj(code)
    return (not o.is_empty()) and int(o["progress"]) >= int(o["target"])

func _set_progress(code: String, n: int) -> void:
    for o in objectives:
        if o["code"] == code:
            o["progress"] = n

func _add_progress(code: String) -> void:
    for o in objectives:
        if o["code"] == code:
            o["progress"] = int(o["progress"]) + 1

func _fail_has(text: String) -> bool:
    for f in fail_texts:
        if text in f:
            return true
    return false

func _say(text: String) -> void:
    banner = text
    banner_t = 4.0

func _parse_effect(text: String) -> Dictionary:
    var out: Dictionary = {}
    for part in text.split(";"):
        var p: String = part.strip_edges()
        if p == "":
            continue
        if "=" in p:
            var kv: PackedStringArray = p.split("=")
            out[kv[0].strip_edges()] = kv[1].to_float()
        else:
            out[p] = true
    return out

func _flag(flag_name: String) -> bool:
    for ae in active_events:
        if _parse_effect(str(ae["def"]["effect"])).has(flag_name):
            return true
    return false

func _event_active(id: String) -> bool:
    for ae in active_events:
        if str(ae["def"]["id"]) == id:
            return true
    return false

# ---------------- Bucle principal ----------------
func _process(delta: float) -> void:
    if mission.is_empty():
        return
    if state != "playing":
        end_timer += delta
        if end_timer > 2.5 or Input.is_action_just_pressed("ui_accept"):
            _finish()
        queue_redraw()
        return
    _step(delta)
    queue_redraw()

func _step(delta: float) -> void:
    elapsed += delta
    time_left -= delta
    banner_t -= delta
    if Input.is_action_just_pressed("ui_cancel"):
        _abort()
        return

    # --- Entrada y movimiento ---
    var controls_ok: bool = not _flag("controls_disabled")
    var up: bool = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
    var left: bool = Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
    var right: bool = Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
    flame = false
    if controls_ok and fuel > 0.0:
        if up:
            flame = true
            fuel -= FUEL_BURN * delta
            vel.y -= thrust_accel * PX_PER_M * delta
            landed = false
        if (left or right) and not landed:
            var dir: float = (1.0 if right else 0.0) - (1.0 if left else 0.0)
            vel.x += dir * SIDE_ACCEL * PX_PER_M * delta
            fuel -= SIDE_BURN * delta
    fuel = maxf(fuel, 0.0)
    if not landed:
        vel.y += G * PX_PER_M * delta
        vel.x *= (1.0 - 0.25 * delta)
        pos += vel * delta
    if pos.x < 30.0:
        pos.x = 30.0
        vel.x = 0.0
    if pos.x > W - 30.0:
        pos.x = W - 30.0
        vel.x = 0.0
    if pos.y < 30.0:
        pos.y = 30.0
        vel.y = maxf(vel.y, 0.0)

    # --- Contacto con el suelo ---
    var bottom: float = pos.y + SHIP_H * 0.5
    var gy: float = ground_y(pos.x)
    if bottom >= gy and vel.y >= 0.0 and not landed:
        var vy: float = vel.y / PX_PER_M
        var vx: float = absf(vel.x) / PX_PER_M
        if vy > MAX_LAND or vx > MAX_LAND:
            if fuel <= 0.0 and not landed_once:
                _lose("Sin combustible antes de aterrizar", true)
            else:
                _lose("Velocidad de impacto mayor a 3 m/s (%.1f m/s)" % maxf(vy, vx), true)
            return
        pos.y = gy - SHIP_H * 0.5
        vel = Vector2.ZERO
        landed = true
        _on_landed(vy)
        if state != "playing":
            return

    # --- Muestras ---
    if _has_obj("samples") and not _obj_done("samples"):
        for s in samples.duplicate():
            if absf(pos.x - s.x) < 50.0 and (ground_y(s.x) - (pos.y + SHIP_H * 0.5)) < 90.0:
                samples.erase(s)
                _add_progress("samples")
                _say("Muestra recolectada (%d/%d)" % [int(_obj("samples")["progress"]), int(_obj("samples")["target"])])
        if _obj_done("samples"):
            _say("¡Muestras completas! Regresa a la plataforma y aterriza.")

    # --- Extraer hielo / instalar baliza (mantener E en la plataforma) ---
    if landed and _on_pad() and Input.is_key_pressed(KEY_E):
        if _has_obj("ice") and not _obj_done("ice"):
            action_t += delta
            if action_t >= 1.2:
                action_t = 0.0
                var best: int = -1
                for i in ice.size():
                    if absf(float(ice[i]) - pos.x) < 260.0:
                        best = i
                        break
                if best >= 0:
                    ice.remove_at(best)
                    _add_progress("ice")
                    energy = maxf(0.0, energy - 4.0)
                    _say("Hielo extraído (%d/%d)" % [int(_obj("ice")["progress"]), int(_obj("ice")["target"])])
        elif _has_obj("beacon") and not _obj_done("beacon"):
            action_t += delta
            if action_t >= 1.5:
                action_t = 0.0
                _set_progress("beacon", 1)
                _say("Baliza instalada. La señal responde...")
        else:
            action_t = 0.0
    else:
        action_t = 0.0
    _check_win()
    if state != "playing":
        return

    # --- Energía ---
    var drain: float = float(totals["energyUse"]) * 0.03 / (1.0 + 0.5 * float(totals["batteries"]))
    var gen: float = 0.0 if shadow else float(totals["solarPanels"]) * 1.0
    energy = clampf(energy - (drain - gen) * delta, 0.0, 100.0)

    # --- Eventos ---
    event_roll -= delta
    if event_roll <= 0.0:
        event_roll = 10.0
        for e in events:
            if _event_active(str(e["id"])):
                continue
            if rng.randf() < float(e["chance"]):
                var counter = e.get("counterPart")
                if counter != null and int(selection.get(str(counter), 0)) > 0:
                    _say("%s Tu %s lo contrarresta." % [e["text"], Game.part_name(str(counter))])
                else:
                    active_events.append({"def": e, "left": float(e["duration"])})
                    _say(str(e["text"]))
    for ae in active_events:
        ae["left"] = float(ae["left"]) - delta
        var eff: Dictionary = _parse_effect(str(ae["def"]["effect"]))
        if eff.has("hull_damage_per_sec") and (not eff.has("ground_unstable") or landed):
            hull -= float(eff["hull_damage_per_sec"]) * dmg_mult * delta
        if eff.has("energy_drain_per_sec"):
            energy = maxf(0.0, energy - float(eff["energy_drain_per_sec"]) * delta)
    active_events = active_events.filter(func(a): return float(a["left"]) > 0.0)

    _check_fail()

func _on_landed(vy: float) -> void:
    landed_once = true
    land_speed = vy
    var on_pad: bool = _on_pad()
    if _has_obj("land") and not _obj_done("land"):
        _set_progress("land", 1)
        _say("¡Aterrizaje suave!")
    if _has_obj("land_pole") and not _obj_done("land_pole"):
        if on_pad:
            _set_progress("land_pole", 1)
            _say("Aterrizaje en Shackleton confirmado. Mantén E para extraer hielo.")
        else:
            _say("Esa no es la plataforma de Shackleton. Despega y aterriza sobre ella.")
    if _has_obj("return") and _obj_done("samples") and not _obj_done("return"):
        if on_pad:
            _set_progress("return", 1)
        else:
            _say("Regresa a la plataforma de aterrizaje.")
    _check_win()

func _check_win() -> void:
    if state != "playing":
        return
    for o in objectives:
        if int(o["progress"]) < int(o["target"]):
            return
    _win()

func _check_fail() -> void:
    if hull <= 0.0:
        _lose("Casco en 0", true)
        return
    if energy <= 0.0 and _fail_has("Energía en 0"):
        _lose("Energía en 0")
        return
    if time_left <= 0.0:
        _lose("Se acaba el tiempo")
        return
    if fuel <= 0.0:
        if not landed and not landed_once and _fail_has("Sin combustible antes de aterrizar") and _altitude_px() > 40.0:
            _lose("Sin combustible antes de aterrizar")
        elif _fail_has("Combustible en 0 lejos de la base") and not (landed and _on_pad()) and (landed or _altitude_px() > 40.0):
            _lose("Combustible en 0 lejos de la base")

func _win() -> void:
    state = "won"
    final_status = "completed"
    var s: float = 500.0
    s += 300.0 * clampf(fuel / fuel_cap, 0.0, 1.0)
    s += 2.0 * clampf(energy, 0.0, 100.0)
    s += 2.0 * clampf(hull, 0.0, 100.0)
    s += 200.0 * clampf(time_left / time_limit, 0.0, 1.0)
    s += 100.0 * clampf((MAX_LAND - land_speed) / MAX_LAND, 0.0, 1.0)
    score = int(s)

func _lose(reason: String, crash: bool = false) -> void:
    if state != "playing":
        return
    state = "lost"
    final_status = "failed"
    fail_reason = reason
    crashed = crash
    var ratio: float = 0.0
    for o in objectives:
        ratio += minf(1.0, float(o["progress"]) / maxf(1.0, float(o["target"])))
    score = int(100.0 * ratio / maxf(1.0, float(objectives.size())))

func _abort() -> void:
    state = "lost"
    final_status = "aborted"
    fail_reason = "Misión abortada"
    score = 0
    end_timer = 2.5

func _finish() -> void:
    if finished:
        return
    finished = true
    Game.last_run = {
        "missionId": str(mission["id"]),
        "status": final_status,
        "score": clampi(score, 0, 10000),
        "fuelRemaining": snappedf(clampf(fuel / fuel_cap * 100.0, 0.0, 100.0), 0.01),
        "energyRemaining": snappedf(clampf(energy, 0.0, 100.0), 0.01),
        "hull": maxf(hull, 0.0),
        "durationSeconds": clampi(int(elapsed), 0, 86400),
        "failReason": fail_reason,
        "objectives": objectives.duplicate(true),
    }
    get_tree().change_scene_to_file("res://scenes/gameplay/results.tscn")

# ---------------- Dibujo ----------------
func _text(p: Vector2, s: String, size: int, col: Color) -> void:
    draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _bar(x: float, y: float, w: float, caption: String, frac: float, col: Color) -> void:
    draw_rect(Rect2(x, y, w, 16), Color(1, 1, 1, 0.12))
    draw_rect(Rect2(x, y, w * clampf(frac, 0.0, 1.0), 16), col)
    _text(Vector2(x + w + 10, y + 14), caption, 15, UI.COL_TEXT)

func _draw() -> void:
    if mission.is_empty():
        return
    draw_texture_rect(TEX_BG, Rect2(0, 0, W, H), false, Color(0.35, 0.35, 0.45) if shadow else Color.WHITE)
    for s in stars:
        draw_circle(Vector2(s.x, s.y), s.z, Color(1, 1, 1, 0.7))

    var pts := PackedVector2Array()
    pts.append(Vector2(0, H))
    var gx: float = 0.0
    while gx <= W:
        pts.append(Vector2(gx, ground_y(gx)))
        gx += 10.0
    pts.append(Vector2(W, H))
    draw_colored_polygon(pts, Color("2b2f3f") if shadow else Color("4a4f66"))
    pts.remove_at(0)
    pts.remove_at(pts.size() - 1)
    draw_polyline(pts, Color("a9b4d6") if not shadow else Color("5d6a8f"), 3.0)
    draw_rect(Rect2(pad_x - pad_w * 0.5, GROUND_Y - 3, pad_w, 6), UI.COL_ACCENT)
    _text(Vector2(pad_x - 52, GROUND_Y + 28), "PLATAFORMA", 14, UI.COL_ACCENT)

    for s in samples:
        draw_circle(Vector2(s.x, ground_y(s.x) - 10.0), 8.0, Color("ffd84a"))
        draw_arc(Vector2(s.x, ground_y(s.x) - 10.0), 13.0, 0.0, TAU, 20, Color(1, 0.85, 0.3, 0.5), 2.0)
    for ix in ice:
        var b: Vector2 = Vector2(float(ix), ground_y(float(ix)) - 12.0)
        draw_colored_polygon(PackedVector2Array([b + Vector2(0, -14), b + Vector2(11, 0), b + Vector2(0, 14), b + Vector2(-11, 0)]), Color("9fe8ff"))

    # Nave
    if not crashed:
        var c: Vector2 = pos
        if flame:
            draw_texture_rect(TEX_FLAME, Rect2(c.x - 9, c.y + 14, 18, 24.0 + randf() * 14.0), false)
        draw_texture_rect(TEX_SHIP, Rect2(c.x - 16, c.y - 22, 32, 48), false)
        if action_t > 0.0:
            var frac: float = action_t / (1.5 if _obj_done("ice") else 1.2)
            draw_rect(Rect2(c.x - 30, c.y - 40, 60.0 * clampf(frac, 0.0, 1.0), 6), UI.COL_GOOD)
    else:
        var k: float = minf(end_timer * 2.0, 1.0)
        draw_circle(pos, 14.0 + 40.0 * k, Color(1, 0.5, 0.2, 0.5 * (1.0 - k * 0.5)))
        var bs: float = 50.0 + 70.0 * k
        draw_texture_rect(TEX_BOOM, Rect2(pos.x - bs * 0.42, pos.y - bs * 0.5, bs * 0.84, bs), false)

    # HUD
    _bar(20, 20, 220, "Combustible %d%%" % int(fuel / fuel_cap * 100.0), fuel / fuel_cap, UI.COL_WARN)
    _bar(20, 46, 220, "Energía %d%%" % int(energy), energy / 100.0, UI.COL_ACCENT)
    _bar(20, 72, 220, "Casco %d%%" % int(maxf(hull, 0.0)), hull / 100.0, UI.COL_GOOD)
    var secs: int = int(maxf(time_left, 0.0))
    _text(Vector2(W - 190, 36), "Tiempo %02d:%02d" % [floori(secs / 60.0), secs % 60], 22, UI.COL_TEXT)
    var vy_m: float = vel.y / PX_PER_M
    var vx_m: float = vel.x / PX_PER_M
    var ok_speed: bool = absf(vy_m) <= MAX_LAND and absf(vx_m) <= MAX_LAND
    _text(Vector2(W - 190, 64), "Vel. vertical %+.1f m/s" % vy_m, 16, UI.COL_GOOD if absf(vy_m) <= MAX_LAND else UI.COL_BAD)
    _text(Vector2(W - 190, 86), "Vel. horizontal %+.1f m/s" % vx_m, 16, UI.COL_GOOD if absf(vx_m) <= MAX_LAND else UI.COL_BAD)
    _text(Vector2(W - 190, 108), "Altura %d m" % int(maxf(_altitude_px(), 0.0) / PX_PER_M), 16, UI.COL_TEXT if ok_speed else UI.COL_WARN)

    _text(Vector2(20, 130), mission["title"], 18, UI.COL_ACCENT)
    var yy: float = 154.0
    for o in objectives:
        var done: bool = int(o["progress"]) >= int(o["target"])
        _text(Vector2(20, yy), "%s %s (%d/%d)" % ["[X]" if done else "[ ]", o["text"], int(o["progress"]), int(o["target"])], 16, UI.COL_GOOD if done else UI.COL_TEXT)
        yy += 22.0
    if banner_t > 0.0:
        _text(Vector2(W * 0.5 - 330, 150), banner, 20, UI.COL_WARN)
    for ae in active_events:
        _text(Vector2(W * 0.5 - 330, 180), "EVENTO: " + str(ae["def"]["text"]), 18, UI.COL_BAD)
    _text(Vector2(20, H - 14), "W / Flecha arriba: propulsor    A D / Flechas: lateral    E (mantener): extraer o instalar    Esc: abortar", 15, UI.COL_DIM)

    if state != "playing":
        draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.45))
        var won: bool = state == "won"
        _text(Vector2(W * 0.5 - 230, 330), "MISIÓN COMPLETADA" if won else ("MISIÓN ABORTADA" if final_status == "aborted" else "MISIÓN FALLIDA"), 46, UI.COL_GOOD if won else UI.COL_BAD)
        if not won:
            _text(Vector2(W * 0.5 - 230, 375), fail_reason, 22, UI.COL_TEXT)
        _text(Vector2(W * 0.5 - 230, 420), "Enter para continuar", 18, UI.COL_DIM)
