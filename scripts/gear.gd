extends RefCounted
## Снаряжение героев: клава, планшет, моник, скин. Сетап в профиле героя, инвентарь "Девайсы", лутбоксы.

const HeroCard = preload("res://scripts/hero_card.gd")
const Story = preload("res://scripts/story.gd")

static func tex(gid: String) -> Texture2D:
	return GearIcon.get_tex(gid)


static func slot_info(slot: String) -> Dictionary:
	for sl in G.GEAR_SLOTS:
		if sl.id == slot:
			return L.cached("slot:" + slot, sl, ["name"])
	return {}


static func bonus_text(b: Dictionary) -> String:
	var parts := []
	for k in ["hp", "atk", "def"]:
		if float(b.get(k, 0.0)) > 0.0:
			parts.append("+%d%% %s" % [roundi(float(b[k]) * 100.0), {"hp": "HP", "atk": "ATK", "def": "DEF"}[k]])
	if int(b.get("spd", 0)) > 0:
		parts.append("+%d SPD" % int(b.spd))
	return "  ".join(parts)


## Иконка девайса: скруглённая картинка + рамка цвета редкости. gid == "" - пустой слот.
class GearIcon extends Control:
	var gid := ""
	var slot := ""
	var count := -1
	var dim := false
	var _t := 0.0
	var _st := StyleBoxFlat.new()
	static var _cache := {}

	static func get_tex(id: String) -> Texture2D:
		if not _cache.has(id):
			var p := "res://assets/gear/%s.png" % id
			_cache[id] = load(p) if ResourceLoader.exists(p) else null
		return _cache[id]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		_st.draw_center = false
		_st.anti_aliasing = true
		set_process(gid != "" and int(G.gear_info(gid).get("t", 0)) == 2 and not dim)

	func _process(delta: float) -> void:
		_t += delta
		if is_visible_in_tree() and get_global_rect().intersects(get_viewport_rect()):
			queue_redraw()

	func _draw() -> void:
		var s := size
		var r := clampf(s.x * 0.09, 6, 16)
		var shape := HeroCard.rrect(s, r)
		var info := G.gear_info(gid) if gid != "" else {}
		var t := int(info.get("t", -1))
		var col: Color = G.GEAR_TIER_COLORS[t] if t >= 0 else UI.BG2
		draw_colored_polygon(shape, UI.hsl(col.h * 360.0, 0.25 if t >= 0 else 0.1, 0.17))
		# мягкое свечение цвета редкости снизу
		if t >= 0:
			var cols := PackedColorArray()
			for p in shape:
				cols.append(Color(col.r, col.g, col.b, 0.28 * clampf(p.y / s.y, 0.0, 1.0)))
			draw_polygon(shape, cols)
		var tx: Texture2D = get_tex(gid) if gid != "" else null
		if tx:
			var uvs := PackedVector2Array()
			for p in shape:
				uvs.append(p / s)
			draw_polygon(shape, PackedColorArray([Color.WHITE]), uvs, tx)
		elif gid == "":
			var ic: String = UI.IC.plus
			for sl in G.GEAR_SLOTS:
				if sl.id == slot:
					ic = UI.IC.get(sl.icon, UI.IC.plus)
			var fs := int(s.x * 0.34)
			var w := UI.font_icon.get_string_size(ic, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(UI.font_icon, s / 2 + Vector2(-w / 2, fs * 0.36), ic, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.BG1)
		if dim:
			draw_colored_polygon(shape, Color(UI.BG6.r, UI.BG6.g, UI.BG6.b, 0.72))
		# рамка
		var bc := col
		if t == 2 and not dim:
			bc = col.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 4.0))
		_st.border_color = bc
		_st.set_border_width_all(3 if t >= 1 else 2)
		_st.set_corner_radius_all(int(r))
		draw_style_box(_st, Rect2(Vector2.ZERO, s))
		if count >= 0:
			var txt := "x%d" % count
			var fs2 := int(clampf(s.x / 7.0, 12, 20))
			var w2 := UI.font_heavy.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
			var br := Rect2(Vector2(s.x - w2 - 14, s.y - fs2 - 12), Vector2(w2 + 10, fs2 + 6))
			draw_rect(br, Color(0, 0, 0, 0.7))
			draw_string(UI.font_heavy, br.position + Vector2(5, fs2 + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color.WHITE)


static func icon(gid: String, sz: float, count := -1, slot := "", dim := false) -> Control:
	var gi := GearIcon.new()
	gi.gid = gid
	gi.slot = slot
	gi.count = count
	gi.dim = dim
	gi.custom_minimum_size = Vector2(sz, sz)
	return gi


static func tier_chip(t: int, fs := 14) -> Control:
	return UI.chip(G.GEAR_TIERS[t], G.GEAR_TIER_COLORS[t], fs)


# ================= блок "СЕТАП" в профиле героя =================
static func setup_section(hero_id: String, rebuild: Callable) -> Control:
	var v := UI.vbox(10)
	var head := UI.hbox(10)
	head.add_child(UI.section(L.t("Сетап"), UI.IC.keyboard, Color("ffb020")))
	head.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var auto := UI.button(UI.IC.wand + L.t("  АВТО"), UI.BG2, Vector2(140, 48), 17)
	auto.pressed.connect(func():
		var n := G.auto_equip(hero_id)
		if n > 0:
			Sfx.play("coin", 1.2)
			UI.toast(L.t("Надето девайсов: %d") % n, Color("ffb020"), UI.IC.keyboard)
			rebuild.call()
		else:
			UI.toast(L.t("Лучше ничего нет. Открой коробку с Авито!"), UI.GOLD, UI.IC.box))
	head.add_child(auto)
	v.add_child(head)
	var row := UI.hbox(10)
	var g := G.gear_of(hero_id)
	for sl in G.GEAR_SLOTS:
		var gid: String = g.get(sl.id, "")
		var cell := UI.vbox(4)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cc := CenterContainer.new()
		cc.add_child(icon(gid, 150, -1, sl.id))
		cell.add_child(cc)
		var nm := UI.label(G.gear_info(gid).name if gid != "" else sl.name, 14, Color.WHITE if gid != "" else UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER)
		nm.clip_text = true
		nm.custom_minimum_size.x = 150
		cell.add_child(nm)
		var slot_id: String = sl.id
		UI.on_tap(cell, func(): pick(hero_id, slot_id, rebuild))
		row.add_child(cell)
	v.add_child(row)
	var b := G.gear_bonus(hero_id)
	var txt := bonus_text(b) if not b.is_empty() else L.t("Пусто. Герой играет на тачпаде ноутбука.")
	if G.has_full_set(hero_id):
		txt = L.t("БЛАТНОЙ СЕТАП!  ") + txt
	v.add_child(UI.label(txt, 16, Color("ffb020") if G.has_full_set(hero_id) else UI.LIGHT, true, HORIZONTAL_ALIGNMENT_CENTER))
	return v


# ================= выбор девайса в слот =================
static func pick(hero_id: String, slot: String, on_done: Callable) -> void:
	var sl := slot_info(slot)
	var v := UI.vbox(10)
	var cur: String = G.gear_of(hero_id).get(slot, "")
	var root_ref := [null]
	if cur != "":
		v.add_child(UI.label(L.t("Сейчас надето:"), 16, UI.LIGHT, true))
		v.add_child(_row(cur, -1, L.t("СНЯТЬ"), UI.BG2, func():
			G.unequip(hero_id, slot)
			UI.close_popup(root_ref[0])
			on_done.call()))
	var any := false
	var items := G.GEAR.filter(func(x): return x.slot == slot and G.gear_count(x.id) > 0)
	items.sort_custom(func(a, b): return int(a.t) > int(b.t))
	if not items.is_empty():
		v.add_child(UI.label(L.t("В инвентаре:"), 16, UI.LIGHT, true))
	for it in items:
		any = true
		var gid: String = it.id
		v.add_child(_row(gid, G.gear_count(gid), L.t("НАДЕТЬ"), UI.PINK, func():
			G.equip(hero_id, gid)
			Sfx.play("coin", 1.1)
			UI.close_popup(root_ref[0])
			on_done.call()))
	if not any:
		v.add_child(UI.wrap_label(L.t("В инвентаре нет ни одного девайса этого типа.\nОни падают с боёв кампании и башни, а ещё лежат в коробках с Авито."), 18, UI.CONTENT, HORIZONTAL_ALIGNMENT_CENTER))
	var sc := UI.scroll(v)
	sc.custom_minimum_size.y = 560
	root_ref[0] = UI.popup(sl.name, sc, [[UI.IC.box + L.t("  ДЕВАЙСЫ И КОРОБКИ"), UI.BG2, func(): devices()]], true, 660, UI.IC.get(sl.icon, UI.IC.plus))


static func _row(gid: String, count: int, btn: String, col: Color, cb: Callable) -> Control:
	var info := G.gear_info(gid)
	var p := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 10)
	var h := UI.hbox(12)
	h.add_child(icon(gid, 96, count))
	var tv := UI.vbox(4)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var th := UI.hbox(8)
	th.add_child(tier_chip(int(info.t), 13))
	tv.add_child(th)
	var nl := UI.label(info.name, 19, Color.WHITE, true)
	nl.clip_text = true
	tv.add_child(nl)
	tv.add_child(UI.label(bonus_text(info.bonus), 15, Color("ffb020"), true))
	h.add_child(tv)
	var b := UI.button(btn, col, Vector2(140, 56), 17)
	b.pressed.connect(cb)
	h.add_child(b)
	p.add_child(h)
	return p


# ================= "Девайсы": инвентарь, сборка, коробки =================
static func devices() -> void:
	var ov := UI.screen_overlay(L.t("Девайсы"), L.t("клавы · планшеты · мониторы · скины"), UI.IC.keyboard, Color("ffb020"))
	var box: VBoxContainer = ov.body
	var tab := [0]
	var build := [null]
	build[0] = func():
		for c in box.get_children():
			c.queue_free()
		# коробки
		box.add_child(UI.section(L.t("Коробки"), UI.IC.box, Color("ffb020")))
		var br := UI.hbox(10)
		for bx in G.GEAR_BOXES:
			var bp := UI.panel(UI.BG4, 10, G.GEAR_TIER_COLORS[2] if bx.id == "dns" else UI.BG2, 2, 12)
			bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var bv := UI.vbox(6)
			bv.add_child(UI.label(UI.IC.box + "  " + L.t(bx.name), 20, Color.WHITE, true))
			bv.add_child(UI.wrap_label(bx.desc, 14, UI.LIGHT))
			var w: Array = bx.w
			bv.add_child(UI.label(L.t("БИЧ %d%%  ·  НОРМ %d%%  ·  БЛАТНОЙ %d%%") % [w[0], w[1], w[2]], 13, UI.DIM, true))
			var bb := UI.button("%d %s" % [bx.gems, UI.IC.gem], UI.PINK if bx.id == "avito" else Color("ffb020"), Vector2(0, 56), 19)
			var bxd: Dictionary = bx
			bb.pressed.connect(func():
				if not G.pay({"gems": bxd.gems}):
					Sfx.play("error")
					UI.toast(L.t("Не хватает гемов"), UI.RED, UI.IC.gem)
					return
				var gid := G.roll_gear(bxd.w)
				G.give_gear(gid)
				reveal(gid, bxd.name)
				build[0].call())
			bv.add_child(bb)
			bp.add_child(bv)
			br.add_child(bp)
		box.add_child(br)
		var ad := UI.button(UI.IC.youtube + L.t("  КОРОБКА С АВИТО ЗА РЕКЛАМУ"), UI.YT_RED, Vector2(0, 60), 18)
		ad.pressed.connect(func():
			UI.main.ads.offer_ad(L.t("Коробка с Авито"), func():
				var gid := G.roll_gear(G.GEAR_BOXES[0].w)
				G.give_gear(gid)
				reveal(gid, L.t("Коробка с Авито"))
				if is_instance_valid(box):
					build[0].call()))
		box.add_child(ad)
		# инвентарь
		box.add_child(UI.section(L.t("Инвентарь"), UI.IC.list, UI.BLUE))
		var names := [L.t("ВСЕ")]
		for sl in G.GEAR_SLOTS:
			names.append(sl.name)
		box.add_child(UI.tabs(names, tab[0], func(i):
			tab[0] = i
			build[0].call()))
		for it in G.GEAR:
			if tab[0] > 0 and it.slot != G.GEAR_SLOTS[tab[0] - 1].id:
				continue
			var n := G.gear_count(it.id)
			var p := UI.panel(UI.BG4 if n > 0 else UI.BG6, 10, Color.TRANSPARENT, 0, 10)
			var h := UI.hbox(12)
			h.add_child(icon(it.id, 104, n, "", n == 0))
			var tv := UI.vbox(3)
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var th := UI.hbox(8)
			th.add_child(tier_chip(int(it.t), 13))
			th.add_child(UI.label(slot_info(it.slot).name, 13, UI.DIM, true))
			tv.add_child(th)
			tv.add_child(UI.label(it.name, 19, Color.WHITE if n > 0 else UI.DIM, true))
			tv.add_child(UI.label(bonus_text(it.bonus), 15, Color("ffb020"), true))
			var dl := UI.wrap_label(it.desc, 14, UI.LIGHT)
			tv.add_child(dl)
			h.add_child(tv)
			if int(it.t) < 2:
				var mb := UI.button("3 → 1\n" + L.t(G.GEAR_TIERS[int(it.t) + 1]), UI.PURPLE if n >= 3 else UI.BG3, Vector2(116, 76), 15)
				mb.disabled = n < 3
				var gid: String = it.id
				mb.pressed.connect(func():
					var up := G.gear_merge(gid)
					if up != "":
						reveal(up, L.t("Сборка 3 → 1"))
						build[0].call())
				h.add_child(mb)
			p.add_child(h)
			box.add_child(p)
		box.add_child(UI.wrap_label(L.t("Девайсы падают с боёв кампании и башни. Три одинаковых собираются в девайс следующей редкости. Полный блатной сетап на одном герое: +10% ко всему и +5 SPD."), 14, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	build[0].call()
	Story.once("tut_devices")


# ================= анимация выпадения =================
static func reveal(gid: String, source := "") -> void:
	var info := G.gear_info(gid)
	var t := int(info.t)
	var col: Color = G.GEAR_TIER_COLORS[t]
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	UI.overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.88)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var ang := [0.0]
	var rays := Control.new()
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		var c := Vector2(rays.size.x / 2, rays.size.y * 0.42)
		for i in 14:
			var a: float = TAU * i / 14 + ang[0]
			rays.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * 800, c + Vector2(cos(a + 0.1), sin(a + 0.1)) * 800]), Color(col.r, col.g, col.b, 0.05 + 0.04 * t)))
	root.add_child(rays)
	var tm := Timer.new()
	tm.wait_time = 1.0 / 60.0
	tm.autostart = true
	tm.timeout.connect(func():
		ang[0] += 0.006
		rays.queue_redraw())
	root.add_child(tm)
	var v := UI.vbox(12)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(v)
	if source != "":
		v.add_child(UI.label(source, 20, UI.LIGHT, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.title([L.t("Ну такое..."), L.t("Норм девайс!"), L.t("БЛАТНОЙ!!!")][t], 44, col, HORIZONTAL_ALIGNMENT_CENTER))
	var cc := CenterContainer.new()
	var gi := icon(gid, 340)
	gi.pivot_offset = Vector2(170, 170)
	cc.add_child(gi)
	v.add_child(cc)
	var chips := UI.hbox(8)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_child(tier_chip(t, 16))
	chips.add_child(UI.chip(slot_info(info.slot).name, UI.BG3, 16))
	v.add_child(chips)
	v.add_child(UI.title(info.name, 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(bonus_text(info.bonus), 22, Color("ffb020"), true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.margin(UI.wrap_label(info.desc, 19, UI.CONTENT, HORIZONTAL_ALIGNMENT_CENTER), 60, 0))
	v.add_child(UI.gap(20))
	v.add_child(UI.label(L.t("тапни, чтобы продолжить"), 17, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	gi.scale = Vector2(0.2, 0.2)
	gi.rotation = -0.5
	var tw := gi.create_tween().set_parallel()
	tw.tween_property(gi, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(gi, "rotation", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(["pop", "win", "legend"][t])
	if t == 2:
		UI.shake(v, 12.0, 0.4)
	var opened := Time.get_ticks_msec()
	root.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and Time.get_ticks_msec() - opened > 500:
			UI.close_popup(root))
