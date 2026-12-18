extends Control
## Призыв: баннеры в стиле страницы битмапсета osu!.

const Anim = preload("res://scripts/summon_anim.gd")
const BANNERS := [
	{"id": "std", "name": "Стандартный", "by": "peppy", "sub": "Все 120 героев. Шансы честные (почти).", "feat": ["whitecat", "chicony", "talala"], "col": Color("66ccff")},
	{"id": "mrekk", "name": "Рейт-ап: mrekk", "by": "mrekk", "sub": "50% что EXPERT/727 будет mrekk. Лимитка!", "feat": ["mrekk", "cryshina", "lifeline"], "col": Color("ff66aa")},
	{"id": "peppy", "name": "Баннер peppy", "by": "nekodex", "sub": "Создатель всего. Хилит, воскрешает, обещает lazer.", "feat": ["peppy", "osushallah", "cookiezi"], "col": Color("ffcc22")},
]

var banner_i := 0
var body: VBoxContainer


func _ready() -> void:
	body = UI.vbox(14)
	var sc := UI.scroll(UI.margin(body, 14))
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sc)
	_build()


func _build() -> void:
	for c in body.get_children():
		c.queue_free()
	var names := []
	for b in BANNERS:
		names.append(b.name)
	body.add_child(UI.tabs(names, banner_i, func(i):
		banner_i = i
		_build()))

	var bn: Dictionary = BANNERS[banner_i]
	var col: Color = bn.col
	# обложка
	var cover := Control.new()
	cover.custom_minimum_size.y = 410
	cover.clip_contents = true
	var cbg := PanelContainer.new()
	cbg.add_theme_stylebox_override("panel", UI.sb(UI.hsl(col.h * 360.0, 0.35, 0.16), 12, Color.TRANSPARENT, 0, 0))
	cbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(cbg)
	cover.add_child(UI.triangles(UI.hsl(col.h * 360.0, 0.4, 0.2), 1.2))
	var feat: Array = bn.feat
	var spots := [Vector2(-250, 46), Vector2(-108, 16), Vector2(90, 46)]
	var sizes := [Vector2(160, 210), Vector2(216, 280), Vector2(160, 210)]
	for i in [0, 2, 1]:
		var c: Control = UI.hero_card(feat[i], 1, 1, sizes[i])
		c.show_level = false
		c.set_meta("spot", spots[i])
		c.rotation = [-0.08, 0.0, 0.08][i]
		cover.add_child(c)
	var shade := Control.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func():
		var hh := 130.0
		for i in 14:
			var a := float(i) / 14.0
			shade.draw_rect(Rect2(0, shade.size.y - hh + hh * a, shade.size.x, hh / 14.0 + 1), Color(UI.BG6.r, UI.BG6.g, UI.BG6.b, 0.95 * a)))
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(shade)
	var info := UI.vbox(2)
	cover.add_child(info)
	var tl := UI.title(bn.name, 36)
	info.add_child(tl)
	info.add_child(UI.label("mapped by " + bn.by, 17, UI.LIGHT, true))
	# точки сложностей (= редкости)
	var dots := UI.hbox(5)
	for r in 6:
		var d := UI.icon_label(UI.IC.circle, 16, DB.RARITY_COLORS[r] if r < 5 else Color("ffd966"))
		dots.add_child(d)
	info.add_child(dots)
	var timer_chip: PanelContainer = null
	if bn.id != "std":
		timer_chip = UI.chip("", UI.RED, 15)
		timer_chip.set_meta("timer", true)
		cover.add_child(timer_chip)
	cover.resized.connect(func():
		for c in cover.get_children():
			if c.has_meta("spot"):
				c.position = Vector2(cover.size.x / 2, 0) + c.get_meta("spot")
		info.position = Vector2(18, cover.size.y - 100)
		info.size.x = cover.size.x - 36
		if timer_chip:
			timer_chip.position = Vector2(cover.size.x - timer_chip.size.x - 14, 14))
	body.add_child(cover)
	body.add_child(UI.wrap_label(bn.sub, 18, UI.CONTENT))

	# гарант
	var pp := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
	var pv := UI.vbox(6)
	var ph := UI.hbox(8)
	ph.add_child(UI.label(UI.IC.dice + L.t("  Гарант EXPERT"), 18, Color.WHITE, true))
	ph.add_child(UI.spacer())
	ph.add_child(UI.label("%d / %d" % [int(G.s.pity), G.PITY], 18, UI.PINK, true))
	var rates := Button.new()
	rates.text = UI.IC.info
	rates.flat = true
	rates.add_theme_font_override("font", UI.font_icon)
	rates.add_theme_color_override("font_color", UI.LIGHT)
	rates.pressed.connect(_show_rates)
	ph.add_child(rates)
	pv.add_child(ph)
	pv.add_child(UI.progress(int(G.s.pity), G.PITY, UI.PINK, 8))
	if G.s.first10:
		pv.add_child(UI.label(UI.IC.gift + L.t("  Первый x10 - гарант INSANE+!"), 17, UI.YELLOW, true))
	var have := UI.hbox(16)
	have.add_child(UI.res_row({"gems": int(G.s.gems)}, 20, 26))
	have.add_child(UI.res_row({"tickets": int(G.s.tickets)}, 20, 26) if int(G.s.tickets) > 0 else UI.label(L.t("билетов нет"), 16, UI.DIM))
	pv.add_child(have)
	pp.add_child(pv)
	body.add_child(pp)

	var row := UI.hbox(12)
	var b1 := UI.button("x1  ·  %s" % ("1 " + UI.IC.ticket if int(G.s.tickets) > 0 else "%d %s" % [G.SUMMON_COST, UI.IC.gem]), UI.PINK, Vector2(0, 84), 22)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.pressed.connect(func(): _pull(1))
	row.add_child(b1)
	var b10 := UI.button("x10  ·  %d %s" % [G.SUMMON10_COST, UI.IC.gem], UI.YELLOW, Vector2(0, 84), 22)
	b10.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b10.pressed.connect(func(): _pull(10))
	row.add_child(b10)
	body.add_child(row)
	if int(G.s.t727) > 0:
		var bt := UI.button(L.t("727-БИЛЕТ  ×%d  ·  гарантированный мифик") % int(G.s.t727), Color("18158e"), Vector2(0, 80), 20)
		bt.add_theme_color_override("font_color", Color("ffd966"))
		bt.pressed.connect(func():
			G.s.t727 = int(G.s.t727) - 1
			_play(G.summon(1, "std", true)))
		UI.pulse(bt, 1.03, 0.8)
		body.add_child(bt)
	var ad := UI.button(UI.IC.youtube + L.t("  БЕСПЛАТНЫЙ ПРИЗЫВ ЗА РЕКЛАМУ"), UI.YT_RED, Vector2(0, 66), 19)
	ad.pressed.connect(func():
		UI.main.ads.offer_ad(L.t("1 бесплатный призыв"), func(): _play(G.summon(1, BANNERS[banner_i].id))))
	body.add_child(ad)
	if not G.s.subscribed:
		var sub := UI.button(UI.IC.heart + L.t("  НЕТ ГЕМОВ? ПОДПИСКА → 7270 ") + UI.IC.gem, UI.BG2, Vector2(0, 58), 18)
		sub.pressed.connect(func(): UI.main.ads.subscribe_flow())
		body.add_child(sub)
	tick()


func tick() -> void:
	# фейковый таймер лимитки: всегда "почти закончилась"
	var left := 727 - (G.now_sec() % 727)
	for c in _all(body):
		if c.has_meta("timer"):
			(c.get_child(0) as Label).text = UI.IC.clock + " " + G.fmt_time(left)


func _all(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		out.append(c)
		out.append_array(_all(c))
	return out


func _pull(n: int) -> void:
	var cost := {}
	if n == 1 and int(G.s.tickets) > 0:
		cost = {"tickets": 1}
	else:
		cost = {"gems": G.SUMMON_COST if n == 1 else G.SUMMON10_COST}
	if not G.pay(cost):
		Sfx.play("error")
		UI.confirm(L.t("НЕ ХВАТАЕТ ГЕМОВ"), L.t("Гемы можно получить за рекламу, лайки, задания и подписку на NEKOREZKA.\nИли маминой картой в разделе ДОНАТ."), L.t("ГДЕ ВЗЯТЬ?"), func(): UI.main.show_screen("shop"), UI.PINK, UI.IC.gem)
		return
	_play(G.summon(n, BANNERS[banner_i].id))


func _play(res: Array) -> void:
	var a: Control = Anim.new()
	a.results = res
	a.theme = UI.theme
	UI.overlay.add_child(a)


func _show_rates() -> void:
	var v := UI.vbox(8)
	for i in range(DB.RARITY_NAMES.size() - 1, -1, -1):
		var h := UI.hbox(10)
		var st: Array = DB.RARITY_STARS[i]
		var c := UI.chip("%s  ★%.1f-%.1f" % [DB.RARITY_NAMES[i], st[0], st[1]] if i < 5 else "727  ★7.27", DB.RARITY_COLORS[i], 16, Color("ffd966") if i >= 4 else null)
		c.custom_minimum_size.x = 230
		h.add_child(c)
		h.add_child(UI.label("%.2f%%" % DB.RARITY_RATES[i], 22, Color.WHITE, true))
		h.add_child(UI.label(L.t("(%d героев)") % DB.pool(i).size(), 16, UI.LIGHT))
		v.add_child(h)
	v.add_child(UI.wrap_label(L.t("Гарант EXPERT+ каждые %d призывов. Шанс 727 - 0.27%%, потому что 727.") % G.PITY, 17, UI.PINK))
	UI.popup(L.t("ШАНСЫ"), v, [[L.t("ПОНЯЛ"), UI.PINK, null]], true, 620, UI.IC.dice)
