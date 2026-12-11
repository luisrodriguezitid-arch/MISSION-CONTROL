extends Control
## Fondo espacial: imagen de nebulosa + estrellas con parallax. Se agrega con UI.add_backdrop(self).

var bg: Texture2D = preload("res://assets/bg_space.png")
var stars: Array = []
var t: float = 0.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var rng := RandomNumberGenerator.new()
    rng.seed = 42
    for i in 90:
        stars.append({"p": Vector2(rng.randf(), rng.randf()), "s": rng.randf_range(0.6, 2.2),
            "v": rng.randf_range(4.0, 22.0), "ph": rng.randf() * 6.28})

func _process(delta: float) -> void:
    t += delta
    queue_redraw()

func _draw() -> void:
    draw_texture_rect(bg, Rect2(Vector2.ZERO, size), false)
    for st in stars:
        var x: float = fposmod(st["p"].x * size.x - t * st["v"], size.x)
        var a: float = 0.5 + 0.5 * sin(t * 1.5 + st["ph"])
        draw_circle(Vector2(x, st["p"].y * size.y), st["s"], Color(1, 1, 1, 0.3 + 0.6 * a))
