extends RefCounted
## Медали osu!, Колесо peppy (с фейковым рестриктом) и Башня 727.

const Story = preload("res://scripts/story.gd")
const P = preload("res://scripts/popups.gd")
const TIER_COLORS := [Color("d08a4e"), Color("c9d3e6"), Color("ffcc22"), Color("ff66aa")]
const TIER_NAMES := ["БРОНЗА", "СЕРЕБРО", "ЗОЛОТО", "727"]


## Медаль: шестиугольник как у osu!-медалей, иконка внутри.
class MedalIcon extends Control:
	var m: Dictionary
	var locked := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		set_process(not locked and int(m.tier) == 3)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		var r := minf(size.x, size.y) * 0.46
		var col: Color = TIER_COLORS[int(m.tier)]
		if int(m.tier) == 3:
			col = UI.rainbow(_t * 0.3)
		if locked:
			col = UI.BG2
		var hexo := PackedVector2Array()
		var hexi := PackedVector2Array()
		for i in 6:
			var a := PI / 6 + TAU * i / 6
			hexo.append(c + Vector2(cos(a), sin(a)) * r)
			hexi.append(c + Vector2(cos(a), sin(a)) * r * 0.8)
		draw_colored_polygon(hexo, col)
		draw_colored_polygon(hexi, UI.BG5 if locked else col.darkened(0.55))
		# блик
		draw_colored_polygon(PackedVector2Array([hexi[3], hexi[4], hexi[5], c]), Color(1, 1, 1, 0.0 if locked else 0.08))
		var ic: String = UI.IC.question if locked else UI.IC[m.icon]
		var fs := int(r * 0.75)
		var w := UI.font_icon.get_string_size(ic, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(UI.font_icon, c + Vector2(-w / 2, fs * 0.36), ic, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.BG1 if locked else Color.WHITE)


static func medal_icon(m: Dictionary, sz: float, locked := false) -> Control:
	var mi := MedalIcon.new()
	mi.m = m
	mi.locked = locked
	mi.custom_minimum_size = Vector2(sz, sz)
	return mi


# ================= анимация "MEDAL UNLOCKED" как в osu! =================
static func medal_unlock(m: Dictionary) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	UI.overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.85)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var col: Color = TIER_COLORS[int(m.tier)]
	var t := [0.0]
	var rays := Control.new()
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		var c := Vector2(rays.size.x / 2, rays.size.y * 0.4)
		for i in 16:
			var a: float = TAU * i / 16 + t[0] * 0.4
			var d := Vector2(cos(a), sin(a))
			var d2 := Vector2(cos(a + 0.09), sin(a + 0.09))
			rays.draw_colored_polygon(PackedVector2Array([c, c + d * 700, c + d2 * 700]), Color(col.r, col.g, col.b, 0.07)))
	root.add_child(rays)
	var tick := func(dt: float):
		t[0] += dt
		rays.queue_redraw()
	var tm := Timer.new()
	tm.wait_time = 1.0 / 60.0
	tm.autostart = true
	tm.timeout.connect(func(): tick.call(1.0 / 60.0))
	root.add_child(tm)
	var v := UI.vbox(10)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(v)
	v.add_child(UI.title("MEDAL UNLOCKED", 30, col, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.gap(12))
	var holder := CenterContainer.new()
	var mi := medal_icon(m, 300)
	mi.pivot_offset = Vector2(150, 150)
	holder.add_child(mi)
	v.add_child(holder)
	v.add_child(UI.gap(10))
	var nm := UI.title(m.name, 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(nm)
	v.add_child(UI.margin(UI.wrap_label(m.desc, 22, UI.CONTENT, HORIZONTAL_ALIGNMENT_CENTER), 60, 0))
	var chips := UI.hbox(10)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_child(UI.chip(TIER_NAMES[int(m.tier)], col, 16))
	chips.add_child(UI.chip("+%d %s" % [G.MEDAL_GEMS[int(m.tier)], UI.IC.gem], UI.BG3, 16))
	v.add_child(chips)
	v.add_child(UI.gap(30))
	var hint := UI.label(L.t("тапни, чтобы продолжить"), 18, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(hint)
	# появление: медаль крутится и "падает" в центр
	mi.scale = Vector2(2.4, 2.4)
	mi.rotation = -1.2
	mi.modulate.a = 0
	nm.modulate.a = 0
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "rotation", 0.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "modulate:a", 1.0, 0.25)
	tw.tween_property(nm, "modulate:a", 1.0, 0.4).set_delay(0.5)
	Sfx.play("legend" if int(m.tier) >= 2 else "win")
	var closing := [false]
	var close := func():
		if closing[0]:
			return
		closing[0] = true
		UI.close_popup(root)
	root.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and t[0] > 0.6:
			close.call())
	# таймер живёт вместе с попапом: если его закрыли раньше, колбэк не сработает
	var auto := root.create_tween()
	auto.tween_interval(6.0)
	auto.tween_callback(close)
	return root


# ================= страница медалей =================
static func medals() -> void:
	var got: int = G.s.medals.size()
	var ov := UI.screen_overlay(L.t("Медали"), L.t("%d / %d получено  ·  как в osu!, только бесполезнее") % [got, G.MEDALS.size()], UI.IC.medal, Color("ffcc22"))
	var box: VBoxContainer = ov.body
	for tier in [3, 2, 1, 0]:
		var list := G.MEDALS.filter(func(x): return int(x.tier) == tier)
		box.add_child(UI.section(TIER_NAMES[tier], UI.IC.medal, TIER_COLORS[tier]))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 14)
		for m in list:
			var has := G.has_medal(m.id)
			var cell := UI.vbox(4)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var cc := CenterContainer.new()
			cc.add_child(medal_icon(m, 116, not has))
			cell.add_child(cc)
			var nl := UI.label(m.name if has else "???", 15, Color.WHITE if has else UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER)
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nl.custom_minimum_size.x = 140
			cell.add_child(nl)
			var mm: Dictionary = m
			UI.on_tap(cell, func():
				UI.toast(("%s - %s" % [mm.name, mm.desc]) if G.has_medal(mm.id) else L.t("Секретная медаль. Подсказка: ") + mm.desc, TIER_COLORS[int(mm.tier)], UI.IC.medal))
			grid.add_child(cell)
		box.add_child(grid)


# ================= КОЛЕСО PEPPY =================
## [текст, иконка, цвет, награда/спец, вес]. Сектора одинаковые, шансы - нет (как в настоящих мобилках).
const WHEEL := [
	["100", "gem", Color("4fc0ff"), {"gems": 100}, 22],
	["НИЧЕГО", "x", Color("3d2933"), {}, 20],
	["727", "gem", Color("ff66aa"), {"gems": 727}, 2],
	["БИЛЕТ", "ticket", Color("88da20"), {"tickets": 1}, 11],
	["БАН", "skull", Color("ff3355"), "ban", 7],
	["2000", "coins", Color("ffcc22"), {"pp": 2000}, 20],
	["+30", "bolt", Color("66ccff"), {"energy": 30}, 12],
	["ЕЩЁ", "repeat", Color("aa88ff"), "again", 6],
]
const WHEEL_SPIN_GEMS := 150


class Wheel extends Control:
	var rot := 0.0
	var _last_idx := -1

	func _draw() -> void:
		var c := size / 2
		var r := minf(size.x, size.y) * 0.47
		var n := WHEEL.size()
		var step := TAU / n
		draw_circle(c + Vector2(0, 8), r + 14, Color(0, 0, 0, 0.35))
		draw_circle(c, r + 14, Color.WHITE)
		for i in n:
			var a0 := -PI / 2 + rot + i * step - step / 2
			var pts := PackedVector2Array([c])
			for k in 13:
				var a := a0 + step * k / 12.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			var col: Color = WHEEL[i][2]
			draw_colored_polygon(pts, col if i % 2 == 0 else col.darkened(0.12))
		for i in n:
			var am := -PI / 2 + rot + i * step
			var col: Color = WHEEL[i][2]
			var fg := UI.BG5 if UI.is_light(col) else Color.WHITE
			draw_set_transform(c + Vector2(cos(am), sin(am)) * r * 0.66, am + PI / 2)
			var ic: String = UI.IC[WHEEL[i][1]]
			var iw := UI.font_icon.get_string_size(ic, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			draw_string(UI.font_icon, Vector2(-iw / 2, -6), ic, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, fg)
			var tx: String = L.t(WHEEL[i][0])
			var tw := UI.font_heavy.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(UI.font_heavy, Vector2(-tw / 2, 28), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, fg)
			draw_set_transform(Vector2.ZERO)
		# печенька в центре
		draw_circle(c, r * 0.2, Color.WHITE)
		draw_circle(c, r * 0.17, UI.PINK)
		var t := "spin"
		var w := UI.font_heavy.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(UI.font_heavy, c + Vector2(-w / 2, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		# стрелка сверху
		var tp := c + Vector2(0, -r - 4)
		draw_colored_polygon(PackedVector2Array([tp + Vector2(-22, -26), tp + Vector2(22, -26), tp + Vector2(0, 18)]), UI.PINK)
		draw_polyline(PackedVector2Array([tp + Vector2(-22, -26), tp + Vector2(22, -26), tp + Vector2(0, 18), tp + Vector2(-22, -26)]), Color.WHITE, 3.0, true)

	func set_rot(v: float) -> void:
		rot = v
		var step := TAU / WHEEL.size()
		var idx := int(floor((-rot + step / 2) / step))
		if idx != _last_idx:
			_last_idx = idx
			Sfx.play("hover", 1.0 + randf() * 0.2)
		queue_redraw()


static func wheel() -> void:
	var ov := UI.screen_overlay(L.t("Колесо peppy"), L.t("1 бесплатный спин в день  ·  шансы честные*"), UI.IC.dice, Color("ff8800"))
	var box: VBoxContainer = ov.body
	var wh := Wheel.new()
	wh.custom_minimum_size = Vector2(0, 640)
	box.add_child(wh)
	var status := UI.label("", 22, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(status)
	var row := UI.vbox(10)
	box.add_child(row)
	box.add_child(UI.wrap_label(L.t("* шансы честные для нас. Сектор \"727\" занимает 1/8 колеса, а выпадает в 2% случаев. Это называется \"геймдизайн\"."), 14, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	var spinning := [false]
	var refresh := [null]
	var spin := func(paid: String):
		if spinning[0]:
			return
		if paid == "gems" and not G.pay({"gems": WHEEL_SPIN_GEMS}):
			Sfx.play("error")
			UI.toast(L.t("Не хватает гемов. Колесо бесплатное только раз в день."), UI.RED, UI.IC.gem)
			return
		if paid == "free":
			G.s.wheel_day = G.today()
			G.save()
		spinning[0] = true
		refresh[0].call()
		# выбираем результат по весам, потом докручиваем колесо к нему
		var total := 0
		for sct in WHEEL:
			total += int(sct[4])
		var x := randi() % total
		var k := 0
		for i in WHEEL.size():
			x -= int(WHEEL[i][4])
			if x < 0:
				k = i
				break
		var step := TAU / WHEEL.size()
		var off := randf_range(-0.38, 0.38) * step
		if k == 1:
			off = 0.46 * step  # "НИЧЕГО" - тормозим впритык к 727. Почти!
		var target := -k * step + off
		var cur := wh.rot
		var dest := cur - fposmod(cur, TAU) + TAU * 6 + fposmod(target, TAU)
		var tw := wh.create_tween()
		tw.tween_method(wh.set_rot, cur, dest, 4.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		await tw.finished
		spinning[0] = false
		_wheel_result(k)
		if is_instance_valid(status):
			refresh[0].call()
	refresh[0] = func():
		for c in row.get_children():
			c.queue_free()
		var free: bool = G.s.wheel_day != G.today()
		status.text = L.t("Крутится...") if spinning[0] else (L.t("Бесплатный спин доступен!") if free else L.t("Бесплатный спин завтра. Или..."))
		if spinning[0]:
			return
		if free:
			var b := UI.button(UI.IC.dice + L.t("  КРУТИТЬ БЕСПЛАТНО"), UI.PINK, Vector2(0, 80), 24)
			b.pressed.connect(func(): spin.call("free"))
			UI.pulse(b, 1.03, 0.8)
			row.add_child(b)
		else:
			var b2 := UI.button(UI.IC.youtube + L.t("  КРУТИТЬ ЗА РЕКЛАМУ"), UI.YT_RED, Vector2(0, 74), 22)
			b2.pressed.connect(func(): UI.main.ads.offer_ad(L.t("1 спин колеса peppy"), func(): spin.call("ad")))
			row.add_child(b2)
			var b3 := UI.button(L.t("КРУТИТЬ ЗА %d %s") % [WHEEL_SPIN_GEMS, UI.IC.gem], UI.BG2, Vector2(0, 66), 20)
			b3.pressed.connect(func(): spin.call("gems"))
			row.add_child(b3)
	refresh[0].call()
	Story.once("tut_wheel")


static func _wheel_result(k: int) -> void:
	var sct: Array = WHEEL[k]
	var res = sct[3]
	if res is String and res == "ban":
		restricted()
	elif res is String and res == "again":
		G.s.wheel_day = ""
		G.save()
		Sfx.play("coin")
		UI.toast(L.t("ЕЩЁ ОДИН СПИН! Колесо любит тебя (сегодня)."), UI.PURPLE, UI.IC.repeat)
	elif (res as Dictionary).is_empty():
		Sfx.play("lose")
		UI.message(L.t("ПОЧТИ!"), L.t("Стрелка остановилась в миллиметре от 727 гемов.\nЭто случайность. Мы бы никогда не стали так делать.\n\nПопробуй ещё раз!"), L.t("ЕЩЁ РАЗ"), null, UI.IC.x)
	else:
		G.add(res)
		if int((res as Dictionary).get("gems", 0)) == 727:
			G.medal("jackpot")
			UI.reward_popup(res, L.t("ДЖЕКПОТ! WYSI"))
		else:
			UI.reward_popup(res)


# ================= фейковый рестрикт =================
static func restricted() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("opaque", true)
	UI.overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("1a0508")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	root.add_child(UI.triangles(Color("2a0a10"), 1.0))
	var v := UI.vbox(16)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(UI.margin(v, 40))
	(v.get_parent() as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_child(UI.icon_label(UI.IC.lock, 120, Color("ff3355")))
	v.add_child(UI.title("ACCOUNT RESTRICTED", 44, Color("ff3355"), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(L.t("Ваш аккаунт ограничен"), 26, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	var pv := UI.panel(Color(0, 0, 0, 0.4), 10, Color("ff3355"), 2, 18)
	var pl := UI.vbox(8)
	pl.add_child(UI.wrap_label(L.t("Игрок: %s\nПричина: подозрение на релакс-чит (слишком везучий на колесе).\nДоказательства: реплей, где ты крутишь колесо одной рукой.\nРешение: peppy лично посмотрел и кивнул.") % G.s.name, 19, UI.CONTENT))
	pv.add_child(pl)
	v.add_child(pv)
	var cd := UI.title("10", 80, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(cd)
	var cdl := UI.label(L.t("до снятия ограничения"), 18, UI.LIGHT, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(cdl)
	var appeal := UI.button(UI.IC.mail + L.t("  ОБЖАЛОВАТЬ"), UI.BG2, Vector2(0, 74), 22)
	appeal.disabled = true
	appeal.modulate.a = 0.35
	v.add_child(appeal)
	Sfx.play("error")
	UI.shake(v, 20.0, 0.5)
	G.medal("banned")
	appeal.pressed.connect(func():
		UI.close_popup(root)
		G.add({"gems": 300})
		UI.message(L.t("АПЕЛЛЯЦИЯ ОДОБРЕНА"), L.t("Ты оказался не читером, а просто невезучим.\nДержи 300 гемов за моральный ущерб."), L.t("СПАСИБО, PEPPY"), null, UI.IC.check))
	for i in range(10, -1, -1):
		if not is_instance_valid(cd):
			return
		cd.text = str(i)
		await cd.get_tree().create_timer(1.0).timeout
	if is_instance_valid(appeal):
		appeal.disabled = false
		appeal.modulate.a = 1.0
		cdl.text = L.t("ограничение можно обжаловать")
		UI.pulse(appeal, 1.04, 0.7)


# ================= БАШНЯ 727 =================
static func tower() -> void:
	var ov := UI.screen_overlay(L.t("Башня 727"), L.t("бесконечные этажи · без энергии · награды за каждый этаж"), UI.IC.rocket, Color("8866ff"))
	var box: VBoxContainer = ov.body
	var build := [null]
	build[0] = func():
		for c in box.get_children():
			c.queue_free()
		var cleared := int(G.s.tower)
		var f := cleared + 1
		var enemies := G.tower_enemies(f)
		var ep := 0
		for e in enemies:
			ep += G.stats(e.id, e.lvl, e.stars, e.get("boss", false)).power
		var my := G.team_power()
		# текущий этаж
		var cur := UI.panel(UI.BG4, 12, Color("8866ff"), 3, 16)
		var cv := UI.vbox(10)
		var th := UI.hbox(10)
		th.add_child(UI.title(L.t("ЭТАЖ %d") % f, 40, Color.WHITE))
		th.add_child(UI.spacer())
		th.add_child(UI.star_chip(snappedf(1.5 + f * 0.12, 0.01), 17))
		if f % 10 == 0:
			th.add_child(UI.chip("BOSS", UI.RED, 16))
		cv.add_child(th)
		cv.add_child(UI.label(G.tower_name(f), 20, UI.LIGHT, true))
		var er := UI.hbox(6)
		er.alignment = BoxContainer.ALIGNMENT_CENTER
		for e in enemies:
			var c: Control = UI.hero_card(e.id, e.lvl, e.stars, Vector2(118, 150))
			if e.get("boss", false):
				c.badge = "BOSS"
			er.add_child(c)
		cv.add_child(er)
		var sr := UI.hbox(20)
		sr.add_child(UI.stat(L.t("ВРАГИ"), UI.fmt_sep(ep), UI.RED))
		sr.add_child(UI.stat(L.t("ТВОЙ ОТРЯД"), UI.fmt_sep(my), Color("88da20") if my >= ep else UI.ORANGE))
		sr.add_child(UI.spacer())
		var rr := UI.res_row(G.tower_reward(f), 18, 24)
		sr.add_child(rr)
		cv.add_child(sr)
		var go := UI.button(UI.IC.fist + L.t("  ШТУРМ ЭТАЖА %d") % f, UI.PINK, Vector2(0, 80), 24)
		go.pressed.connect(func(): Story.once("tower_%d" % f, func():
			P.formation(func():
				UI.main.start_battle({"mode": "tower", "title": L.t("БАШНЯ 727 · ЭТАЖ %d · %s") % [f, G.tower_name(f)], "sr": snappedf(1.5 + f * 0.12, 0.01), "enemies": enemies,
					"on_end": func(win: bool, _info: Dictionary):
						if not win:
							return {}
						G.s.tower = f
						var rew := G.tower_reward(f)
						G.add(rew)
						var drop := G.gear_drop(f * 2, f % 5 == 0)
						if drop != "":
							UI.toast(L.t("Выпал девайс: ") + G.gear_info(drop).name, G.GEAR_TIER_COLORS[int(G.gear_info(drop).t)], UI.IC.keyboard)
						if f >= 10:
							G.medal("tower10")
						if f >= 27:
							G.medal("tower27")
						if f == 27:
							Story.once("tower_27_end", Callable(), true)
						if is_instance_valid(box):
							build[0].call()
						return rew}), ep)))
		cv.add_child(go)
		cur.add_child(cv)
		# что выше
		box.add_child(UI.section(L.t("ВЫШЕ"), UI.IC.up, Color("8866ff")))
		for nf in range(f + 4, f, -1):
			box.add_child(_tower_row(nf, false))
		box.add_child(cur)
		if cleared > 0:
			box.add_child(UI.section(L.t("ПРОЙДЕНО: %d") % cleared, UI.IC.check, Color("88da20")))
			for pf in range(cleared, maxi(0, cleared - 5), -1):
				box.add_child(_tower_row(pf, true))
	build[0].call()
	var sb := UI.button(UI.IC.book + L.t("  СЮЖЕТ"), UI.BG3, Vector2(170, 64), 20)
	sb.pressed.connect(func(): Story.gallery())
	ov.footer.add_child(sb)
	Story.once("tower_intro")


static func _tower_row(f: int, done: bool) -> Control:
	var p := UI.panel(UI.BG4 if not done else UI.BG6, 10, Color.TRANSPARENT, 0, 12)
	var h := UI.hbox(12)
	var n := UI.label("%d" % f, 26, Color.WHITE if not done else UI.DIM, true)
	n.custom_minimum_size.x = 56
	h.add_child(n)
	var nl := UI.label(G.tower_name(f), 19, UI.CONTENT if not done else UI.DIM, true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.clip_text = true
	h.add_child(nl)
	if f % 10 == 0:
		h.add_child(UI.chip("BOSS", UI.RED, 14))
	if f == 27:
		h.add_child(UI.chip(L.t("727-БИЛЕТ"), Color("18158e"), 14, Color("ffd966")))
	elif f % 5 == 0:
		h.add_child(UI.chip(UI.IC.ticket + L.t(" БИЛЕТ"), UI.BG2, 14))
	h.add_child(UI.icon_label(UI.IC.check if done else UI.IC.lock, 20, Color("88da20") if done else UI.BG1))
	p.add_child(h)
	return p
