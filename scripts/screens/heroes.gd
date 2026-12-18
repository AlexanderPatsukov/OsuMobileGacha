extends Control
## Экран героев: отряд, табы фракций, сетка, коллекция.

const P = preload("res://scripts/popups.gd")
const Gear = preload("res://scripts/gear.gd")
const FILTERS := [["all", "ВСЕ"], ["aim", "AIM"], ["spd", "SPD"], ["tec", "TEC"], ["leg", "LEG"]]

var filter_i := 0
var grid: GridContainer
var tabs_holder: Control
var count_lbl: Label
var _gen := 0


func _ready() -> void:
	var v := UI.vbox(12)
	var mc := UI.margin(v, 14)
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mc)

	var head := UI.hbox(10)
	var hv := UI.vbox(0)
	hv.add_child(UI.title(L.t("Коллекция"), 34))
	count_lbl = UI.label("", 16, UI.LIGHT, true)
	hv.add_child(count_lbl)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	var team_b := UI.button(UI.IC.users + L.t("  ОТРЯД"), UI.PINK, Vector2(180, 56), 20)
	team_b.pressed.connect(func(): P.formation())
	head.add_child(team_b)
	var gear_b := UI.button(UI.IC.keyboard, Color("e08a00"), Vector2(72, 56), 22)
	gear_b.pressed.connect(func(): Gear.devices())
	head.add_child(gear_b)
	v.add_child(head)

	# текущий отряд
	var tp := UI.panel(UI.BG6, 10, Color.TRANSPARENT, 0, 10)
	var th := UI.hbox(8)
	th.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		if i < G.s.team.size() and G.s.heroes.has(G.s.team[i]):
			var id: String = G.s.team[i]
			var o: Dictionary = G.s.heroes[id]
			var c: Control = UI.hero_card(id, o.lvl, o.stars, Vector2(116, 148))
			UI.on_tap(c, func(): P.hero_detail(id))
			th.add_child(c)
		else:
			var e := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 0)
			e.custom_minimum_size = Vector2(116, 148)
			e.add_child(UI.icon_label(UI.IC.plus, 28, UI.BG1))
			th.add_child(e)
	tp.add_child(th)
	v.add_child(tp)

	tabs_holder = Control.new()
	tabs_holder.custom_minimum_size.y = 44
	v.add_child(tabs_holder)

	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(UI.scroll(UI.margin(grid, 0, 4)))
	_fill()


func _fill() -> void:
	for c in tabs_holder.get_children():
		c.queue_free()
	var names := []
	for f in FILTERS:
		names.append(f[1])
	tabs_holder.add_child(UI.tabs(names, filter_i, func(i):
		filter_i = i
		_fill()))
	for c in grid.get_children():
		c.queue_free()
	var filter: String = FILTERS[filter_i][0]
	var owned := G.sorted_heroes()
	var all := DB.all_summonable()
	count_lbl.text = L.t("%d / %d героев выбито") % [owned.size(), all.size()]
	# карточки добавляем порциями по кадрам: 120 штук за один кадр давали заметный фриз
	var items: Array = []
	for id in owned:
		if filter == "all" or DB.hero(id).f == filter:
			items.append([id, true])
	# коллекция: кого ещё нет (сортируем по star rating, как карты)
	var missing := all.filter(func(x): return not G.s.heroes.has(x))
	missing.sort_custom(func(a, b): return DB.star_rating(a) > DB.star_rating(b))
	for id in missing:
		if filter == "all" or DB.hero(id).f == filter:
			items.append([id, false])
	_gen += 1
	_add_cards(items, _gen)


func _add_cards(items: Array, gen: int) -> void:
	var i := 0
	var chunk := 16
	while i < items.size():
		for k in chunk:
			if i >= items.size():
				break
			grid.add_child(_make_card(items[i][0], items[i][1]))
			i += 1
		chunk = 12
		await get_tree().process_frame
		if gen != _gen or not is_inside_tree():
			return


func _make_card(id: String, owned: bool) -> Control:
	var h := DB.hero(id)
	if owned:
		var o: Dictionary = G.s.heroes[id]
		var c: Control = UI.hero_card(id, o.lvl, o.stars, Vector2(160, 206))
		if int(o.copies) >= int(o.stars) and int(o.stars) < G.MAX_STARS:
			c.badge = UI.IC.up + " ★"
		elif G.s.team.has(id):
			c.badge = UI.IC.check
		UI.on_tap(c, func(): P.hero_detail(id))
		return c
	var c: Control = UI.hero_card(id, 1, 1, Vector2(160, 206))
	c.dim = true
	c.show_level = false
	UI.on_tap(c, func(): UI.toast(L.t("%s [%s ★%.2f] - ещё не выбит. Иди в призыв!") % [h.name, DB.RARITY_NAMES[h.r], DB.star_rating(id)], DB.rarity_color(h.r), UI.IC.lock))
	return c
