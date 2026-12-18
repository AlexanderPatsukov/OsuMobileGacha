extends Control
## Ивент "Нашествие хейтерков": комментарии хейтеров падают на канал NEKOREZKA.
## Тапай хейтеров (БАН), не трогай фанатов. Каждые 20 секунд - Главный Хейтер.

signal finished(score: int)

const DUR := 60.0
const TOP := 190.0
const HATE := [
	"некорезка кринж", "отписка", "осу мертва с 2015", "кто это вообще смотрит", "дизлайк не глядя",
	"раньше было лучше", "где лазер", "мрекк бы лучше сыграл", "скучно, 2/10", "ты на мышке играешь что ли",
	"это не мем, это кринж", "автор продался", "реклама дрочильни? отписка", "вернись в 2019",
	"сколько тебе заплатили", "ненавижу осу (играю 8 лет)", "фу гача", "где FC?", "чокнул - удаляй канал",
	"мой кот играет лучше", "опять про мрекка", "кликбейт", "я досмотрел до конца и мне не понравилось",
	"ставлю дизлайк с 5 аккаунтов", "мама, он опять про осу",
]
const LOVE := [
	"лучший канал по осу", "некорезка топ", "лайк не глядя", "подписался с двух акков", "жду новый видос",
	"WYSI", "ахахах база", "смотрю с самого начала",
]
const BOSS := [
	"я написал коммент под каждым видео. 727 раз.", "у меня 40 твинков и все отписались", "я пожаловался на канал 727 раз",
]

var t := 0.0
var rep := 100.0
var score := 0
var over := false
var _spawn := 0.6
var _bosses := 0
var _items: Array = []  # {n, speed, fan, hp, boss}
var _layer: Control
var _rep_bar: ProgressBar
var _time_lbl: Label
var _score_lbl: Label
var _chan: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var bg := ColorRect.new()
	bg.color = UI.hsl(355, 0.35, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(UI.triangles(UI.hsl(355, 0.4, 0.13), 1.2))
	# шапка
	var head := UI.vbox(2)
	head.position = Vector2(22, 30)
	head.size = Vector2(676, 140)
	head.add_child(UI.chip(UI.IC.shield + L.t("  ИВЕНТ"), UI.RED, 15))
	head.add_child(UI.title(L.t("НАШЕСТВИЕ ХЕЙТЕРКОВ"), 34, Color.WHITE))
	var hr := UI.hbox(16)
	_time_lbl = UI.label("", 22, UI.YELLOW, true)
	hr.add_child(_time_lbl)
	_score_lbl = UI.label("", 22, Color.WHITE, true)
	hr.add_child(_score_lbl)
	head.add_child(hr)
	head.add_child(UI.label(L.t("тапай хейтеров - бан. фанатов не трогай!"), 16, UI.LIGHT))
	add_child(head)
	_layer = Control.new()
	_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer)
	# канал внизу
	_chan = PanelContainer.new()
	_chan.add_theme_stylebox_override("panel", UI.sb(UI.BG4, 14, UI.YT_RED, 3, 14))
	_chan.position = Vector2(16, 1110)
	_chan.size = Vector2(688, 150)
	_chan.custom_minimum_size = Vector2(688, 150)
	var cv := UI.vbox(8)
	var ch := UI.hbox(12)
	ch.add_child(UI.icon_label(UI.IC.youtube, 40, UI.YT_RED))
	var cn := UI.vbox(0)
	cn.add_child(UI.title("NEKOREZKA", 28, Color.WHITE))
	cn.add_child(UI.label(L.t("репутация канала"), 15, UI.LIGHT))
	ch.add_child(cn)
	cv.add_child(ch)
	_rep_bar = UI.progress(100, 100, UI.YT_RED, 16)
	cv.add_child(_rep_bar)
	_chan.add_child(cv)
	add_child(_chan)
	_tick_hud()


func _process(delta: float) -> void:
	if over:
		return
	t += delta
	var k := clampf(t / DUR, 0.0, 1.0)
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = lerpf(1.15, 0.42, k) * randf_range(0.8, 1.2)
		_spawn_one(randf() < 0.18)
	if t >= 20.0 * (_bosses + 1) and t < DUR - 4.0:
		_bosses += 1
		_spawn_boss()
	for it in _items.duplicate():
		var n: Control = it.n
		if not is_instance_valid(n):
			_items.erase(it)
			continue
		n.position.y += it.speed * delta
		if n.position.y + n.size.y >= _chan.position.y + 10:
			_items.erase(it)
			_reach(it)
	_tick_hud()
	if rep <= 0.0:
		_end(false)
	elif t >= DUR:
		_end(true)


func _tick_hud() -> void:
	_time_lbl.text = UI.IC.clock + " %d" % ceili(maxf(0.0, DUR - t))
	_score_lbl.text = UI.IC.shield + L.t(" забанено: %d") % score
	_rep_bar.value = rep


func _bubble(nick: String, text: String, col: Color, w: float, fs := 18) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UI.sb(UI.BG5, 12, col, 2, 12)
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 8
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size.x = w
	var v := UI.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nl := UI.label(nick, 15, col, true)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nl)
	var tl := UI.wrap_label(text, fs, Color.WHITE)
	tl.custom_minimum_size.x = w - 28
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tl)
	p.add_child(v)
	return p


func _spawn_one(fan: bool) -> void:
	var text: String = L.t((LOVE if fan else HATE).pick_random())
	var p := _bubble(DB.random_nick(), (UI.IC.heart + " " if fan else "") + text, Color("88da20") if fan else UI.RED, 290.0)
	_layer.add_child(p)
	p.reset_size()
	p.position = Vector2(randf_range(16, 720 - 306), TOP)
	var it := {"n": p, "speed": lerpf(95.0, 230.0, t / DUR) * randf_range(0.8, 1.2), "fan": fan, "hp": 1, "boss": false}
	_items.append(it)
	p.gui_input.connect(func(e): _on_tap(e, it))
	p.scale = Vector2(0.6, 0.6)
	p.pivot_offset = Vector2(145, 30)
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.15)


func _spawn_boss() -> void:
	var p := _bubble(L.t("ГЛАВНЫЙ ХЕЙТЕР"), UI.IC.skull + " " + L.t(String(BOSS.pick_random())), Color("ff2244"), 420.0, 22)
	_layer.add_child(p)
	p.reset_size()
	p.position = Vector2(150, TOP)
	var it := {"n": p, "speed": 55.0, "fan": false, "hp": 10, "boss": true}
	_items.append(it)
	p.gui_input.connect(func(e): _on_tap(e, it))
	p.pivot_offset = Vector2(210, 40)
	UI.shake(self, 10.0, 0.3)
	Sfx.play("ult", 0.8, -6.0)


func _on_tap(e: InputEvent, it: Dictionary) -> void:
	if over or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var n: Control = it.n
	if not is_instance_valid(n) or not it in _items:
		return
	if it.fan:
		_items.erase(it)
		rep = maxf(0.0, rep - 8.0)
		UI.float_text(self, n.position + Vector2(40, 0), L.t("ЭТО ЖЕ ФАНАТ!"), Color("88da20"), 26)
		Sfx.play("miss")
		_pop(n, L.t("ОТПИСКА"), Color("88da20"))
		return
	it.hp -= 1
	if it.hp > 0:
		Sfx.play("hit", 1.4, -4.0)
		n.scale = Vector2(1.08, 1.08)
		n.create_tween().tween_property(n, "scale", Vector2.ONE, 0.1)
		UI.float_text(self, n.position + Vector2(randf_range(40, 360), 10), "-1", UI.YELLOW, 24, 0.5, 40)
		return
	_items.erase(it)
	score += 5 if it.boss else 1
	Sfx.play("hit")
	UI.float_text(self, n.position + Vector2(60, 0), "+5" if it.boss else "+1", UI.YELLOW, 30)
	_pop(n, L.t("БАН"), UI.RED)


## Штамп "БАН" поверх комментария и исчезновение.
func _pop(n: Control, stamp: String, col: Color) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UI.title(stamp, 40, col)
	s.rotation = -0.25
	s.add_theme_constant_override("outline_size", 8)
	s.add_theme_color_override("font_outline_color", Color.BLACK)
	s.position = n.position + Vector2(n.size.x / 2 - 50, 0)
	add_child(s)
	var tw := create_tween().set_parallel()
	tw.tween_property(n, "modulate:a", 0.0, 0.3)
	tw.tween_property(s, "modulate:a", 0.0, 0.6).set_delay(0.3)
	tw.chain().tween_callback(func():
		n.queue_free()
		s.queue_free())


func _reach(it: Dictionary) -> void:
	var n: Control = it.n
	if it.fan:
		rep = minf(100.0, rep + 3.0)
		UI.float_text(self, Vector2(n.position.x + 60, _chan.position.y - 40), L.t("+лайк"), Color("88da20"), 24)
	else:
		rep = maxf(0.0, rep - (35.0 if it.boss else 12.0))
		UI.float_text(self, Vector2(n.position.x + 60, _chan.position.y - 40), L.t("-репутация"), UI.RED, 26)
		UI.shake(_chan, 12.0, 0.3)
		Sfx.play("miss", 1.2, -4.0)
	n.queue_free()


func _end(win: bool) -> void:
	over = true
	for it in _items:
		if is_instance_valid(it.n):
			it.n.queue_free()
	_items.clear()
	var v := UI.vbox(12)
	v.add_child(UI.wrap_label(L.t("Канал выстоял! Хейтеры ушли писать под видео mrekk.") if win else L.t("Репутация канала: 0. Хейтеры победили... на этот раз."), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.title(L.t("ЗАБАНЕНО: %d") % score, 40, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER))
	Sfx.play("win" if win else "lose")
	UI.popup(L.t("КАНАЛ СПАСЁН!") if win else L.t("КАНАЛ ОТМЕНИЛИ"), v, [[L.t("ЗАБРАТЬ НАГРАДУ"), UI.PINK, func():
		queue_free()
		finished.emit(score), true]], false, 600, UI.IC.shield)
