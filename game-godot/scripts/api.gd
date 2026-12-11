extends Node
## Cliente HTTP de la API (autoload "Api"). Devuelve siempre { ok, status, data }.

var base_url: String = "http://localhost:3000/api"

func request(method: int, path: String, body = null) -> Dictionary:
    var http := HTTPRequest.new()
    http.timeout = 4.0
    add_child(http)
    var headers := PackedStringArray(["Content-Type: application/json"])
    var payload: String = ""
    if body != null:
        payload = JSON.stringify(body)
    var err: int = http.request(base_url + path, headers, method, payload)
    if err != OK:
        http.queue_free()
        return {"ok": false, "status": 0, "data": {"error": {"message": "No se pudo iniciar la petición"}}}
    var res = await http.request_completed
    http.queue_free()
    if res[0] != HTTPRequest.RESULT_SUCCESS:
        return {"ok": false, "status": 0, "data": {"error": {"message": "Sin conexión con el servidor"}}}
    var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
    var parsed = JSON.parse_string(text)
    return {"ok": res[1] >= 200 and res[1] < 300, "status": res[1], "data": parsed}

func get_json(path: String) -> Dictionary:
    return await request(HTTPClient.METHOD_GET, path)

func post_json(path: String, body: Dictionary) -> Dictionary:
    return await request(HTTPClient.METHOD_POST, path, body)

## Texto de error legible a partir de una respuesta fallida.
func error_text(r: Dictionary) -> String:
    var d = r.get("data")
    if typeof(d) == TYPE_DICTIONARY and d.has("error"):
        var msg: String = str(d["error"].get("message", "Error"))
        var det = d["error"].get("details")
        if typeof(det) == TYPE_ARRAY and det.size() > 0:
            msg += "\n- " + "\n- ".join(PackedStringArray(det))
        return msg
    return "Error desconocido"
