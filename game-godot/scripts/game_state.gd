extends Node
## Estado global del juego (autoload "Game"): jugador, catálogo, progreso y nave elegida.
## Funciona CON o SIN servidor: si la API no responde, usa los datos locales de data.gd.

const Data = preload("res://scripts/data.gd")
const SAVE_PATH := "user://mission_control_save.json"
const MAX_MASS := 600
const START_CREDITS := 500
const MAX_PART_QTY := 3

var online: bool = false
var player_name: String = ""
var user_id: int = -1
var planets: Array = []
var missions: Dictionary = {}
var components: Array = []
var completed: Dictionary = {}      # id de misión -> mejor puntuación
var selected_planet_id: String = ""
var selected_mission_id: String = ""
var ship: Dictionary = {}
var last_run: Dictionary = {}

# ---------------- Conexión ----------------
func check_server() -> void:
    var r: Dictionary = await Api.get_json("/health")
    online = r["ok"] and typeof(r["data"]) == TYPE_DICTIONARY and str(r["data"].get("database", "")) == "connected"

func login(pname: String) -> void:
    player_name = pname.strip_edges()
    user_id = -1
    completed = {}
    _load_save()
    if online:
        var r: Dictionary = await Api.post_json("/users", {"name": player_name})
        if r["ok"]:
            user_id = int(r["data"]["id"])
            var p: Dictionary = await Api.get_json("/users/%d/progress" % user_id)
            if p["ok"]:
                for mid in p["data"].get("completedMissionIds", []):
                    if not completed.has(mid):
                        completed[mid] = 0
        else:
            online = false

func load_catalog() -> void:
    planets = Data.PLANETS.duplicate(true)
    components = Data.COMPONENTS.duplicate(true)
    missions = {}
    for m in Data.MISSIONS:
        missions[m["id"]] = m.duplicate(true)
    if not online:
        return
    var rp: Dictionary = await Api.get_json("/planets")
    var rc: Dictionary = await Api.get_json("/components")
    var rm: Dictionary = await Api.get_json("/missions")
    if rp["ok"] and rc["ok"] and rm["ok"] and rm["data"].size() > 0:
        var fetched: Dictionary = {}
        for m in rm["data"]:
            var d: Dictionary = await Api.get_json("/missions/" + str(m["id"]))
            if d["ok"]:
                fetched[m["id"]] = d["data"]
        if fetched.size() > 0:
            planets = rp["data"]
            components = rc["data"]
            missions = fetched
    else:
        online = false

# ---------------- Progreso ----------------
func is_mission_unlocked(id: String) -> bool:
    var has_pred: bool = false
    for mid in missions:
        if missions[mid].get("unlocksMissionId") == id:
            has_pred = true
            if completed.has(mid):
                return true
    return not has_pred

func is_planet_unlocked(p: Dictionary) -> bool:
    var u = p.get("unlockMissionId")
    return u == null or completed.has(str(u))

func credits() -> int:
    var total: int = START_CREDITS
    for mid in completed:
        if missions.has(mid):
            total += int(missions[mid].get("rewardCredits", 0))
    return total

func _reward_codes() -> Array:
    var codes: Array = []
    for mid in missions:
        for p in missions[mid].get("rewardParts", []):
            if not codes.has(p):
                codes.append(p)
    return codes

func available_codes() -> Array:
    var rewards: Array = _reward_codes()
    var out: Array = []
    for c in components:
        if not rewards.has(c["code"]):
            out.append(c["code"])
    for mid in completed:
        if missions.has(mid):
            for p in missions[mid].get("rewardParts", []):
                if not out.has(p):
                    out.append(p)
    return out

func get_component(code: String) -> Dictionary:
    for c in components:
        if c["code"] == code:
            return c
    return {}

func part_name(code: String) -> String:
    var c: Dictionary = get_component(code)
    return str(c.get("name", code))

# ---------------- Constructor de naves ----------------
func compute_totals(selection: Dictionary) -> Dictionary:
    var t: Dictionary = {
        "totalMass": 0, "totalCost": 0, "fuelCapacity": 0, "cargoCapacity": 0, "hullStrength": 0,
        "energyUse": 0, "energyOutput": 0, "thrust": 0, "batteries": 0, "solarPanels": 0,
    }
    for code in selection:
        var q: int = int(selection[code])
        var c: Dictionary = get_component(str(code))
        if c.is_empty() or q <= 0:
            continue
        t["totalMass"] += int(c["mass"]) * q
        t["totalCost"] += int(c["cost"]) * q
        t["fuelCapacity"] += int(c["fuelCapacity"]) * q
        t["cargoCapacity"] += int(c["cargoCapacity"]) * q
        t["hullStrength"] += int(c["hullStrength"]) * q
        t["energyUse"] += int(c["energyUse"]) * q
        t["energyOutput"] += int(c["energyOutput"]) * q
        t["thrust"] += int(c["thrust"]) * q
        if code == "battery":
            t["batteries"] += q
        if code == "solar_panel":
            t["solarPanels"] += q
    return t

## Filas { text, ok } con el cumplimiento de los requisitos de la misión.
func requirement_rows(totals: Dictionary, selection: Dictionary, mission: Dictionary) -> Array:
    var req: Dictionary = mission.get("shipRequirements", {})
    var min_fuel: int = int(req.get("minFuel", 0))
    var min_cargo: int = int(req.get("minCargo", 0))
    var min_hull: int = int(req.get("minHull", 0))
    var rows: Array = []
    rows.append({"text": "Combustible %d / %d" % [totals["fuelCapacity"], min_fuel], "ok": int(totals["fuelCapacity"]) >= min_fuel})
    rows.append({"text": "Carga %d / %d" % [totals["cargoCapacity"], min_cargo], "ok": int(totals["cargoCapacity"]) >= min_cargo})
    rows.append({"text": "Casco %d / %d" % [totals["hullStrength"], min_hull], "ok": int(totals["hullStrength"]) >= min_hull})
    for part in req.get("requiredParts", []):
        var have: bool = int(selection.get(part, 0)) > 0
        if part == "engine" and int(selection.get("advanced_engine", 0)) > 0:
            have = true
        rows.append({"text": "Pieza: " + part_name(str(part)), "ok": have})
    return rows

# ---------------- Resultados y guardado ----------------
## Registra el resultado localmente. Devuelve true si es la primera vez que se completa.
func record_result(run: Dictionary) -> bool:
    var first: bool = false
    if run["status"] == "completed":
        var mid: String = str(run["missionId"])
        first = not completed.has(mid)
        completed[mid] = maxi(int(completed.get(mid, 0)), int(run["score"]))
        _save()
    return first

func _read_all() -> Dictionary:
    if not FileAccess.file_exists(SAVE_PATH):
        return {}
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f == null:
        return {}
    var parsed = JSON.parse_string(f.get_as_text())
    return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _load_save() -> void:
    var all: Dictionary = _read_all()
    var players = all.get("players", {})
    if typeof(players) == TYPE_DICTIONARY and players.has(player_name):
        var c = players[player_name].get("completed", {})
        if typeof(c) == TYPE_DICTIONARY:
            completed = c.duplicate()

func _save() -> void:
    var all: Dictionary = _read_all()
    if not all.has("players"):
        all["players"] = {}
    all["players"][player_name] = {"completed": completed}
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f != null:
        f.store_string(JSON.stringify(all))
