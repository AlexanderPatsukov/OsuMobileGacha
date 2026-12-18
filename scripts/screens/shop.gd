extends Control
## "Донат" в стиле страницы osu!supporter. Задонатить нельзя: только подписка, лайки и реклама.

const P = preload("res://scripts/popups.gd")
const Pippi = preload("res://scripts/pippi.gd")


func _ready() -> void:
	var v := UI.vbox(14)
	var sc := UI.scroll(UI.margin(v, 14))
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sc)

	# хедер как у osu!supporter
	var head := Control.new()
	head.custom_minimum_size.y = 210
	head.clip_contents = true
	var hb := PanelContainer.new()
	hb.add_theme_stylebox_override("panel", UI.sb(UI.hsl(333, 0.5, 0.25), 12, Color.TRANSPARENT, 0, 0))
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head.add_child(hb)
	head.add_child(UI.triangles(UI.hsl(333, 0.55, 0.3), 1.4))
	var hv := UI.vbox(4)
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var heart := UI.icon_label(UI.IC.heart, 64, Color.WHITE)
	hv.add_child(heart)
	hv.add_child(UI.title("NEKOREZKA supporter", 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	hv.add_child(UI.label(L.t("донат обязателен. мамина карта тоже подходит."), 18, UI.hsl(333, 0.6, 0.85), true, HORIZONTAL_ALIGNMENT_CENTER))
	head.add_child(hv)
	UI.pulse(heart, 1.12, 0.37)
	v.add_child(head)

	v.add_child(_wardrobe_banner())
	v.add_child(UI.section(L.t("Наборы"), UI.IC.gift))
	v.add_child(_offer(UI.IC.heart, L.t("Стартовый набор \"Путь к 727\""), L.t("VIP 5 навсегда + 7270 гемов + 727-билет (гарантированный мифик)"),
		{"gems": 7270, "t727": 1}, "4 999 ₽", L.t("ПОДПИСАТЬСЯ") if not G.s.subscribed else UI.IC.check + L.t(" ЕСТЬ"), UI.YT_RED,
		func(): UI.main.ads.subscribe_flow(), L.t("ХИТ"), G.s.subscribed))
	var cd: int = UI.main.ads.like_cooldown_left()
	v.add_child(_offer(UI.IC.like, L.t("Пак \"Лайкнул - забрал\""), L.t("Лайкни случайный видос NEKOREZKA. Можно раз в 3 минуты."),
		{"gems": 300}, "499 ₽", L.t("ЛАЙК") if cd <= 0 else L.t("%dс") % cd, UI.PINK,
		func(): UI.main.ads.like_flow(), "", false))
	v.add_child(_offer(UI.IC.tv, L.t("Горсть гемов"), L.t("30 секунд рекламы (это видосы NEKOREZKA, кстати)."),
		{"gems": 100}, "99 ₽", L.t("РЕКЛАМА"), UI.ORANGE, _ad_gems, "", false))
	v.add_child(_offer(UI.IC.sack, L.t("Набор кита"), L.t("Всё. Сразу. Много. Для настоящих китов."),
		{"gems": 99999, "tickets": 99, "t727": 7}, "99 999 ₽", L.t("КУПИТЬ"), UI.YELLOW, _whale, "-0%", false))
	v.add_child(_offer(UI.IC.cert, L.t("Месячная карта \"Не чокер\""), L.t("+100 гемов каждый день 30 дней. Почти как в настоящих дрочильнях."),
		{"gems": 3000}, "1 499 ₽", L.t("ОФОРМИТЬ"), Color("88b300"), _month, "", false))

	v.add_child(UI.section(L.t("Обменник"), UI.IC.repeat, UI.BLUE))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var trades := [
		[{"tickets": 1}, {"gems": 250}],
		[{"hc": 1000}, {"pp": 3000}],
		[{"pp": 10000}, {"gems": 150}],
		[{"energy": 30}, {"gems": 100}],
		[{"hc": 5000}, {"gems": 400}],
		[{"tickets": 10}, {"gems": 2400}],
	]
	for tr in trades:
		var gain: Dictionary = tr[0]
		var cost: Dictionary = tr[1]
		var p := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 12)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pv := UI.vbox(8)
		pv.add_child(UI.res_row(gain, 24, 32))
		var b := UI.button("", UI.BG2, Vector2(0, 50), 18)
		var bc := UI.res_row(cost, 18, 22)
		bc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bc)
		b.pressed.connect(func():
			if G.pay(cost):
				G.add(gain)
				Sfx.play("coin")
				UI.toast(L.t("Куплено!"), Color("88da20"), UI.IC.check)
			else:
				Sfx.play("error")
				UI.toast(L.t("Не хватает. Реклама ждёт тебя :)"), UI.RED, UI.IC.x))
		pv.add_child(b)
		p.add_child(pv)
		grid.add_child(p)
	v.add_child(grid)
	var row := UI.hbox(10)
	var vip := UI.button(UI.IC.crown + "  VIP", UI.YELLOW, Vector2(0, 64), 20)
	vip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vip.pressed.connect(func(): P.vip())
	row.add_child(vip)
	var ch := UI.button(UI.IC.youtube + L.t("  КАНАЛ"), UI.YT_RED, Vector2(0, 64), 20)
	ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.pressed.connect(func(): OS.shell_open("https://www.youtube.com/@nekorezka"))
	row.add_child(ch)
	v.add_child(row)


## Баннер гардероба: три скинчика Pippi, последний - под цензурой.
func _wardrobe_banner() -> Control:
	var b := Button.new()
	b.custom_minimum_size.y = 190
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := UI.sb(UI.hsl(333, 0.35, 0.16 if st != "hover" else 0.2), 12, UI.PINK, 2, 0)
		b.add_theme_stylebox_override(st, s)
	b.clip_contents = true
	var h := UI.hbox(10)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -12
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tv := UI.vbox(4)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(UI.chip(UI.IC.palette + L.t("  ГАРДЕРОБ PIPPI"), UI.PINK, 15))
	tv.add_child(UI.title(L.t("Наряди няшечку"), 28, Color.WHITE))
	tv.add_child(UI.wrap_label(L.t("ммм... аоаоа~  Есть скинчик 18+"), 16, UI.LIGHT))
	h.add_child(tv)
	for k in G.PIPPI_SKINS:
		var pc: Control = Pippi.pic(k.id, Vector2(86, 108))
		pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pc)
	b.add_child(h)
	b.pressed.connect(func():
		Sfx.play("click")
		Pippi.wardrobe())
	return b


func _offer(icon_ch: String, title_text: String, desc: String, res: Dictionary, fake_price: String, btn_text: String, col: Color, cb: Callable, tag: String, disabled: bool) -> Control:
	var p := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 0)
	var h := UI.hbox(0)
	p.add_child(h)
	var side := PanelContainer.new()
	var ss := UI.sb(col, 10, Color.TRANSPARENT, 0, 0)
	ss.corner_radius_top_right = 0
	ss.corner_radius_bottom_right = 0
	side.add_theme_stylebox_override("panel", ss)
	side.custom_minimum_size.x = 86
	side.add_child(UI.icon_label(icon_ch, 34, UI.BG5 if UI.is_light(col) else Color.WHITE))
	h.add_child(side)
	var v := UI.vbox(6)
	var inner := UI.margin(v, 14, 12)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(inner)
	var hh := UI.hbox(8)
	var tl := UI.label(title_text, 21, Color.WHITE, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hh.add_child(tl)
	if tag != "":
		var t := UI.chip(tag, UI.PINK, 14)
		hh.add_child(t)
	v.add_child(hh)
	v.add_child(UI.wrap_label(desc, 16, UI.LIGHT))
	var row := UI.hbox(12)
	var rr := UI.res_row(res, 20, 26)
	rr.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(rr)
	row.add_child(UI.spacer())
	var pv := UI.vbox(0)
	var old := UI.label(fake_price, 16, UI.DIM, true, HORIZONTAL_ALIGNMENT_RIGHT)
	old.draw.connect(func(): old.draw_line(Vector2(0, old.size.y / 2), Vector2(old.size.x, old.size.y / 2), UI.RED, 2.0))
	pv.add_child(old)
	pv.add_child(UI.label("0 ₽", 22, Color("88da20"), true, HORIZONTAL_ALIGNMENT_RIGHT))
	row.add_child(pv)
	var b := UI.button(btn_text, col, Vector2(150, 58), 18)
	b.disabled = disabled
	b.pressed.connect(cb)
	row.add_child(b)
	v.add_child(row)
	return p


func _ad_gems() -> void:
	UI.main.ads.offer_ad(L.t("+100 гемов"), func():
		G.add({"gems": 100})
		UI.reward_popup({"gems": 100}))


func _month() -> void:
	var sub := func(): UI.main.ads.subscribe_flow()
	UI.message(L.t("МЕСЯЧНАЯ КАРТА"), L.t("Оплата только подпиской на NEKOREZKA и колокольчиком.\nКолокольчик мы проверить не можем. Но мы верим."), L.t("ПОДПИСАТЬСЯ"), sub, UI.IC.bell)


func _whale() -> void:
	var v := UI.vbox(12)
	v.add_child(UI.wrap_label(L.t("Мы попытались провести платёж на 99 999 ₽..."), 20, UI.CONTENT, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.title(L.t("ОШИБКА 727"), 44, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.wrap_label(L.t("Оплата отклонена: мама заблокировала карту.\nПока она не видит, подпишись на NEKOREZKA - это бесплатно и даёт VIP."), 18, UI.LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	Sfx.play("error")
	UI.popup(L.t("ОПЛАТА"), v, [[L.t("ПОДПИСАТЬСЯ"), UI.YT_RED, func(): UI.main.ads.subscribe_flow()], [L.t("Жаль"), UI.BG2, null]], true, 620, UI.IC.warn)
