extends Control
## osu!-печенька: пульсирует в бит, вокруг - визуализатор как в главном меню lazer.

signal clicked

var bpm := 160.0
var text := "osu!"
var visualiser := true
var _t := 0.0
var _bars: PackedFloat32Array
var _tris: Array = []
var _hover := false
var _kick := 0.0


func _ready() -> void:
	_bars.resize(64)
	for i in 14:
		_tris.append({"p": Vector2(randf_range(-1, 1), randf_range(-1, 1)), "s": randf_range(0.15, 0.45), "v": randf_range(0.04, 0.12), "c": randf_range(0.0, 0.12)})
	mouse_entered.connect(func(): _hover = true)
	mouse_exited.connect(func(): _hover = false)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var c := size / 2
		if e.position.distance_to(c) < minf(size.x, size.y) * 0.36:
			_kick = 1.0
			Sfx.play("hit")
			clicked.emit()


func _process(delta: float) -> void:
	_t += delta
	_kick = maxf(0.0, _kick - delta * 3.0)
	var beat := fmod(_t * bpm / 60.0, 1.0)
	for i in _bars.size():
		var target := 0.0
		if beat < 0.15 or randf() < 0.08:
			target = randf_range(0.2, 1.0) * (1.0 - beat)
		_bars[i] = maxf(_bars[i] - delta * 1.8, target)
	for t in _tris:
		t.p.y -= t.v * delta
		if t.p.y < -1.3:
			t.p = Vector2(randf_range(-1, 1), 1.3)
	queue_redraw()


func _draw() -> void:
	var c := size / 2
	var beat := fmod(_t * bpm / 60.0, 1.0)
	var pulse := 1.0 + 0.035 * pow(1.0 - beat, 3.0) + 0.06 * _kick + (0.02 if _hover else 0.0)
	var r := minf(size.x, size.y) * 0.34 * pulse
	# визуализатор
	if visualiser:
		var n := _bars.size()
		for i in n:
			var a := TAU * i / n + _t * 0.15
			var len := r * 0.45 * _bars[i]
			var d := Vector2(cos(a), sin(a))
			draw_line(c + d * (r + 6), c + d * (r + 6 + len), Color(1, 1, 1, 0.22), r * 0.07, true)
	# тень
	draw_circle(c + Vector2(0, 6), r * 1.02, Color(0, 0, 0, 0.3))
	# белое кольцо
	draw_circle(c, r, Color.WHITE)
	var ri := r * 0.86
	draw_circle(c, ri, Color("ff66aa"))
	# треугольники внутри
	for t in _tris:
		var p: Vector2 = c + t.p * ri
		var s: float = t.s * ri
		if p.distance_to(c) + s * 0.5 < ri:
			var col := Color("ff66aa").lightened(t.c)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 0.57), p + Vector2(s * 0.5, s * 0.29), p + Vector2(-s * 0.5, s * 0.29)]), col)
	# надпись
	var f: Font = UI.font_heavy
	var fs := int(r * 0.62)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, c + Vector2(-w / 2, fs * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	# мигание на бит
	if beat < 0.1:
		draw_circle(c, ri, Color(1, 1, 1, 0.12 * (1.0 - beat / 0.1)))
