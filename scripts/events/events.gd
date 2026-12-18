extends RefCounted
## Ивенты: выпадающая панель в главном меню, мини-игры (хейтерки, школа маппинга, flappy osu!)
## и мега-баннер NEKOREZKA со своим "донатным" интерфейсом.

const Story = preload("res://scripts/story.gd")
const FREE_TRIES := 3
const LIST := [
	{"id": "neko", "name": "МЕГА-СЕЗОН NEKOREZKA", "sub": "лучшие цены сезона · до -99%", "icon": "crown", "col": "ffcc22", "end": 0},
	{"id": "haters", "name": "Нашествие хейтерков", "sub": "баньте хейтеров, спасайте канал", "icon": "shield", "col": "ff5a5a", "end": 2},
	{"id": "mapping", "name": "Школа маппинга Сотаркса", "sub": "повтори джампы за мастером", "icon": "map", "col": "66ccff", "end": 4},
	{"id": "flappy", "name": "Flappy osu!", "sub": "пролети между слайдерами", "icon": "mouse", "col": "88da20", "end": 6},
]
const GAMES := {
	"haters": "res://scripts/events/haters.gd",
	"mapping": "res://scripts/events/mapping.gd",
	"flappy": "res://scripts/events/flappy.gd",
}
const REVIEWS := [
	"купил пак шейха, мама в шоке, я в топ-1 арены", "пак бомжа - лучшие 99 рублей в моей жизни",
	"взял мажора, выпал ваком. плачу от счастья", "цены как в 2007, не верил, пока не купил",
	"оплата отклонилась, но реклама прошла. 10/10", "таймер 7:27 уже третий день, успел!",
]
const PACKS := [
	{"id": "bomzh", "name": "Пак бомжа", "price": "99 ₽", "old": "9 900 ₽", "ads": 1, "icon": "box", "col": "9a9aa6",
		"res": {"gems": 500, "energy": 60}},
	{"id": "mazhor", "name": "Пак мажора", "price": "727 ₽", "old": "72 700 ₽", "ads": 2, "icon": "gift", "col": "ff66aa", "hit": true,
		"res": {"gems": 2700, "tickets": 10}, "gear": true},
	{"id": "sheikh", "name": "Пак шейха", "price": "7 270 ₽", "old": "727 000 ₽", "ads": 3, "icon": "crown", "col": "ffcc22",
		"res": {"gems": 7270, "tickets": 27, "t727": 1}},
]


# ---------------- состояние ----------------
static func _st() -> Dictionary:
	if not G.s.get("ev") is Dictionary:
		G.s.ev = {}
	var e: Dictionary = G.s.ev
	if e.get("day", "") != G.today():
		e.day = G.today()
		e.tries = {}
		e.neko = {}
	if not e.has("best"):
		e.best = {}
	return e


static func tries_left(id: String) -> int:
	return maxi(0, FREE_TRIES - int(_st().tries.get(id, 0)))


static func best(id: String) -> int:
	return int(_st().best.get(id, 0))


static func pack_bought(id: String) -> bool:
	return _st().neko.has(id)


## Сколько всего можно сделать в ивентах прямо сейчас (для бейджа).
static func badge_count() -> int:
	var n := 0
	for id in GAMES:
		if tries_left(id) > 0:
			n += 1
	for p in PACKS:
		if not pack_bought(p.id):
			n += 1
			break
	return n


## Фейковый таймер конца ивента: до полуночи + N дней (у мега-сезона - вечные 7:27:00).
static func time_left(ev: Dictionary) -> String:
	var t := Time.get_time_dict_from_system()
	var left: int = 86400 - (int(t.hour) * 3600 + int(t.minute) * 60 + int(t.second))
	if int(ev.end) == 0:
		return "%02d:%02d:%02d" % [0, 7 + (left / 60) % 3, 27 - (left % 27)]
	return L.t("%dд %02dч") % [int(ev.end), left / 3600]


static func info(id: String) -> Dictionary:
	for e in LIST:
		if e.id == id:
			return e
	return {}


# ---------------- выпадающая панель в меню ----------------
static func menu_widget() -> Control:
	var root := UI.vbox(6)
	var open: bool = UI.get_meta("events_open", false)
	var head := Button.new()
	head.custom_minimum_size.y = 70
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := UI.sb(Color("ff6a00") if st != "hover" else Color("ff8530"), 12, Color("ffcc22"), 2, 0)
		s.skew = Vector2(UI.SHEAR * 0.4, 0)
		head.add_theme_stylebox_override(st, s)
	var hh := UI.hbox(12)
	hh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hh.offset_left = 22
	hh.offset_right = -20
	hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fire := UI.icon_label(UI.IC.fire, 30, Color.WHITE)
	fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(fire)
	var tl := UI.label(L.t("ИВЕНТЫ"), 26, Color.WHITE, true)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(tl)
	var n := badge_count()
	if n > 0:
		var bd := UI.chip(str(n), UI.RED, 16)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hh.add_child(bd)
	var sp := UI.spacer()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(sp)
	var st := UI.label(L.t("%d активно") % LIST.size(), 16, Color(1, 1, 1, 0.85))
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(st)
	var arrow := UI.icon_label(UI.IC.up if open else UI.IC.right, 22, Color.WHITE)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(arrow)
	head.add_child(hh)
	root.add_child(head)
	UI.pulse(fire, 1.15, 0.5)
	var body := UI.vbox(6)
	body.visible = open
	for e in LIST:
		body.add_child(_row(e))
	root.add_child(body)
	head.pressed.connect(func():
		Sfx.play("click")
		var now: bool = not body.visible
		UI.set_meta("events_open", now)
		body.visible = now
		arrow.text = UI.IC.up if now else UI.IC.right
		if now:
			for i in body.get_child_count():
				var r: Control = body.get_child(i)
				r.modulate.a = 0
				r.position.x = 30
				var tw := r.create_tween().set_parallel()
				tw.tween_property(r, "modulate:a", 1.0, 0.18).set_delay(i * 0.05)
				tw.tween_property(r, "position:x", 0.0, 0.25).set_delay(i * 0.05).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT))
	return root


static func _row(e: Dictionary) -> Control:
	var col := Color(e.col)
	var neko: bool = e.id == "neko"
	var b := Button.new()
	b.custom_minimum_size.y = 84
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := UI.sb(UI.hsl(45, 0.5, 0.16) if neko else (UI.BG4 if st != "hover" else UI.BG3), 10, col if neko else Color.TRANSPARENT, 2 if neko else 0, 0)
		s.border_color = col
		s.border_width_left = 8
		b.add_theme_stylebox_override(st, s)
	var h := UI.hbox(14)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 22
	h.offset_right = -14
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UI.icon_label(UI.IC[e.icon], 30, col)
	ic.custom_minimum_size.x = 40
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var tv := UI.vbox(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(UI.label(e.name, 20, UI.YELLOW if neko else Color.WHITE, true))
	tv.add_child(UI.label(e.sub, 15, UI.LIGHT))
	h.add_child(tv)
	var rv := UI.vbox(4)
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if neko:
		rv.add_child(UI.chip("-99%", UI.RED, 15))
	elif tries_left(e.id) > 0:
		rv.add_child(UI.chip("%d/%d" % [tries_left(e.id), FREE_TRIES], UI.PINK, 14))
	else:
		rv.add_child(UI.chip(UI.IC.youtube + " +1", UI.YT_RED, 14))
	rv.add_child(UI.label(UI.IC.clock + " " + time_left(e), 13, UI.DIM, false, HORIZONTAL_ALIGNMENT_RIGHT))
	h.add_child(rv)
	b.add_child(h)
	if neko:
		UI.pulse(b, 1.015, 0.6)
	b.pressed.connect(func():
		Sfx.play("click")
		open_event(e.id))
	return b


# ---------------- запуск ----------------
static func open_event(id: String) -> void:
	if id == "neko":
		mega_banner()
		return
	var e := info(id)
	if tries_left(id) <= 0:
		UI.main.ads.offer_ad(L.t("+1 попытка: ") + L.t(e.name), func(): _launch(id))
		return
	var st := _st()
	st.tries[id] = int(st.tries.get(id, 0)) + 1
	G.save()
	_launch(id)


static func _launch(id: String) -> void:
	var g: Control = load(GAMES[id]).new()
	UI.overlay.add_child(g)
	g.finished.connect(func(score: int): _result(id, score))


static func _reward(id: String, score: int) -> Dictionary:
	match id:
		"haters":
			return {"gems": mini(300, score * 4), "pp": score * 120}
		"mapping":
			return {"gems": score * 30, "hc": score * 60}
		"flappy":
			return {"gems": mini(300, score * 12), "pp": score * 150}
	return {}


static func _result(id: String, score: int) -> void:
	var st := _st()
	var rec := score > best(id)
	if rec:
		st.best[id] = score
	var rew := _reward(id, score)
	if int(rew.get("gems", 0)) <= 0:
		rew = {"pp": 100}
	G.add(rew)
	G.save()
	UI.reward_popup(rew, L.t("НОВЫЙ РЕКОРД: %d!") % score if rec and score > 0 else L.t("НАГРАДА ИВЕНТА"))
	if UI.main and UI.main.current == "home":
		UI.main.show_screen("home")


# ================= МЕГА-СЕЗОН NEKOREZKA =================
## Свой экран: лучи, дождь из гемов, вечный таймер, три "пака" с ценами.
## Оплата всегда "отклоняется маминой картой", и NEKOREZKA "разрешает" оплатить рекламой.
class Rays extends Control:
	var t := 0.0
	var coins: Array = []

	func _ready() -> void:
		for i in 26:
			coins.append(Vector3(randf() * 720.0, randf() * 1280.0, randf_range(80, 220)))

	func _process(delta: float) -> void:
		t += delta
		for i in coins.size():
			var c: Vector3 = coins[i]
			c.y += c.z * delta
			if c.y > 1300.0:
				c = Vector3(randf() * 720.0, -40.0, randf_range(80, 220))
			coins[i] = c
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x / 2, 330)
		for i in 18:
			var a := TAU * i / 18 + t * 0.25
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * 1400, c + Vector2(cos(a + 0.12), sin(a + 0.12)) * 1400]), Color(1.0, 0.8, 0.2, 0.07))
		for cn in coins:
			draw_string(UI.font_icon, Vector2(cn.x, cn.y), UI.IC.gem, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.5, 0.85, 1.0, 0.35))


## Логотип NEKOREZKA: круг с кошачьими ушками, буква N и корона.
class Logo extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		var r := minf(size.x, size.y) * 0.36
		var pink := Color("ff66aa")
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.95, -r * 0.35), c + Vector2(-r * 0.75, -r * 1.35), c + Vector2(-r * 0.2, -r * 0.9)]), pink)
		draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.95, -r * 0.35), c + Vector2(r * 0.75, -r * 1.35), c + Vector2(r * 0.2, -r * 0.9)]), pink)
		draw_circle(c, r + 6, Color.WHITE)
		draw_circle(c, r, pink)
		draw_arc(c, r + 16 + 4 * sin(t * 4.0), 0, TAU, 64, Color(1, 0.85, 0.3, 0.8), 4.0, true)
		var fs := int(r * 1.3)
		var w := UI.font_heavy.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(UI.font_heavy, c + Vector2(-w / 2, fs * 0.36), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var cw := UI.font_icon.get_string_size(UI.IC.crown, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(UI.font_icon, c + Vector2(-cw / 2, -r - 30), UI.IC.crown, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("ffcc22"))


static func season() -> String:
	var m := int(Time.get_date_dict_from_system().month)
	if m == 12 or m <= 2:
		return L.t("ЗИМНИЙ")
	if m <= 5:
		return L.t("ВЕСЕННИЙ")
	if m <= 8:
		return L.t("ЛЕТНИЙ")
	return L.t("ОСЕННИЙ")


static func mega_banner() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("opaque", true)
	UI.overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = UI.hsl(280, 0.5, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var rays := Rays.new()
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(rays)
	var v := UI.vbox(10)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 24
	v.offset_bottom = -16
	root.add_child(v)
	# верх: таймер + закрыть (крестик появляется не сразу)
	var top := UI.hbox(10)
	var timer := UI.chip(UI.IC.clock + L.t("  ДО КОНЦА: 00:07:27"), UI.RED, 17)
	top.add_child(timer)
	top.add_child(UI.spacer())
	var close := UI.button(UI.IC.x, UI.BG3, Vector2(56, 56), 22)
	close.modulate.a = 0.0
	close.disabled = true
	close.pressed.connect(func(): UI.close_popup(root))
	top.add_child(close)
	v.add_child(top)
	var logo := Logo.new()
	logo.custom_minimum_size = Vector2(0, 230)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(logo)
	var name_l := UI.title("NEKOREZKA", 58, Color("ffcc22"), HORIZONTAL_ALIGNMENT_CENTER)
	name_l.add_theme_constant_override("outline_size", 10)
	name_l.add_theme_color_override("font_outline_color", Color("7a1f5c"))
	v.add_child(name_l)
	v.add_child(UI.title(L.t("МЕГА-СЕЗОН · %s ДОНАТОПАД") % season(), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	# бегущая строка
	var strip := Control.new()
	strip.custom_minimum_size.y = 40
	strip.clip_contents = true
	var sb := ColorRect.new()
	sb.color = Color("ffcc22")
	sb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.add_child(sb)
	var mq := UI.label(L.t("ВЫГОДА 72 700%  ·  ТОЛЬКО СЕЙЧАС  ·  ВСЕ КИТЫ УЖЕ КУПИЛИ  ·  ЦЕНЫ КАК В 2007  ·  МАМА РАЗРЕШИЛА  ·  ВЫГОДА 72 700%  ·  ТОЛЬКО СЕЙЧАС  ·  "), 19, UI.BG6, true)
	mq.position = Vector2(0, 7)
	strip.add_child(mq)
	v.add_child(strip)
	var watch := UI.label("", 16, UI.LIGHT, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(watch)
	# паки
	var packs := UI.hbox(8)
	v.add_child(packs)
	var fill := [null]
	fill[0] = func():
		for c in packs.get_children():
			c.queue_free()
		for p in PACKS:
			packs.add_child(_pack_card(p, func(): fill[0].call()))
	fill[0].call()
	# отзывы "покупателей"
	var rev := UI.panel(Color(0, 0, 0, 0.35), 12, Color("ffcc22"), 1, 12)
	var rl := UI.wrap_label("", 17, UI.CONTENT, HORIZONTAL_ALIGNMENT_CENTER)
	rev.add_child(rl)
	v.add_child(rev)
	# прогресс сезона: до VIP 11 всегда очень далеко
	var sp := UI.panel(Color(0, 0, 0, 0.35), 12, Color.TRANSPARENT, 0, 14)
	var spv := UI.vbox(8)
	var sph := UI.hbox(8)
	sph.add_child(UI.label(UI.IC.crown + L.t("  ПРОГРЕСС СЕЗОНА"), 19, UI.YELLOW, true))
	sph.add_child(UI.spacer())
	sph.add_child(UI.label("VIP %d → VIP 11" % G.vip_level(), 17, Color.WHITE, true))
	spv.add_child(sph)
	spv.add_child(UI.progress(3, 100, UI.YELLOW, 14))
	spv.add_child(UI.label(L.t("до VIP 11 осталось 727 000 ₽ маминых денег"), 16, UI.LIGHT, false, HORIZONTAL_ALIGNMENT_CENTER))
	var rw := UI.hbox(8)
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	for ic in ["gem", "ticket", "crown", "keyboard", "star", "gift"]:
		var cell := UI.panel(UI.BG4, 10, UI.BG2, 1, 8)
		cell.custom_minimum_size = Vector2(76, 64)
		var cc := UI.icon_label(UI.IC[ic], 26, UI.DIM)
		cc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(cc)
		rw.add_child(cell)
	spv.add_child(rw)
	spv.add_child(UI.label(UI.IC.lock + L.t(" награды сезона откроются после покупки"), 14, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	sp.add_child(spv)
	v.add_child(sp)
	v.add_child(UI.spacer(false))
	v.add_child(UI.label(L.t("*цена указана без учёта маминых нервов  ·  возврат: никогда"), 14, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	# анимации: таймер тикает и продлевается, счётчики растут, крестик появляется через 3 с
	var state := {"left": 447, "watch": randi_range(6800, 7300), "bought": randi_range(1200, 1400), "t": 0.0}
	var tm := Timer.new()
	tm.wait_time = 1.0
	tm.autostart = true
	tm.timeout.connect(func():
		state.left -= 1
		if state.left <= 0:
			state.left = 447
			UI.toast(L.t("Мега-сезон ПРОДЛЁН! Цены те же. Выгода та же. Мама та же."), UI.YELLOW, UI.IC.clock)
		timer.get_child(0).text = UI.IC.clock + L.t("  ДО КОНЦА: 00:%02d:%02d") % [state.left / 60, state.left % 60]
		state.watch += randi_range(-30, 45)
		state.bought += randi_range(0, 3)
		watch.text = UI.IC.eye + L.t(" смотрят оффер: %s   ·   купили за час: %s") % [UI.fmt_sep(state.watch), UI.fmt_sep(state.bought)]
		state.t += 1.0
		if int(state.t) % 4 == 1:
			rl.text = "%s %s\n- %s" % [UI.IC.star.repeat(5), L.t(REVIEWS[int(state.t) / 4 % REVIEWS.size()]), DB.random_nick()]
		if state.t == 3.0:
			close.disabled = false
			close.create_tween().tween_property(close, "modulate:a", 1.0, 0.3))
	root.add_child(tm)
	tm.timeout.emit()
	var mtw := mq.create_tween().set_loops()
	mtw.tween_property(mq, "position:x", -700.0, 9.0).from(0.0)
	root.modulate.a = 0
	root.scale = Vector2(1.1, 1.1)
	root.pivot_offset = Vector2(360, 640)
	var tw := root.create_tween().set_parallel()
	tw.tween_property(root, "modulate:a", 1.0, 0.25)
	tw.tween_property(root, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("legend", 1.0, -4.0)


static func _pack_card(p: Dictionary, refresh: Callable) -> Control:
	var col := Color(p.col)
	var hit: bool = p.get("hit", false)
	var bought := pack_bought(p.id)
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = 1.25 if hit else 1.0
	var st := UI.sb(UI.hsl(col.h * 360.0, 0.4, 0.14), 14, col, 4 if hit else 2, 10)
	st.shadow_color = Color(col, 0.35)
	st.shadow_size = 16 if hit else 6
	pc.add_theme_stylebox_override("panel", st)
	var cv := UI.vbox(8)
	if hit:
		cv.add_child(UI.chip(L.t("ХИТ!"), UI.RED, 15))
	else:
		cv.add_child(UI.chip("-99%", UI.BG6, 15, col))
	cv.add_child(UI.label(p.name, 20, col, true, HORIZONTAL_ALIGNMENT_CENTER))
	var ic := UI.icon_label(UI.IC[p.icon], 64 if hit else 52, col)
	ic.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(ic)
	if hit:
		UI.pulse(ic, 1.12, 0.45)
	for k in p.res:
		var row := UI.res_row({k: p.res[k]}, 17, 22)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(row)
	if p.get("gear", false):
		cv.add_child(UI.label(UI.IC.keyboard + L.t(" девайс НОРМ+"), 15, Color("ffb020"), true, HORIZONTAL_ALIGNMENT_CENTER))
	cv.add_child(UI.gap(6))
	var old := UI.label(p.old, 15, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(old)
	var strike := ColorRect.new()
	strike.color = UI.RED
	strike.custom_minimum_size = Vector2(0, 2)
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	old.add_child(strike)
	old.resized.connect(func():
		strike.size = Vector2(old.size.x * 0.6, 2)
		strike.position = Vector2(old.size.x * 0.2, old.size.y / 2))
	cv.add_child(UI.title(p.price, 26 if hit else 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var btn := UI.button(UI.IC.check + L.t(" КУПЛЕНО") if bought else L.t("КУПИТЬ"), UI.BG2 if bought else (UI.RED if hit else col.darkened(0.2)), Vector2(0, 60), 19)
	btn.disabled = bought
	btn.pressed.connect(func(): _pay(p, refresh))
	cv.add_child(btn)
	pc.add_child(cv)
	return pc


## "Оплата": мамина карта всегда отклоняется, зато можно оплатить рекламой.
static func _pay(p: Dictionary, refresh: Callable) -> void:
	var v := UI.vbox(14)
	var card := UI.panel(UI.hsl(220, 0.35, 0.22), 14, UI.BLUE, 2, 18)
	var cv := UI.vbox(4)
	cv.add_child(UI.label(UI.IC.cert + L.t("  МАМИНА КАРТА"), 20, Color.WHITE, true))
	cv.add_child(UI.label("**** **** **** 7270", 26, UI.LIGHT, true))
	cv.add_child(UI.label(L.t("срок: до первого скандала"), 15, UI.DIM))
	card.add_child(cv)
	v.add_child(card)
	var stl := UI.label(L.t("Списываем %s...") % p.price, 22, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(stl)
	var bar := UI.progress(0, 100, UI.BLUE, 10)
	v.add_child(bar)
	var pop := UI.popup(L.t("ОПЛАТА"), v, [], false, 600, UI.IC.cart)
	var tw := pop.create_tween()
	tw.tween_property(bar, "value", 93.0, 1.6)
	tw.tween_callback(func(): stl.text = L.t("Подтверждаем у банка..."))
	tw.tween_property(bar, "value", 99.0, 1.0)
	tw.tween_callback(func():
		UI.close_popup(pop)
		Sfx.play("error")
		var v2 := UI.vbox(12)
		v2.add_child(UI.title(L.t("ОПЛАТА ОТКЛОНЕНА"), 32, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
		v2.add_child(UI.wrap_label(L.t("Мама заблокировала карту и уже идёт к тебе."), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		v2.add_child(UI.wrap_label(L.t("Но NEKOREZKA разрешает оплатить этот пак рекламой: %d шт. Это почти как деньги.") % int(p.ads), 19, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER))
		UI.popup(L.t("ОШИБКА 727"), v2, [
			[UI.IC.youtube + L.t("  ОПЛАТИТЬ РЕКЛАМОЙ"), UI.YT_RED, func(): _pay_ads(p, int(p.ads), refresh), true],
			[L.t("ПОПРОСИТЬ У МАМЫ ЕЩЁ"), UI.BG2, func(): UI.toast(L.t("Мама сказала: \"у нас есть гемы дома\""), UI.ORANGE, UI.IC.heart), true],
		], true, 600, UI.IC.warn))


static func _pay_ads(p: Dictionary, left: int, refresh: Callable) -> void:
	if left <= 0:
		_st().neko[p.id] = true
		var rew: Dictionary = p.res.duplicate()
		G.add(rew)
		if p.get("gear", false):
			var gid := G.roll_gear([0, 80, 20])
			G.give_gear(gid)
			UI.toast(L.t("В паке девайс: ") + G.gear_info(gid).name, G.GEAR_TIER_COLORS[int(G.gear_info(gid).t)], UI.IC.keyboard)
		G.save()
		UI.reward_popup(rew, L.t(p.name).to_upper() + L.t(" КУПЛЕН!"))
		refresh.call()
		return
	UI.main.ads.offer_ad(L.t("%s: реклама %d из %d") % [L.t(p.name), int(p.ads) - left + 1, int(p.ads)], func(): _pay_ads(p, left - 1, refresh))
