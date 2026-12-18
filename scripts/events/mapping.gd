extends Control
## Ивент "Школа маппинга Сотаркса": Сотаркс ставит джампы в редакторе, ты повторяешь по порядку.
## Каждый раунд +1 кружок. 10 раундов - карта ранкнута.

signal finished(score: int)

const FIELD := Rect2(30, 300, 660, 800)
const R := 46.0
const ROUNDS := 10
const PRAISE := [
	"Джамп 1-2. Классика. Других паттернов нет.", "Это можно ставить 400 раз подряд. Я проверял.",
	"Ранкнуто. Даже моды не смотрели.", "QAT плачет, а мы фармим.", "Отлично. Ещё джамп, и ты маппер.",
	"Я так замапил всю дискографию.", "Ровно 1:27 драйна. Как я учил.", "Красиво. Теперь скопируй это в 400 карт.",
	"Ты чувствуешь фарм. Это дар.", "Почти как у меня. Почти.",
]
const COLS := [Color("ff66aa"), Color("66ccff"), Color("ffcc22"), Color("88da20")]

var round_n := 0
var over := false
var _seq: Array = []      # Vector2
var _shown: Array = []    # {pos, num, a, ring}
var _placed: Array = []   # {pos, num, ok}
var _state := "intro"
var _idx := 0
var _bubble: Label
var _round_lbl: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var bg := ColorRect.new()
	bg.color = UI.hsl(205, 0.3, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var top := UI.hbox(14)
	top.position = Vector2(20, 30)
	top.size = Vector2(680, 270)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card: Control = UI.hero_card("sotarks", 1, 1, Vector2(150, 190))
	card.show_level = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(card)
	var tv := UI.vbox(8)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(UI.chip(UI.IC.map + L.t("  ИВЕНТ"), UI.BLUE, 15))
	tv.add_child(UI.title(L.t("ШКОЛА МАППИНГА"), 32, Color.WHITE))
	_round_lbl = UI.label("", 20, UI.YELLOW, true)
	tv.add_child(_round_lbl)
	var bp := UI.panel(UI.BG3, 12, UI.BLUE, 2, 12)
	bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble = UI.wrap_label("", 18, Color.WHITE)
	bp.add_child(_bubble)
	tv.add_child(bp)
	top.add_child(tv)
	add_child(top)
	var hint := UI.label("osu! editor  ·  Compose  ·  Grid 4", 15, UI.DIM)
	hint.position = Vector2(FIELD.position.x, FIELD.end.y + 12)
	add_child(hint)
	_say(L.t("Школа маппинга! Смотри, куда я ставлю кружки, и повтори по порядку. Это джампы. Других паттернов не бывает."))
	_update_round()
	get_tree().create_timer(2.2).timeout.connect(_next_round)


func _say(t: String) -> void:
	_bubble.text = "Sotarks: " + L.t(t)


func _update_round() -> void:
	_round_lbl.text = L.t("Раунд %d / %d  ·  кружков: %d") % [mini(round_n + 1, ROUNDS), ROUNDS, 3 + round_n]


func _next_round() -> void:
	if over or not is_inside_tree():
		return
	_update_round()
	_placed.clear()
	_shown.clear()
	_seq.clear()
	var n := 3 + round_n
	var p := Vector2(randf_range(FIELD.position.x + 80, FIELD.end.x - 80), randf_range(FIELD.position.y + 80, FIELD.end.y - 80))
	for i in n:
		_seq.append(p)
		# следующий джамп: далеко и в другую сторону (паттерн Сотаркса)
		for tries in 30:
			var q := Vector2(randf_range(FIELD.position.x + R + 8, FIELD.end.x - R - 8), randf_range(FIELD.position.y + R + 8, FIELD.end.y - R - 8))
			var far := q.distance_to(p) > 190.0
			for prev in _seq:
				if q.distance_to(prev) < R * 1.6:
					far = false
			if far:
				p = q
				break
	_state = "show"
	var step := maxf(0.38, 0.62 - round_n * 0.025)
	for i in n:
		get_tree().create_timer(0.3 + step * i).timeout.connect(func():
			if over or not is_inside_tree():
				return
			_shown.append({"pos": _seq[i], "num": i + 1, "a": 1.0, "ring": 1.0})
			Sfx.play("pop", 0.9 + i * 0.06, -6.0))
	get_tree().create_timer(0.3 + step * n + 0.5).timeout.connect(func():
		if over or not is_inside_tree():
			return
		_shown.clear()
		_state = "input"
		_idx = 0
		_say(L.t("Твоя очередь. Ставь в том же порядке. Без самодеятельности.")))


func _process(delta: float) -> void:
	_t += delta
	for s in _shown:
		s.ring = maxf(0.0, s.ring - delta * 2.2)
	queue_redraw()


func _draw() -> void:
	# сетка редактора
	draw_rect(FIELD, Color(0, 0, 0, 0.35))
	var g := 40.0
	var x := FIELD.position.x
	while x <= FIELD.end.x + 0.1:
		draw_line(Vector2(x, FIELD.position.y), Vector2(x, FIELD.end.y), Color(1, 1, 1, 0.07 if int((x - FIELD.position.x) / g) % 4 else 0.16), 2.0)
		x += g
	var y := FIELD.position.y
	while y <= FIELD.end.y + 0.1:
		draw_line(Vector2(FIELD.position.x, y), Vector2(FIELD.end.x, y), Color(1, 1, 1, 0.07 if int((y - FIELD.position.y) / g) % 4 else 0.16), 2.0)
		y += g
	draw_rect(FIELD, Color(0.4, 0.8, 1.0, 0.5), false, 2.0)
	# линии между кружками Сотаркса (как follow points)
	for i in range(1, _shown.size()):
		draw_dashed_line(_shown[i - 1].pos, _shown[i].pos, Color(1, 1, 1, 0.25), 3.0, 14.0)
	for s in _shown:
		_circle(s.pos, s.num, COLS[(s.num - 1) / 4 % COLS.size()], s.a)
		if s.ring > 0.0:
			draw_arc(s.pos, R * (1.0 + s.ring * 1.6), 0, TAU, 48, Color(1, 1, 1, 0.8 * (1.0 - s.ring * 0.3)), 3.0, true)
	for pl in _placed:
		_circle(pl.pos, pl.num, COLS[(pl.num - 1) / 4 % COLS.size()] if pl.ok else Color("ff3344"), 1.0)


func _circle(p: Vector2, num: int, col: Color, a: float) -> void:
	draw_circle(p, R + 4, Color(1, 1, 1, a))
	draw_circle(p, R, Color(col, a))
	draw_circle(p, R * 0.82, Color(col.darkened(0.25), a))
	var s := str(num)
	var fs := 34
	var w := UI.font_heavy.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(UI.font_heavy, p + Vector2(-w / 2, fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, a))


func _gui_input(e: InputEvent) -> void:
	if over or _state != "input":
		return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = e.position
	if not FIELD.has_point(pos):
		return
	var want: Vector2 = _seq[_idx]
	if pos.distance_to(want) <= R * 1.25:
		_placed.append({"pos": want, "num": _idx + 1, "ok": true})
		_idx += 1
		Sfx.play("hit", 0.9 + _idx * 0.05)
		if _idx >= _seq.size():
			_state = "wait"
			round_n += 1
			Sfx.play("coin")
			if round_n >= ROUNDS:
				_say(L.t("Карта РАНКНУТА. 400 из 400. Теперь ты как я."))
				get_tree().create_timer(1.0).timeout.connect(func(): _end(true))
				return
			_say(PRAISE[(round_n - 1) % PRAISE.size()])
			UI.float_text(self, want, "RANKED", UI.YELLOW, 30)
			get_tree().create_timer(1.1).timeout.connect(_next_round)
	else:
		_placed.append({"pos": pos, "num": _idx + 1, "ok": false})
		_shown = [{"pos": want, "num": _idx + 1, "a": 0.5, "ring": 1.0}]
		_state = "wait"
		Sfx.play("miss")
		UI.shake(self, 10.0, 0.3)
		_say(L.t("Это не джамп 1-2. Ты сломал паттерн. Карта уходит в graveyard."))
		get_tree().create_timer(1.6).timeout.connect(func(): _end(false))


func _end(win: bool) -> void:
	if over:
		return
	over = true
	var v := UI.vbox(12)
	v.add_child(UI.wrap_label(L.t("Sotarks доволен. Твоя карта в ранкеде. Её будут фармить 10 лет.") if win else L.t("Sotarks: \"Ничего, у меня тоже первые 300 карт были в graveyard.\""), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.title(L.t("РАУНДОВ: %d / %d") % [round_n, ROUNDS], 38, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER))
	Sfx.play("win" if win else "lose")
	UI.popup(L.t("КАРТА РАНКНУТА!") if win else "GRAVEYARD", v, [[L.t("ЗАБРАТЬ НАГРАДУ"), UI.PINK, func():
		queue_free()
		finished.emit(round_n), true]], false, 600, UI.IC.map)
