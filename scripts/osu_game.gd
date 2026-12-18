extends Control
## Мини-игра "osu! внутри osu!-дрочильни": кликай кружки в такт.

const Ring = preload("res://scripts/fx_ring.gd")
const TOTAL := 30
const APPROACH := 0.85
const R := 58.0
const COLORS := [Color("ff66aa"), Color("66ccff"), Color("ffcc33"), Color("aa66ff")]

var notes: Array = []  # {pos, t, num, col, hit}
var t := -1.5
var combo := 0
var max_combo := 0
var score := 0
var counts := {300: 0, 100: 0, 50: 0, 0: 0}
var hud: Label
var combo_lbl: Label
var fx: Control
var finished := false
var _hp := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var vs := get_viewport_rect().size
	# генерим "карту": джампы, стримы, немного хаоса
	var bpm := 160.0
	var beat := 60.0 / bpm
	var time := 0.0
	var pos := vs / 2
	var num := 1
	var col_i := 0
	for i in TOTAL:
		var pattern := i % 10
		var gap := beat if pattern < 6 else beat / 2.0
		var jump := 260.0 if pattern < 6 else 90.0
		var ang := randf() * TAU
		var np := pos + Vector2(cos(ang), sin(ang)) * jump
		np.x = clampf(np.x, 90, vs.x - 90)
		np.y = clampf(np.y, 220, vs.y - 200)
		pos = np
		time += gap
		if i % 5 == 0:
			num = 1
			col_i = (col_i + 1) % COLORS.size()
		notes.append({"pos": pos, "t": time, "num": num, "col": COLORS[col_i], "hit": false})
		num += 1
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.06, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	add_child(bg)
	hud = UI.title("", 30, Color.WHITE)
	hud.position = Vector2(20, 20)
	add_child(hud)
	combo_lbl = UI.title("", 60, Color.WHITE)
	combo_lbl.position = Vector2(20, vs.y - 110)
	add_child(combo_lbl)
	var title := UI.label(L.t("osu! (внутри osu! LEGENDS) - Z/X или тап"), 20, UI.PINK, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.size = Vector2(vs.x, 30)
	title.position = Vector2(0, 70)
	add_child(title)
	fx = Control.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	var quit := UI.button(L.t("ВЫЙТИ"), UI.BG3, Vector2(120, 50), 18)
	quit.position = Vector2(vs.x - 140, 16)
	quit.pressed.connect(queue_free)
	add_child(quit)
	_hud()


func _process(delta: float) -> void:
	if finished:
		return
	t += delta
	for n in notes:
		if not n.hit and t > n.t + 0.3:
			n.hit = true
			_judge(n, 0)
	_hp = clampf(_hp - delta * 0.04, 0.0, 1.0)
	if t > notes[-1].t + 0.6:
		_end()
	queue_redraw()


func _draw() -> void:
	var f: Font = UI.font_heavy
	# HP-бар
	draw_rect(Rect2(20, 120, size.x - 40, 10), Color(1, 1, 1, 0.15))
	draw_rect(Rect2(20, 120, (size.x - 40) * _hp, 10), Color("88ff66").lerp(Color("ff3355"), 1.0 - _hp))
	# рисуем с конца, чтобы первые были сверху
	for i in range(notes.size() - 1, -1, -1):
		var n: Dictionary = notes[i]
		if n.hit:
			continue
		var dt: float = n.t - t
		if dt > APPROACH + 0.3:
			continue
		var a := clampf(1.0 - (dt - APPROACH) / 0.3, 0, 1)
		var k := maxf(0.0, dt / APPROACH)
		var col: Color = n.col
		draw_arc(n.pos, R * (1.0 + 2.2 * k), 0, TAU, 48, Color(col.r, col.g, col.b, a), 4.0, true)
		draw_circle(n.pos, R, Color(col.r, col.g, col.b, 0.9 * a))
		draw_arc(n.pos, R, 0, TAU, 48, Color(1, 1, 1, a), 6.0, true)
		var s := str(n.num)
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		draw_string(f, n.pos + Vector2(-w / 2, 17), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(1, 1, 1, a))


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_click(e.position)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_Z, KEY_X]:
		_click(get_local_mouse_position())
		get_viewport().set_input_as_handled()


func _click(p: Vector2) -> void:
	if finished:
		return
	for n in notes:
		if n.hit:
			continue
		var dt: float = absf(n.t - t)
		if dt > 0.4:
			break  # notelock, как в настоящем осу
		if p.distance_to(n.pos) <= R * 1.1:
			n.hit = true
			var j := 0
			if dt < 0.07:
				j = 300
			elif dt < 0.14:
				j = 100
			elif dt < 0.22:
				j = 50
			_judge(n, j)
			return
		break


func _judge(n: Dictionary, j: int) -> void:
	counts[j] += 1
	if j > 0:
		combo += 1
		max_combo = maxi(max_combo, combo)
		score += j * (1 + combo / 10)
		_hp = minf(1.0, _hp + 0.04)
		Sfx.play("hit", 1.0 + randf() * 0.05)
		var ring: Control = Ring.new()
		ring.position = n.pos
		ring.col = n.col
		ring.r0 = R
		ring.r1 = R * 1.6
		fx.add_child(ring)
	else:
		if combo >= 10:
			Sfx.play("miss")
		combo = 0
		_hp = maxf(0.0, _hp - 0.12)
	var col: Color = {300: Color("66ccff"), 100: Color("88ff66"), 50: Color("ffcc33"), 0: Color("ff3355")}[j]
	if j != 300:
		UI.float_text(fx, n.pos, "X" if j == 0 else str(j), col, 40, 0.5, 30)
	_hud()


func _acc() -> float:
	var total: int = counts[300] + counts[100] + counts[50] + counts[0]
	if total == 0:
		return 100.0
	return 100.0 * (counts[300] * 300 + counts[100] * 100 + counts[50] * 50) / (total * 300.0)


func _hud() -> void:
	hud.text = "%08d    %.2f%%" % [score, _acc()]
	combo_lbl.text = "%dx" % combo


func _end() -> void:
	finished = true
	var acc := _acc()
	var grade := "D"
	if counts[0] == 0 and counts[100] == 0 and counts[50] == 0:
		grade = "SS"
	elif counts[0] == 0 and acc > 90:
		grade = "S"
	elif acc > 85:
		grade = "A"
	elif acc > 75:
		grade = "B"
	elif acc > 60:
		grade = "C"
	var fc: bool = counts[0] == 0
	var rew := {"pp": score / 3 + 200, "hc": score / 40 + 30, "gems": 30 if fc else 0}
	G.add(rew)
	G.quest_add("osu")
	if grade == "SS":
		G.medal("osu_ss")
	G.s.osu_best = maxi(int(G.s.osu_best), score)
	G.save()
	var v := UI.vbox(10)
	var gl := CenterContainer.new()
	gl.add_child(UI.rank_circle(grade, acc / 100.0, 240))
	v.add_child(gl)
	v.add_child(UI.label("FULL COMBO!" if fc else L.t("Комбо: %dx / %d") % [max_combo, TOTAL], 28, UI.PINK, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(L.t("Точность %.2f%%   Скор %d") % [acc, score], 22, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("300: %d   100: %d   50: %d   X: %d" % [counts[300], counts[100], counts[50], counts[0]], 20, Color(1, 1, 1, 0.7), false, HORIZONTAL_ALIGNMENT_CENTER))
	var pp := snappedf(score / 100.0 * (acc / 100.0), 0.01)
	v.add_child(UI.label(L.t("%.2fpp (не засчитано, это мобилка)") % pp, 20, UI.GOLD, false, HORIZONTAL_ALIGNMENT_CENTER))
	if str(int(pp)).contains("727") or str(score).contains("727"):
		v.add_child(UI.label("WYSI!!!", 50, UI.PINK, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.res_row(rew, 26, 34))
	Sfx.play("win" if grade != "D" else "lose")
	UI.popup(L.t("РЕЗУЛЬТАТ"), v, [[L.t("ЕЩЁ РАЗ"), UI.PINK, func():
		var g: Control = load("res://scripts/osu_game.gd").new()
		g.theme = UI.theme
		UI.overlay.add_child(g)], [L.t("ВЫЙТИ"), UI.BG3, null]])
	queue_free()
