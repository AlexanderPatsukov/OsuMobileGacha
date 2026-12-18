extends Control
## Фон из плывущих вверх треугольников - фирменная штука osu!lazer.

var base := Color("2a1f2a")
var density := 1.0
var speed := 1.0
var gradient := true
var tris: Array = []
var _last_size := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_spawn)
	_spawn()


func _spawn() -> void:
	if size == _last_size and not tris.is_empty():
		return
	_last_size = size
	tris.clear()
	var area := maxf(size.x * size.y, 1.0)
	var n := int(clampf(area / 9000.0 * density, 6, 120))
	for i in n:
		tris.append(_tri(randf() * maxf(size.y, 1.0)))


func _tri(y: float) -> Dictionary:
	var s := randf_range(0.25, 1.0)
	s = s * s
	return {
		"x": randf() * maxf(size.x, 1.0), "y": y, "s": 30.0 + 170.0 * s,
		"c": base.lightened(randf_range(-0.04, 0.14)) if randf() < 0.7 else base.darkened(randf_range(0.0, 0.25)),
		"v": randf_range(12.0, 30.0),
	}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for t in tris:
		t.y -= t.v * delta * speed * (0.6 + 0.4 * (1.0 - t.s / 200.0))
		if t.y + t.s < 0:
			var nt := _tri(size.y + 10)
			t.x = nt.x
			t.y = size.y + t.s
			t.s = nt.s
			t.c = nt.c
	queue_redraw()


func _draw() -> void:
	if gradient:
		draw_rect(Rect2(Vector2.ZERO, size), base)
	# все треугольники одним вызовом (один draw call вместо сотни)
	var n := tris.size()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	pts.resize(n * 3)
	cols.resize(n * 3)
	idx.resize(n * 3)
	var h := 0.866
	for i in n:
		var t: Dictionary = tris[i]
		var s: float = t.s
		var p := Vector2(t.x, t.y)
		var c: Color = t.c
		pts[i * 3] = p + Vector2(0, -s * h * 0.66)
		pts[i * 3 + 1] = p + Vector2(s * 0.5, s * h * 0.33)
		pts[i * 3 + 2] = p + Vector2(-s * 0.5, s * h * 0.33)
		for j in 3:
			cols[i * 3 + j] = c
			idx[i * 3 + j] = i * 3 + j
	if n > 0:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
