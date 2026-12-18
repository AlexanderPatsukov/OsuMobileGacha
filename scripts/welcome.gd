extends RefCounted
## Первый запуск: выбор языка (RU / EN) и ника. Язык потом меняется в профиле.

## Флажок: RU - триколор, EN - полосы со звёздным углом.
class Flag extends Control:
	var code := "ru"

	func _draw() -> void:
		var s := size
		if code == "ru":
			var cols := [Color.WHITE, Color("0039a6"), Color("d52b1e")]
			for i in 3:
				draw_rect(Rect2(0, s.y * i / 3.0, s.x, s.y / 3.0), cols[i])
		else:
			for i in 7:
				draw_rect(Rect2(0, s.y * i / 7.0, s.x, s.y / 7.0), Color("b22234") if i % 2 == 0 else Color.WHITE)
			draw_rect(Rect2(0, 0, s.x * 0.45, s.y * 4 / 7.0), Color("3c3b6e"))
			for yy in 3:
				for xx in 4:
					draw_circle(Vector2(s.x * 0.06 + xx * s.x * 0.105, s.y * 0.1 + yy * s.y * 0.17), 2.5, Color.WHITE)
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.3), false, 2.0)


## Экран выбора языка. Вызывается из main до сборки интерфейса; parent - сам main.
static func language_screen(parent: Control, on_pick: Callable) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(root)
	var bg := ColorRect.new()
	bg.color = UI.BG6
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	root.add_child(UI.triangles(UI.hsl(333, 0.35, 0.12), 1.2))
	var v := UI.vbox(18)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.offset_left = 40
	v.offset_right = -40
	root.add_child(v)
	v.add_child(UI.title("osu! LEGENDS", 60, UI.PINK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("RAID OF 727", 26, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.gap(30))
	v.add_child(UI.label("Выбери язык  ·  Choose your language", 22, UI.LIGHT, true, HORIZONTAL_ALIGNMENT_CENTER))
	for opt in [["ru", "РУССКИЙ", "для своих"], ["en", "ENGLISH", "for the rest of the world"]]:
		var b := Button.new()
		b.custom_minimum_size.y = 120
		for st in ["normal", "hover", "pressed", "focus"]:
			var s := UI.sb(UI.BG4 if st != "hover" else UI.BG3, 14, UI.PINK, 2, 0)
			s.skew = Vector2(UI.SHEAR * 0.4, 0)
			b.add_theme_stylebox_override(st, s)
		var h := UI.hbox(22)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 34
		h.offset_right = -24
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fl := Flag.new()
		fl.code = opt[0]
		fl.custom_minimum_size = Vector2(96, 64)
		fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(fl)
		var tv := UI.vbox(0)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(UI.label(opt[1], 32, Color.WHITE, true))
		tv.add_child(UI.label(opt[2], 17, UI.LIGHT))
		h.add_child(tv)
		b.add_child(h)
		var code: String = opt[0]
		b.pressed.connect(func():
			Sfx.play("click")
			on_pick.call(code))
		v.add_child(b)
	v.add_child(UI.gap(20))
	v.add_child(UI.label("язык можно сменить в профиле  ·  you can change it in the profile", 15, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	return root


## Попап "Как тебя зовут?" перед соглашением.
static func nickname_popup() -> Control:
	var v := UI.vbox(14)
	var top := UI.hbox(14)
	var card: Control = UI.hero_card("pippi", 1, 1, Vector2(120, 150))
	card.show_level = false
	top.add_child(card)
	var bubble := UI.panel(UI.BG3, 12, UI.PINK, 2, 14)
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bubble.add_child(UI.wrap_label(L.t("Приветики! Перед тем как начнём - представься. Как матушка назвала тебя при рождении?"), 18, Color.WHITE))
	top.add_child(bubble)
	v.add_child(top)
	var row := UI.hbox(10)
	var le := LineEdit.new()
	le.text = DB.random_nick()
	le.max_length = 16
	le.custom_minimum_size.y = 64
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.add_theme_font_size_override("font_size", 26)
	le.select_all_on_focus = true
	row.add_child(le)
	var dice := UI.button(UI.IC.dice, UI.BG2, Vector2(70, 64), 26)
	dice.pressed.connect(func():
		Sfx.play("click")
		le.text = DB.random_nick())
	row.add_child(dice)
	v.add_child(row)
	v.add_child(UI.label(L.t("3-16 символов. Кубик - случайный ник."), 15, UI.DIM))
	# окно создаётся после лямбды, а лямбда копирует переменные при создании - поэтому ссылка через массив
	var pop := [null]
	var ok := func():
		var t := le.text.strip_edges()
		if t.length() < 3:
			Sfx.play("error")
			UI.toast(L.t("Слишком короткий ник. Минимум 3 символа."), UI.RED, UI.IC.user)
			return
		G.s.name = t
		G.save()
		if UI.main:
			UI.main._refresh_top()
		UI.close_popup(pop[0])
	pop[0] = UI.popup(L.t("КАК ТЕБЯ ЗОВУТ?"), v, [[UI.IC.check + L.t("  ЭТО Я"), UI.PINK, ok, false]], false, 640, UI.IC.user)
	le.text_submitted.connect(func(_t): ok.call())
	return pop[0]


## Попап смены языка из профиля: сохраняем и перезапускаем сцену.
static func language_popup() -> void:
	var v := UI.vbox(12)
	var pop := [null]
	for opt in [["ru", "РУССКИЙ"], ["en", "ENGLISH"]]:
		var code: String = opt[0]
		var b := UI.button(opt[1] + ("  " + UI.IC.check if L.lang == code else ""), UI.PINK if L.lang == code else UI.BG3, Vector2(0, 72), 24)
		b.pressed.connect(func():
			Sfx.play("click")
			UI.close_popup(pop[0])
			if code != L.lang:
				apply_language(code, true))
		v.add_child(b)
	pop[0] = UI.popup("ЯЗЫК  ·  LANGUAGE", v, [], true, 560, UI.IC.chat)


static func apply_language(code: String, quick: bool) -> void:
	G.s.lang = code
	L.set_lang(code)
	G.save()
	if quick:
		G.set_meta("quick_reload", true)
	G.get_tree().reload_current_scene()
