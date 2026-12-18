extends Control
## Кампания как song select в osu!: главы = битмапсеты, этапы = сложности.

const P = preload("res://scripts/popups.gd")
const Story = preload("res://scripts/story.gd")
const GRADE_ORDER := ["D", "C", "B", "A", "S", "SS"]

var open_ch := -1
var sel := -1
var list: VBoxContainer
var energy_lbl: Label


static func stage_sr(stage: int) -> float:
	return snappedf(1.2 + stage * 0.105 + (0.35 if stage % 10 == 9 else 0.0), 0.01)


func _ready() -> void:
	var cur := mini(int(G.s.stage), DB.max_stage() - 1)
	if open_ch < 0:
		open_ch = cur / DB.STAGES_PER_CHAPTER
	if sel < 0:
		sel = cur
	var v := UI.vbox(10)
	var mc := UI.margin(v, 14)
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mc)
	var head := UI.hbox(10)
	var hv := UI.vbox(0)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_child(UI.title(L.t("Кампания"), 34))
	hv.add_child(UI.label(L.t("пройдено %d / %d этапов") % [int(G.s.stage), DB.max_stage()], 16, UI.LIGHT, true))
	head.add_child(hv)
	var ep := UI.panel(UI.BG6, 99, Color.TRANSPARENT, 0, 12)
	var eh := UI.hbox(6)
	eh.add_child(UI.icon("energy", 26))
	energy_lbl = UI.label("", 17, Color.WHITE, true)
	eh.add_child(energy_lbl)
	ep.add_child(eh)
	head.add_child(ep)
	var book := UI.button(UI.IC.book, UI.BG3, Vector2(64, 56), 22)
	book.pressed.connect(func(): Story.gallery())
	head.add_child(book)
	v.add_child(head)
	v.add_child(UI.progress(int(G.s.stage), DB.max_stage(), UI.PINK, 6))
	list = UI.vbox(8)
	v.add_child(UI.scroll(UI.margin(list, 0, 4)))
	_fill()
	tick()


func _fill() -> void:
	for c in list.get_children():
		c.queue_free()
	var stage := int(G.s.stage)
	var max_ch := mini(stage / DB.STAGES_PER_CHAPTER, DB.CHAPTERS.size() - 1)
	for ch in DB.CHAPTERS.size():
		var unlocked := ch <= max_ch
		list.add_child(_chapter_panel(ch, unlocked))
		if ch == open_ch and unlocked:
			for i in DB.STAGES_PER_CHAPTER:
				var s := ch * DB.STAGES_PER_CHAPTER + i
				list.add_child(_stage_panel(s, s <= stage))
				if s == sel and s <= stage:
					list.add_child(_details(s))
	if stage >= DB.max_stage():
		list.add_child(UI.wrap_label(L.t("ТЫ ПРОШЁЛ ВСЮ КАМПАНИЮ! Ты - 727. Новые главы выйдут вместе с lazer."), 22, UI.YELLOW, HORIZONTAL_ALIGNMENT_CENTER))


## Панель главы как карточка битмапсета: обложка-портрет босса + название.
func _chapter_panel(ch: int, unlocked: bool) -> Control:
	var b := Button.new()
	b.custom_minimum_size.y = 96
	var open := ch == open_ch and unlocked
	var col := UI.PINK if open else UI.BG3
	for st in ["normal", "hover", "pressed", "focus"]:
		var s := UI.sb(UI.BG4 if st != "hover" else UI.BG3, 10, col, 3 if open else 0, 0)
		b.add_theme_stylebox_override(st, s)
	var h := UI.hbox(14)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -14
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var boss: String = DB.CHAPTER_BOSSES[ch]
	var card: Control = UI.hero_card(boss, 1, 1, Vector2(70, 76))
	card.show_name = false
	card.show_level = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(card)
	h.add_child(cc)
	var tv := UI.vbox(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: String = L.t(DB.CHAPTERS[ch])
	tv.add_child(UI.label(t.substr(t.find(".") + 2), 22, Color.WHITE if unlocked else UI.DIM, true))
	tv.add_child(UI.label(L.t("Глава %d  ·  босс: %s") % [ch + 1, DB.hero(boss).name], 15, UI.LIGHT if unlocked else UI.DIM))
	var dots := UI.hbox(3)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in DB.STAGES_PER_CHAPTER:
		var s := ch * DB.STAGES_PER_CHAPTER + i
		dots.add_child(UI.icon_label(UI.IC.circle, 11, DB.star_color(stage_sr(s)) if unlocked else UI.BG2))
	tv.add_child(dots)
	h.add_child(tv)
	h.add_child(UI.icon_label(UI.IC.lock if not unlocked else (UI.IC.up if open else UI.IC.right), 20, UI.LIGHT))
	b.add_child(h)
	b.pressed.connect(func():
		if not unlocked:
			UI.toast(L.t("Сначала пройди предыдущую главу"), UI.RED, UI.IC.lock)
			return
		Sfx.play("click")
		open_ch = -2 if open else ch
		_fill())
	return b


## Этап как панель сложности в карусели.
func _stage_panel(s: int, unlocked: bool) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 64)
	var sr := stage_sr(s)
	var sc := DB.star_color(sr)
	var is_sel := s == sel
	var boss := s % DB.STAGES_PER_CHAPTER == DB.STAGES_PER_CHAPTER - 1
	for st in ["normal", "hover", "pressed", "focus"]:
		var stb := UI.sb(UI.BG3 if is_sel else (UI.BG5 if st != "hover" else UI.BG4), 8, Color.TRANSPARENT, 0, 0)
		stb.skew = Vector2(UI.SHEAR * 0.5, 0)
		stb.border_color = sc if unlocked else UI.BG2
		stb.border_width_left = 6
		stb.expand_margin_left = 0
		b.add_theme_stylebox_override(st, stb)
	var h := UI.hbox(12)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 40
	h.offset_right = -16
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UI.icon_label(UI.IC.skull if boss else UI.IC.dot, 22, sc if unlocked else UI.DIM))
	var nl := UI.label((L.t("БОСС ") if boss else L.t("Этап ")) + DB.stage_name(s), 19, Color.WHITE if unlocked else UI.DIM, true)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nl)
	h.add_child(UI.star_chip(sr, 15))
	var g: String = G.s.grades.get(str(s), "")
	if g != "":
		var gl := UI.label(g, 26, UI.GRADE[g], false, HORIZONTAL_ALIGNMENT_CENTER)
		gl.add_theme_font_override("font", UI.font_italic)
		gl.custom_minimum_size.x = 44
		h.add_child(gl)
	elif not unlocked:
		h.add_child(UI.icon_label(UI.IC.lock, 18, UI.DIM))
	b.add_child(h)
	b.pressed.connect(func():
		if not unlocked:
			UI.toast(L.t("Этап закрыт. Пройди предыдущий."), UI.RED, UI.IC.lock)
			return
		Sfx.play("click")
		sel = s
		_fill())
	return b


func _details(s: int) -> Control:
	var enemies := DB.stage_enemies(s)
	var ep := 0
	for e in enemies:
		ep += G.stats(e.id, e.lvl, e.stars, e.get("boss", false)).power
	var p := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
	var v := UI.vbox(12)
	var er := UI.hbox(6)
	er.alignment = BoxContainer.ALIGNMENT_CENTER
	for e in enemies:
		var c: Control = UI.hero_card(e.id, e.lvl, e.stars, Vector2(118, 150))
		if e.get("boss", false):
			c.badge = "BOSS"
		er.add_child(c)
	v.add_child(er)
	var my := G.team_power()
	var sr := UI.hbox(24)
	sr.alignment = BoxContainer.ALIGNMENT_CENTER
	sr.add_child(UI.stat(L.t("ВРАГИ"), UI.fmt_sep(ep), UI.RED))
	sr.add_child(UI.stat(L.t("ТВОЙ ОТРЯД"), UI.fmt_sep(my), Color("88da20") if my >= ep else UI.ORANGE))
	var cleared := s < int(G.s.stage)
	var rew := G.stage_reward(s)
	if cleared:
		rew = {"pp": rew.pp / 2, "hc": rew.hc / 2}
	var rv := UI.vbox(0)
	rv.add_child(UI.label(L.t("НАГРАДА") + (L.t(" (повтор)") if cleared else ""), 15, UI.LIGHT))
	rv.add_child(UI.res_row(rew, 18, 24))
	sr.add_child(rv)
	v.add_child(sr)
	var row := UI.hbox(10)
	var team := UI.button(UI.IC.users, UI.BG2, Vector2(90, 80), 26)
	team.pressed.connect(func(): P.formation(Callable(), ep))
	row.add_child(team)
	var go := UI.button(UI.IC.play + L.t("  ИГРАТЬ   −%d %s") % [G.STAGE_COST, UI.IC.bolt], UI.PINK, Vector2(0, 80), 26)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func(): _fight(s, enemies, ep))
	row.add_child(go)
	v.add_child(row)
	p.add_child(v)
	return p


func tick() -> void:
	if energy_lbl:
		var e := int(G.s.energy)
		energy_lbl.text = "%d/%d" % [e, G.ENERGY_MAX] + ("" if e >= G.ENERGY_MAX else L.t("  +1 через %ds") % G.energy_next_sec())


func _fight(stage: int, enemies: Array, ep: int) -> void:
	G.update_energy()
	if int(G.s.energy) < G.STAGE_COST and not G.dev_mode:
		Sfx.play("error")
		UI.main.ads.offer_ad(L.t("+30 энергии (батарейка планшета села)"), func():
			G.add({"energy": 30})
			UI.reward_popup({"energy": 30}))
		return
	var on_end := func(win: bool, info: Dictionary):
		if not win:
			G.add({"energy": G.STAGE_COST / 2})
			return {}
		var old: String = G.s.grades.get(str(stage), "")
		var g: String = info.grade
		if old == "" or GRADE_ORDER.find(g) > GRADE_ORDER.find(old):
			G.s.grades[str(stage)] = g
		var rew := G.stage_reward(stage)
		if int(G.s.stage) == stage:
			G.s.stage = stage + 1
			sel = stage + 1
		else:
			rew = {"pp": rew.pp / 2, "hc": rew.hc / 2}
		G.add(rew)
		var drop := G.gear_drop(stage, stage % DB.STAGES_PER_CHAPTER == DB.STAGES_PER_CHAPTER - 1)
		if drop != "":
			UI.toast(L.t("Выпал девайс: ") + G.gear_info(drop).name, G.GEAR_TIER_COLORS[int(G.gear_info(drop).t)], UI.IC.keyboard)
		if int(G.s.stage) >= DB.STAGES_PER_CHAPTER:
			G.medal("chapter1")
		if stage % DB.STAGES_PER_CHAPTER == DB.STAGES_PER_CHAPTER - 1 and int(G.s.stage) == stage + 1:
			if stage + 1 < DB.max_stage():
				UI.toast(L.t("ГЛАВА ПРОЙДЕНА! Открыта: ") + DB.chapter_title(stage + 1), UI.YELLOW, UI.IC.trophy)
			Story.once("ch%d_end" % (stage / DB.STAGES_PER_CHAPTER + 1), Callable(), true)
		return rew
	var go_battle := func():
		if not G.pay({"energy": G.STAGE_COST}):
			return
		var title := DB.chapter_title(stage) + "  [" + DB.stage_name(stage) + "]"
		UI.main.start_battle({"mode": "campaign", "title": title, "sr": stage_sr(stage), "enemies": enemies, "on_end": on_end})
	# сюжет: начало главы, потом катсцена перед боссом (только в первый раз)
	var ch := stage / DB.STAGES_PER_CHAPTER + 1
	var boss := stage % DB.STAGES_PER_CHAPTER == DB.STAGES_PER_CHAPTER - 1
	Story.once("ch%d_start" % ch, func():
		Story.once("ch%d_boss" % ch if boss else "", func(): P.formation(go_battle, ep)))
