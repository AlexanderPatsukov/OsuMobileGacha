extends RefCounted
## Гардероб Pippi: скины меняют её аватарку везде (карточки, бои, сюжет).
## ЗАПРЕТНЫЙ 18+ до покупки показывается только размытым и под цензурой.

const Story = preload("res://scripts/story.gd")
const COL := Color("ff66aa")


## Картинка скина: скруглённая, с рамкой; censored - плашка "ЦЕНЗУРА" и значок 18+.
class SkinPic extends Control:
	const HC = preload("res://scripts/hero_card.gd")
	var tex: Texture2D
	var censored := false
	var border := Color("ff66aa")
	var radius := 14.0
	var fit := false  # вписать картинку целиком, а не обрезать

	func _draw() -> void:
		var s := size
		var shape := HC.rrect(s, radius)
		draw_colored_polygon(shape, UI.hsl(333, 0.3, 0.18))
		if tex and fit:
			var ts := tex.get_size()
			var kf := minf((s.x - 8) / ts.x, (s.y - 8) / ts.y)
			var ds := ts * kf
			draw_texture_rect(tex, Rect2((s - ds) / 2, ds), false)
		elif tex:
			var ts := tex.get_size()
			var k := maxf(s.x / ts.x, s.y / ts.y)
			var src_size := s / k
			var src := Rect2(Vector2((ts.x - src_size.x) / 2, 0), src_size)
			var uvs := PackedVector2Array()
			for p in shape:
				uvs.append((src.position + p / s * src.size) / ts)
			draw_polygon(shape, PackedColorArray([Color.WHITE]), uvs, tex)
		if censored:
			# чёрная плашка наискосок
			var c := s / 2
			var bw := s.x * 1.3
			var bh := s.y * 0.13
			var ang := -0.2
			var dx := Vector2(cos(ang), sin(ang))
			var dy := Vector2(-dx.y, dx.x)
			var bar := PackedVector2Array([c - dx * bw / 2 - dy * bh / 2, c + dx * bw / 2 - dy * bh / 2, c + dx * bw / 2 + dy * bh / 2, c - dx * bw / 2 + dy * bh / 2])
			for part in Geometry2D.intersect_polygons(bar, shape):
				draw_colored_polygon(part, Color(0, 0, 0, 0.92))
			var fs := int(bh * 0.5)
			var txt := L.t("ЦЕНЗУРА")
			var w := UI.font_heavy.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_set_transform(c, ang)
			draw_string(UI.font_heavy, Vector2(-w / 2, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			draw_set_transform(Vector2.ZERO)
			# значок 18+
			var r := s.x * 0.17
			var bc := Vector2(s.x - r - 8, r + 8)
			draw_circle(bc, r + 3, Color.WHITE)
			draw_circle(bc, r, Color("e8132b"))
			var fs2 := int(r * 0.8)
			var w2 := UI.font_heavy.get_string_size("18+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
			draw_string(UI.font_heavy, bc + Vector2(-w2 / 2, fs2 * 0.35), "18+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color.WHITE)
		var pts := shape.duplicate()
		pts.append(shape[0])
		draw_polyline(pts, border, 4.0, true)


static func skin_tex(id: String, real := false) -> Texture2D:
	if id == "classic":
		return load("res://assets/portraits/pippi.png")
	var info := G.pippi_skin_info(id)
	if info.get("adult", false) and not real and not G.has_pippi_skin(id):
		return load("res://assets/skins/pippi_%s_blur.png" % id)
	return load("res://assets/skins/pippi_%s.png" % id)


static func pic(id: String, sz: Vector2) -> SkinPic:
	var p := SkinPic.new()
	p.custom_minimum_size = sz
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.tex = skin_tex(id)
	var adult: bool = G.pippi_skin_info(id).get("adult", false)
	p.censored = adult and not G.has_pippi_skin(id)
	p.fit = id == "bunny"
	p.border = Color("e8132b") if adult else (UI.YELLOW if id == G.s.pippi_skin else COL)
	return p


## Экран гардероба.
static func wardrobe() -> void:
	var ov := UI.screen_overlay(L.t("Гардероб Pippi"), L.t("наряди няшечку в красивый скинчик"), UI.IC.palette, COL)
	var box: VBoxContainer = ov.body
	var build := [null]
	build[0] = func():
		for c in box.get_children():
			c.queue_free()
		var top := UI.hbox(18)
		var cur := pic(G.s.pippi_skin, Vector2(250, 312))
		top.add_child(cur)
		var tv := UI.vbox(8)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_child(UI.chip(L.t("СЕЙЧАС НАДЕТО"), UI.YELLOW, 15))
		tv.add_child(UI.title(G.pippi_skin_info(G.s.pippi_skin).name, 30, Color.WHITE))
		var bubble := UI.panel(UI.BG3, 14, COL, 2, 14)
		bubble.add_child(UI.wrap_label(L.t("Я няшечка! Наряди меня в красивый скинчик... ммм... аоаоа~"), 19, UI.CONTENT))
		tv.add_child(bubble)
		if not G.s.heroes.has("pippi"):
			tv.add_child(UI.wrap_label(L.t("Купи любой скинчик - и Pippi вступит в твой отряд!"), 16, UI.LIGHT))
		top.add_child(tv)
		box.add_child(top)
		box.add_child(UI.section(L.t("СКИНЧИКИ"), UI.IC.palette, COL))
		for k in G.PIPPI_SKINS:
			box.add_child(_row(k, build[0]))
		box.add_child(UI.wrap_label(L.t("Скин меняет аватарку Pippi везде: в отряде, в боях и в сюжете."), 15, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	build[0].call()


static func _row(k: Dictionary, rebuild: Callable) -> Control:
	var id: String = k.id
	var adult: bool = k.get("adult", false)
	var owned := G.has_pippi_skin(id)
	var worn: bool = G.s.pippi_skin == id
	var p := UI.panel(UI.BG4, 12, Color("e8132b") if adult else (UI.YELLOW if worn else Color.TRANSPARENT), 2 if adult or worn else 0, 12)
	var h := UI.hbox(14)
	h.add_child(pic(id, Vector2(150, 188)))
	var v := UI.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chips := UI.hbox(6)
	if adult:
		chips.add_child(UI.chip("18+", Color("e8132b"), 15))
		chips.add_child(UI.chip(L.t("ЖЁСТКО"), UI.BG6, 15, Color("ff8080")))
	elif k.get("hot", false):
		chips.add_child(UI.chip(L.t("ГОРЯЧО"), UI.ORANGE, 15))
	elif id == "mascot2007":
		chips.add_child(UI.chip(L.t("НОВИНКА"), COL, 15))
	else:
		chips.add_child(UI.chip(L.t("БАЗОВЫЙ"), UI.BG2, 15))
	v.add_child(chips)
	v.add_child(UI.label(k.name, 22, Color("ff8080") if adult else Color.WHITE, true))
	v.add_child(UI.wrap_label(k.desc, 16, UI.LIGHT))
	var btn: Button
	if worn:
		btn = UI.button(UI.IC.check + L.t("  НАДЕТО"), UI.BG2, Vector2(0, 56), 18)
		btn.disabled = true
	elif owned:
		btn = UI.button(L.t("НАДЕТЬ"), COL, Vector2(0, 56), 20)
		btn.pressed.connect(func():
			Sfx.play("click")
			G.set_pippi_skin(id)
			UI.toast(L.t("Pippi теперь в скине \"%s\"") % L.t(k.name), COL, UI.IC.palette)
			rebuild.call())
	else:
		var price := int(k.price.get("gems", 0))
		btn = UI.button(L.t("КУПИТЬ  %s %s") % [UI.fmt_sep(price), UI.IC.gem], Color("e8132b") if adult else COL, Vector2(0, 56), 20)
		btn.pressed.connect(func(): _buy(id, rebuild))
	v.add_child(btn)
	h.add_child(v)
	p.add_child(h)
	return p


static func _buy(id: String, rebuild: Callable) -> void:
	var info := G.pippi_skin_info(id)
	if not G.can_pay(info.price):
		Sfx.play("error")
		UI.toast(L.t("Не хватает гемов! Посмотри рекламу :)"), UI.RED, UI.IC.gem)
		return
	if info.get("adult", false):
		UI.confirm(L.t("Тебе есть 18?"), L.t("Этот скин содержит материалы, которые модерация osu! удалила за 7 минут. Подтверди, что тебе есть 18 и рядом нет мамы."), L.t("МНЕ ЕСТЬ 18"), func():
			if G.buy_pippi_skin(id):
				rebuild.call()
				uncensor(id), Color("e8132b"), UI.IC.warn)
		return
	if G.buy_pippi_skin(id):
		Sfx.play("legend")
		rebuild.call()
		Story.play("pippi_" + id)


## "Снятие цензуры": долгая загрузка, потом показываем, что там на самом деле.
static func uncensor(id: String) -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("opaque", true)
	UI.overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.02)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var v := UI.vbox(18)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(v)
	var head := UI.title(L.t("ЗАПРЕТНЫЙ 18+"), 40, Color("ff5060"), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(head)
	var cc := CenterContainer.new()
	var p := pic(id, Vector2(440, 550))
	p.censored = true
	p.tex = load("res://assets/skins/pippi_%s_blur.png" % id)
	p.pivot_offset = Vector2(220, 275)
	cc.add_child(p)
	v.add_child(cc)
	var st := UI.label(L.t("Проверяем возраст..."), 22, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(st)
	var bar := UI.progress(0, 100, Color("e8132b"), 12)
	v.add_child(UI.margin(bar, 80, 0))
	var hint := UI.label("", 17, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(hint)
	var steps := [L.t("Проверяем возраст..."), L.t("Отключаем безопасный поиск..."), L.t("Закрываем дверь в комнату..."), L.t("Прячем от мамы..."), L.t("СНИМАЕМ ЦЕНЗУРУ...")]
	var state := {"done": false}
	var tw := root.create_tween()
	for i in steps.size():
		tw.tween_callback(func():
			st.text = steps[i]
			Sfx.play("pop", 0.8 + i * 0.1, -6.0))
		tw.tween_property(bar, "value", (i + 1) * 20.0, 0.7)
	tw.tween_callback(func():
		p.tex = load("res://assets/skins/pippi_%s.png" % id)
		p.censored = false
		p.queue_redraw()
		head.text = L.t("ЗАТРОЛЛЕН!")
		head.add_theme_color_override("font_color", UI.YELLOW)
		st.text = L.t("Скин надет. Pippi теперь такая во всех боях.")
		hint.text = L.t("тапни, чтобы продолжить")
		bar.visible = false
		Sfx.play("miss")
		UI.shake(v, 18.0, 0.5)
		p.scale = Vector2(1.15, 1.15)
		p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		state.done = true)
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)
	tw.parallel().tween_property(flash, "color:a", 0.9, 0.05)
	tw.tween_property(flash, "color:a", 0.0, 0.5)
	root.gui_input.connect(func(e):
		if state.done and e is InputEventMouseButton and not e.pressed:
			state.done = false
			UI.close_popup(root)
			Story.play("pippi_" + id))
