extends Control
## Осу-шный хит-бёрст: расширяющееся кольцо.

var col := Color("ff66aa")
var r0 := 24.0
var r1 := 80.0
var speed := 2.6
var t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta * speed
	if t >= 1.0:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var e := 1.0 - pow(1.0 - t, 3.0)
	var r := lerpf(r0, r1, e)
	var a := 1.0 - t
	draw_circle(Vector2.ZERO, r * 0.8, Color(col.r, col.g, col.b, a * 0.25))
	draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1, 1, 1, a), 5.0 * a + 1.0, true)
	draw_arc(Vector2.ZERO, r * 0.86, 0, TAU, 40, Color(col.r, col.g, col.b, a), 4.0 * a + 1.0, true)
