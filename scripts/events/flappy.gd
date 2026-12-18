extends Control
## Ивент "Flappy osu!": курсор летит между слайдерами. Тап - взмах.
## Каждая пройденная пара слайдеров = +1, кружок в просвете = +300 очков сверху.

signal finished(score: int)

const GRAV := 1750.0
const FLAP := -600.0
const X := 200.0
const RAD := 20.0
const W := 96.0
const TOP := 150.0
const BOT := 1250.0

var score := 0
var bonus := 0
var over := false
var _started := false
var _y := 640.0
var _vy := 0.0
var _pipes: Array = []   # {x, gap_y, gap, passed, coin}
var _spawn := 0.0
var _speed := 250.0
var _trail: Array = []
var _t := 0.0
var _score_lbl: Label
var _hint: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var bg := ColorRect.new()
	bg.color = UI.hsl(270, 0.3, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var tri := UI.triangles(UI.hsl(270, 0.35, 0.12), 1.0)
	tri.show_behind_parent = true
	tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tri)
	var head := UI.vbox(0)
	head.position = Vector2(22, 26)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(UI.chip(UI.IC.mouse + L.t("  ИВЕНТ"), Color("88da20"), 15))
	head.add_child(UI.title("FLAPPY osu!", 34, Color.WHITE))
	add_child(head)
	_score_lbl = UI.title("0", 64, Color.WHITE)
	_score_lbl.position = Vector2(560, 30)
	_score_lbl.add_theme_font_override("font", UI.font_italic)
	add_child(_score_lbl)
	_hint = UI.label(L.t("тапни, чтобы лететь"), 26, UI.YELLOW, true, HORIZONTAL_ALIGNMENT_CENTER)
	_hint.position = Vector2(0, 760)
	_hint.size = Vector2(720, 40)
	add_child(_hint)


func _gui_input(e: InputEvent) -> void:
	if over:
		return
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed):
		_flap()


func _unhandled_key_input(e: InputEvent) -> void:
	if not over and e.pressed and not e.echo and e is InputEventKey and e.keycode in [KEY_SPACE, KEY_Z, KEY_X]:
		get_viewport().set_input_as_handled()
		_flap()


func _flap() -> void:
	if not _started:
		_started = true
		_hint.visible = false
	_vy = FLAP
	Sfx.play("click", 1.3, -8.0)


func _process(delta: float) -> void:
	_t += delta
	if _started and not over:
		_vy += GRAV * delta
		_y += _vy * delta
		_speed = minf(420.0, 250.0 + score * 5.0)
		_spawn -= delta
		if _spawn <= 0.0:
			_spawn = 1.55
			var gap := maxf(230.0, 330.0 - score * 4.0)
			_pipes.append({"x": 760.0, "gap_y": randf_range(TOP + gap / 2 + 60, BOT - gap / 2 - 60), "gap": gap, "passed": false, "coin": true})
		for p in _pipes:
			p.x -= _speed * delta
			if not p.passed and p.x + W < X:
				p.passed = true
				score += 1
				_score_lbl.text = str(score)
				Sfx.play("coin", 1.0, -8.0)
			if p.coin and absf(p.x + W / 2 - X) < RAD + 24 and absf(p.gap_y - _y) < RAD + 24:
				p.coin = false
				bonus += 300
				UI.float_text(self, Vector2(X - 40, _y - 60), "300", Color("66ccff"), 34, 0.6, 50)
				Sfx.play("hit", 1.2, -6.0)
			if _hits(p):
				_crash()
		_pipes = _pipes.filter(func(p): return p.x > -W - 20)
		if _y < TOP or _y > BOT:
			_crash()
	elif not _started:
		_y = 640.0 + sin(_t * 3.0) * 18.0
	_trail.push_front(Vector2(X, _y))
	if _trail.size() > 14:
		_trail.pop_back()
	queue_redraw()


func _hits(p: Dictionary) -> bool:
	if X + RAD < p.x or X - RAD > p.x + W:
		return false
	return _y - RAD < p.gap_y - p.gap / 2 or _y + RAD > p.gap_y + p.gap / 2


func _draw() -> void:
	draw_line(Vector2(0, TOP), Vector2(720, TOP), Color(1, 1, 1, 0.15), 2.0)
	draw_line(Vector2(0, BOT), Vector2(720, BOT), Color(1, 1, 1, 0.15), 2.0)
	for p in _pipes:
		_slider(Rect2(p.x, TOP - 40, W, p.gap_y - p.gap / 2 - TOP + 40), false)
		_slider(Rect2(p.x, p.gap_y + p.gap / 2, W, BOT + 40 - p.gap_y - p.gap / 2), true)
		if p.coin:
			var c := Vector2(p.x + W / 2, p.gap_y)
			var pul := 1.0 + 0.08 * sin(_t * 8.0)
			draw_circle(c, 24 * pul + 3, Color.WHITE)
			draw_circle(c, 24 * pul, Color("66ccff"))
			draw_arc(c, 24 * pul + 10, 0, TAU, 32, Color(1, 1, 1, 0.5), 2.0, true)
	# курсор с трейлом
	for i in range(_trail.size() - 1, -1, -1):
		var a := 0.5 * (1.0 - float(i) / _trail.size())
		draw_circle(_trail[i] - Vector2(i * 6, 0), RAD * (1.0 - i * 0.05), Color(1.0, 0.85, 0.3, a))
	draw_circle(Vector2(X, _y), RAD + 4, Color.WHITE)
	draw_circle(Vector2(X, _y), RAD, Color("ffcc22"))
	draw_circle(Vector2(X, _y), RAD * 0.45, Color.WHITE)


## Слайдер-труба: розовое тело с белой обводкой и скруглёнными концами.
func _slider(r: Rect2, ball_top: bool) -> void:
	if r.size.y <= 0:
		return
	var rad := W / 2
	var body := Color("ff66aa")
	var c1 := Vector2(r.position.x + rad, r.position.y + rad)
	var c2 := Vector2(r.position.x + rad, r.end.y - rad)
	draw_circle(c1, rad, Color.WHITE)
	draw_circle(c2, rad, Color.WHITE)
	draw_rect(Rect2(r.position.x, c1.y, W, maxf(0.0, c2.y - c1.y)), Color.WHITE)
	draw_circle(c1, rad - 5, body.darkened(0.35))
	draw_circle(c2, rad - 5, body.darkened(0.35))
	draw_rect(Rect2(r.position.x + 5, c1.y, W - 10, maxf(0.0, c2.y - c1.y)), body.darkened(0.35))
	# шарик слайдера у просвета
	draw_circle(c1 if ball_top else c2, rad - 14, body)


func _crash() -> void:
	if over:
		return
	over = true
	Sfx.play("miss")
	UI.shake(self, 14.0, 0.35)
	var v := UI.vbox(12)
	v.add_child(UI.wrap_label(L.t("Курсор врезался в слайдер. Слайдербрейк!"), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.title(L.t("СЧЁТ: %d") % score, 42, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER))
	if bonus > 0:
		v.add_child(UI.label(L.t("кружков собрано: %d (+%d очков)") % [bonus / 300, bonus], 18, UI.BLUE, true, HORIZONTAL_ALIGNMENT_CENTER))
	get_tree().create_timer(0.6).timeout.connect(func():
		UI.popup("SLIDERBREAK", v, [[L.t("ЗАБРАТЬ НАГРАДУ"), UI.PINK, func():
			queue_free()
			finished.emit(score + bonus / 300), true]], false, 600, UI.IC.mouse))
