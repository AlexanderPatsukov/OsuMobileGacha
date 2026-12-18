extends Control
## Визуальная новелла в стиле osu!lazer: карточки персонажей слева/справа,
## скошенная плашка с ником, текст печатается по буквам. Тап - дальше.
## Сцены - в story_data.gd, просмотренные хранятся в G.s.story.
##
## Режим экскурсии ("tour": true): фон прозрачный, видно игру, окно текста над навбаром,
## а реплики могут переключать вкладки (screen:), открывать окна (open:) и подсвечивать
## элементы интерфейса (hl:nav: / hl:text: / hl:icon: / hl:rect:).

const D = preload("res://scripts/story_data.gd")
const CPS := 50.0
const DIMMED := Color(0.42, 0.42, 0.48)
const NAV_H := 100.0

## Рамка-подсветка: затемняет всё вокруг прямоугольника.
class Spot extends Control:
	var rect := Rect2()
	var on := false
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		if on:
			queue_redraw()

	func _draw() -> void:
		if not on:
			return
		var s := size
		var dim := Color(0, 0, 0, 0.55)
		var r := rect
		draw_rect(Rect2(0, 0, s.x, r.position.y), dim)
		draw_rect(Rect2(0, r.end.y, s.x, s.y - r.end.y), dim)
		draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dim)
		draw_rect(Rect2(r.end.x, r.position.y, s.x - r.end.x, r.size.y), dim)
		var a := 0.6 + 0.4 * sin(t * 7.0)
		var g := 3.0 + 3.0 * (0.5 + 0.5 * sin(t * 7.0))
		draw_rect(r.grow(g), Color(1.0, 0.4, 0.67, a), false, 4.0)
		draw_rect(r.grow(g + 6), Color(1.0, 0.4, 0.67, a * 0.3), false, 3.0)

var scene_id := ""
var on_done := Callable()
var wait_battle := false

var _sc: Dictionary
var _col := UI.PINK
var _lines: Array = []
var _i := -1
var _started := false
var _done := false
var _tour := false
var _slots := ["", ""]
var _cards: Array = [null, null]
var _speaker := -1
var _exit_side := -1
var _actors: Control
var _box: PanelContainer
var _text: Label
var _arrow: Label
var _plate: PanelContainer
var _plate_lbl: Label
var _flash: ColorRect
var _spot: Spot
var _skip: Button
var _typing: Tween
var _t := 0.0
# раскладка (у экскурсии своя)
var _card_sz := Vector2(380, 470)
var _slot_x := [200.0, 520.0]
var _card_y := 400.0
var _box_h := 290.0
var _box_bot := 26.0
# подсветка и открытые окна экскурсии
var _hl_spec := ""
var _hl_node: Control
var _hl_rect := Rect2()
var _hl_wait := 0.0
var _opened: Array = []
var _pads: Array = []
var _scroll_node: Control
var _scroll_frames := 0


# ---------------- API ----------------
static func seen(id: String) -> bool:
	return G.s.story.has(id)


## Можно ли пересмотреть сцену в разделе "Сюжет".
static func available(id: String) -> bool:
	if seen(id):
		return true
	var sc: Dictionary = D.SCENES[id]
	if sc.has("skin"):
		return G.has_pippi_skin(sc.skin)
	if sc.has("stage"):
		return int(G.s.stage) >= int(sc.stage)
	return int(G.s.tower) >= int(sc.get("floor", 0))


static func tour_running() -> bool:
	if UI.overlay == null:
		return false
	for c in UI.overlay.get_children():
		if c.has_meta("story_tour") and not c.is_queued_for_deletion():
			return true
	return false


## Показывает сцену. after_battle - подождать, пока закроется экран боя.
static func play(id: String, done := Callable(), after_battle := false) -> Control:
	if not D.SCENES.has(id):
		if done.is_valid():
			done.call()
		return null
	var n: Control = load("res://scripts/story.gd").new()
	n.scene_id = id
	n.on_done = done
	n.wait_battle = after_battle
	UI.overlay.add_child(n)
	return n


## Сцена только при первом прохождении, иначе сразу done.
## Пока идёт экскурсия, мини-обучения экранов не всплывают.
static func once(id: String, done := Callable(), after_battle := false) -> void:
	if not D.SCENES.has(id) or seen(id) or (id.begins_with("tut_") and tour_running()):
		if done.is_valid():
			done.call()
		return
	play(id, done, after_battle)


## Раздел "Сюжет": все катсцены по порядку, можно пересмотреть открытые.
static func gallery() -> void:
	var ov := UI.screen_overlay(L.t("Сюжет"), L.t("обучение, главы и Башня 727 · тапни, чтобы пересмотреть"), UI.IC.book, UI.PINK)
	var box: VBoxContainer = ov.body
	var last_group := ""
	for id in D.ORDER:
		var sc: Dictionary = D.SCENES[id]
		var group: String = L.t(sc.title).split(" · ")[0]
		if group != last_group:
			last_group = group
			var gi: String = UI.IC.rocket if id.begins_with("tower") else (UI.IC.info if id.begins_with("tut") else (UI.IC.palette if id.begins_with("pippi") else UI.IC.map))
			box.add_child(UI.section(group.to_upper(), gi, Color(sc.col)))
		var ok := available(id)
		var b := Button.new()
		b.custom_minimum_size.y = 76
		for st in ["normal", "hover", "pressed", "focus"]:
			var stb := UI.sb(UI.BG4 if st != "hover" else UI.BG3, 8, Color.TRANSPARENT, 0, 0)
			stb.skew = Vector2(UI.SHEAR * 0.5, 0)
			stb.border_color = Color(sc.col) if ok else UI.BG2
			stb.border_width_left = 6
			b.add_theme_stylebox_override(st, stb)
		var h := UI.hbox(14)
		h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 30
		h.offset_right = -18
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tv := UI.vbox(0)
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var parts: PackedStringArray = L.t(sc.title).split(" · ")
		tv.add_child(UI.label(parts[parts.size() - 1] if ok else "???", 20, Color.WHITE if ok else UI.DIM, true))
		tv.add_child(UI.label(L.t(sc.sub) if ok else L.t("ещё не открыто"), 15, UI.LIGHT if ok else UI.DIM))
		h.add_child(tv)
		if ok and not seen(id):
			h.add_child(UI.chip(L.t("НОВОЕ"), UI.PINK, 14))
		h.add_child(UI.icon_label(UI.IC.play if ok else UI.IC.lock, 22, Color(sc.col) if ok else UI.BG1))
		b.add_child(h)
		var root: Control = ov.root
		b.pressed.connect(func():
			if not ok:
				Sfx.play("error")
				UI.toast(L.t("Сначала дойди до этой сцены"), UI.RED, UI.IC.lock)
				return
			Sfx.play("click")
			# экскурсии нужен открытый интерфейс, а не оверлей "Сюжет" поверх
			if sc.get("tour", false):
				UI.close_popup(root)
			play(id))
		box.add_child(b)


# ---------------- сцена ----------------
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if wait_battle:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		_start()


func _process(delta: float) -> void:
	if not _started:
		if UI.main == null or UI.main.battle_layer.get_child_count() == 0:
			_start()
		return
	_t += delta
	if _arrow:
		var typing := _typing != null and _typing.is_running()
		_arrow.visible = not typing
		_arrow.modulate.a = 0.55 + 0.45 * sin(_t * 6.0)
		_arrow.position = Vector2(size.x - 82 + sin(_t * 6.0) * 4.0, size.y - _box_bot - 60)
	if _tour:
		_update_spot(delta)


func _start() -> void:
	_started = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("hold_medals", true)
	_sc = D.SCENES[scene_id]
	_lines = _sc.lines
	_tour = _sc.get("tour", false)
	_col = Color(_sc.get("col", "ff66aa"))
	var hue := _col.h * 360.0
	if _tour:
		# экскурсия: игра видна, Pippi маленькая слева над окном текста
		set_meta("story_tour", true)
		_box_h = 210.0
		_box_bot = NAV_H + 10.0
		_card_sz = Vector2(150, 186)
		_slot_x = [18.0 + 75.0, 720.0 - 18.0 - 75.0]
		_card_y = 1280.0 - _box_bot - _box_h - _card_sz.y - 8.0
		_spot = Spot.new()
		_spot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_spot)
	else:
		set_meta("opaque", true)
		var bg := ColorRect.new()
		bg.color = UI.hsl(hue, 0.3, 0.08)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
		var tri := UI.triangles(UI.hsl(hue, 0.4, 0.13), 1.1)
		tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tri)
		# затемнение снизу под текстом
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0, 0, 0, 0.85))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0, 0.35)
		gt.fill_to = Vector2(0, 1)
		gt.width = 4
		gt.height = 128
		var vig := TextureRect.new()
		vig.texture = gt
		vig.stretch_mode = TextureRect.STRETCH_SCALE
		vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(vig)
	_actors = Control.new()
	_actors.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_actors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_actors)
	_skip = UI.button(UI.IC.ffwd + L.t("  ПРОПУСК"), UI.BG3, Vector2(170, 58), 18)
	_skip.pressed.connect(func():
		Sfx.play("click")
		_finish(true))
	if _tour:
		_skip.position = Vector2(720 - 170 - 18, 1280 - _box_bot - _box_h - 58 - 12)
		add_child(_skip)
	else:
		# шапка: название сцены + пропуск
		var top := UI.hbox(12)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_left = 22
		top.offset_right = -18
		top.offset_top = 40
		top.offset_bottom = 150
		var tv := UI.vbox(2)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap := UI.hbox(8)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.add_child(UI.chip(UI.IC.book + L.t("  СЮЖЕТ"), _col, 15))
		tv.add_child(cap)
		var tl := UI.title(L.t(String(_sc.title)).to_upper(), 30, Color.WHITE)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(tl)
		tv.add_child(UI.label(_sc.get("sub", ""), 17, UI.hsl(hue, 0.5, 0.8)))
		top.add_child(tv)
		_skip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		top.add_child(_skip)
		add_child(top)
	# окно текста
	_box = PanelContainer.new()
	var bs := UI.sb(Color(UI.BG5, 0.96), 16, Color.TRANSPARENT, 0, 26 if _tour else 28)
	bs.border_color = _col
	bs.border_width_top = 4
	bs.content_margin_top = 30 if _tour else 34
	bs.shadow_color = Color(0, 0, 0, 0.5)
	bs.shadow_size = 18
	_box.add_theme_stylebox_override("panel", bs)
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.offset_left = 16
	_box.offset_right = -16
	_box.offset_top = -_box_h - _box_bot
	_box.offset_bottom = -_box_bot
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text = UI.wrap_label("", 26 if _tour else 29, Color.WHITE)
	_text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_text.add_theme_constant_override("line_spacing", 6)
	_box.add_child(_text)
	add_child(_box)
	_arrow = UI.icon_label(UI.IC.play, 26, _col)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_arrow)
	# плашка с ником говорящего (скошенная, как кнопки lazer)
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate_lbl = UI.label("", 26, Color.WHITE, true)
	_plate.add_child(_plate_lbl)
	add_child(_plate)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	gui_input.connect(_on_input)
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	Sfx.play("whoosh", 1.0, -6.0)
	_next()


func _on_input(e: InputEvent) -> void:
	var tap: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed) \
		or (e is InputEventScreenTouch and not e.pressed)
	if tap:
		accept_event()
		_advance()


func _unhandled_key_input(e: InputEvent) -> void:
	if _started and not _done and e.pressed and not e.echo and (e.is_action("ui_accept") or (e is InputEventKey and e.keycode in [KEY_Z, KEY_X])):
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if _done:
		return
	if _typing != null and _typing.is_running():
		_typing.kill()
		_text.visible_ratio = 1.0
		return
	_next()


func _next() -> void:
	if _exit_side >= 0:
		_remove_actor(_exit_side)
		_exit_side = -1
	_i += 1
	if _i >= _lines.size():
		_finish(false)
		return
	var ln: Array = _lines[_i]
	var who: String = ln[0]
	var txt := L.t(String(ln[1])).replace("{name}", String(G.s.name))
	var fxs: PackedStringArray = String(ln[2]).split("|") if ln.size() > 2 else PackedStringArray()
	# действия экскурсии - до показа реплики, чтобы подсветка искала уже на новом экране
	_hl_spec = ""
	_hl_node = null
	_scroll_node = null
	_remove_pads()
	for fx in fxs:
		if fx.begins_with("screen:"):
			_close_opened()
			UI.main.show_screen(fx.substr(7))
		elif fx.begins_with("open:"):
			_open(fx.substr(5))
		elif fx == "close":
			_close_opened()
		elif fx.begins_with("hl:"):
			_hl_spec = fx.substr(3)
			_hl_wait = 0.0
	var side := -1
	if who == "":
		_plate.visible = false
		_text.add_theme_font_override("font", UI.font_italic)
		_text.add_theme_color_override("font_color", UI.LIGHT)
	else:
		_text.remove_theme_font_override("font")
		_text.add_theme_color_override("font_color", Color.WHITE)
		var pc := UI.PINK
		var nm := String(G.s.name)
		if who != "you":
			var h: Dictionary = DB.hero(who)
			nm = h.get("name", who)
			pc = DB.rarity_color(int(h.get("r", 1)))
			side = _place(who)
		_show_plate(nm, pc, side)
	_highlight(side)
	_text.text = txt
	_text.visible_ratio = 0.0
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_text, "visible_ratio", 1.0, maxf(0.15, txt.length() / CPS))
	Sfx.play("pop", randf_range(1.0, 1.25), -12.0)
	for fx in fxs:
		match fx:
			"shake":
				if _box.position.y > 0:
					_box.position = Vector2(16, size.y - _box_h - _box_bot)
				UI.shake(_box, 16.0, 0.35)
				if side >= 0 and _cards[side]:
					_jolt(_cards[side].get_child(0), 22.0, 0.4)
				Sfx.play("hit")
			"flash":
				_flash.color.a = 0.85
				create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
				Sfx.play("ult", 1.0, -8.0)
			"exit":
				_exit_side = side


# ---------------- экскурсия ----------------
func _open(what: String) -> void:
	var before := UI.overlay.get_child_count()
	match what:
		"wardrobe":
			load("res://scripts/pippi.gd").wardrobe()
		"devices":
			load("res://scripts/gear.gd").devices()
		"medals":
			load("res://scripts/features.gd").medals()
	for i in range(before, UI.overlay.get_child_count()):
		var c := UI.overlay.get_child(i)
		if c != self:
			_opened.append(c)
	UI.overlay.move_child(self, -1)


func _close_opened() -> void:
	for o in _opened:
		if is_instance_valid(o) and not o.is_queued_for_deletion():
			UI.close_popup(o)
	_opened.clear()


func _update_spot(delta: float) -> void:
	if _hl_spec == "":
		_spot.on = false
		_spot.queue_redraw()
		return
	if _hl_spec.begins_with("rect:"):
		var p := _hl_spec.substr(5).split(",")
		_spot.rect = Rect2(float(p[0]), float(p[1]), float(p[2]), float(p[3]))
		_spot.on = true
		return
	if _hl_node == null or not is_instance_valid(_hl_node) or not _hl_node.is_visible_in_tree():
		_hl_node = null
		_hl_wait += delta
		# экраны строятся и выезжают - ищем, когда появятся
		if _hl_wait > 0.12:
			_hl_node = _resolve(_hl_spec)
			if _hl_node:
				_scroll_into_view(_hl_node)
		if _hl_node == null:
			_spot.on = false
			if _hl_wait > 3.0:
				_hl_spec = ""
			return
	if _scroll_node and is_instance_valid(_scroll_node):
		_scroll_frames -= 1
		if _scroll_frames <= 0:
			var sn := _scroll_node
			_scroll_node = null
			_scroll_into_view(sn, false)
	_spot.rect = _hl_node.get_global_rect().grow(4)
	_spot.on = true


func _resolve(spec: String) -> Control:
	if spec.begins_with("nav:"):
		return UI.main.nav_btns.get(spec.substr(4))
	var needle := ""
	if spec.begins_with("text:"):
		needle = L.t(spec.substr(5))
	elif spec.begins_with("icon:"):
		needle = UI.IC.get(spec.substr(5), "?")
	if needle == "":
		return null
	var roots: Array = []
	for o in _opened:
		if is_instance_valid(o):
			roots.push_front(o)
	if UI.main.screen:
		roots.append(UI.main.screen)
	roots.append(UI.main)
	for r in roots:
		var n := _find_text(r, needle)
		if n:
			return n
	return null


## Ищет видимый Label/Button с текстом; возвращает кнопку или панель вокруг него.
func _find_text(node: Node, needle: String) -> Control:
	if node == self or (node is CanvasItem and not node.visible):
		return null
	if node is Button and needle in (node as Button).text:
		return node
	if node is Label and needle in (node as Label).text:
		var c: Control = node
		var p := node.get_parent()
		for i in 5:
			if p == null or not p is Control:
				break
			if p is Button or p is PanelContainer:
				return p
			p = p.get_parent()
		return c
	for ch in node.get_children():
		var r := _find_text(ch, needle)
		if r:
			return r
	return null


## Прокручивает список так, чтобы подсвеченное не пряталось под окном текста.
## Если список короткий и докрутить нельзя - временно добавляет отступ снизу.
func _scroll_into_view(n: Control, allow_pad := true) -> void:
	var p := n.get_parent()
	while p and not p is ScrollContainer:
		p = p.get_parent()
	if p == null:
		return
	var sc := p as ScrollContainer
	var r := n.get_global_rect()
	var sr := sc.get_global_rect()
	var bottom := minf(sr.end.y, size.y - _box_bot - _box_h - _card_sz.y * 0.3)
	if r.position.y >= sr.position.y and r.end.y <= bottom:
		return
	var want := int(r.position.y - sr.position.y - 30)
	var vbar := sc.get_v_scroll_bar()
	var room := int(vbar.max_value - vbar.page - sc.scroll_vertical)
	if want > room and allow_pad and sc.get_child_count() > 0:
		var pad := Control.new()
		pad.custom_minimum_size.y = want - room + 40
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var host: Node = sc.get_child(0)
		while host and not host is BoxContainer and host.get_child_count() > 0:
			host = host.get_child(0)
		if host is BoxContainer:
			host.add_child(pad)
			_pads.append(pad)
			_scroll_node = n
			_scroll_frames = 2
			return
	sc.scroll_vertical += want


func _remove_pads() -> void:
	for pd in _pads:
		if is_instance_valid(pd):
			pd.queue_free()
	_pads.clear()


# ---------------- актёры ----------------
## Ставит персонажа в слот (свободный или того, кто сейчас молчит).
func _place(who: String) -> int:
	for k in 2:
		if _slots[k] == who:
			return k
	var side := 0
	if _slots[0] == "":
		side = 0
	elif _slots[1] == "":
		side = 1
	else:
		side = 1 - _speaker if _speaker >= 0 else 1
	_remove_actor(side)
	# держатель двигается (выезд, прыжок), а сама карточка внутри только трясётся
	var card: Control = UI.hero_card(who, 1, 1, _card_sz)
	card.show_level = false
	card.show_name = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.size = _card_sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.pivot_offset = _card_sz / 2
	c.add_child(card)
	var tx: float = _slot_x[side] - _card_sz.x / 2
	c.position = Vector2(-_card_sz.x - 40 if side == 0 else 760.0, _card_y)
	c.rotation_degrees = -3.0 if side == 0 else 3.0
	_actors.add_child(c)
	c.create_tween().tween_property(c, "position:x", tx, 0.4).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_slots[side] = who
	_cards[side] = c
	Sfx.play("whoosh", 1.3, -10.0)
	return side


func _remove_actor(side: int) -> void:
	var c: Control = _cards[side]
	if c == null or not is_instance_valid(c):
		_cards[side] = null
		_slots[side] = ""
		return
	_cards[side] = null
	_slots[side] = ""
	if _speaker == side:
		_speaker = -1
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position:x", -_card_sz.x - 40 if side == 0 else 760.0, 0.35).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
	tw.tween_property(c, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(c.queue_free)


## Тряска относительно нуля (UI.shake запоминает текущую позицию, а она может быть посреди анимации).
func _jolt(node: Control, strength: float, dur: float) -> void:
	var tw := node.create_tween()
	for i in 8:
		var k := 1.0 - i / 8.0
		tw.tween_property(node, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, dur / 8)
	tw.tween_property(node, "position", Vector2.ZERO, 0.03)


func _highlight(side: int) -> void:
	var changed := side != _speaker
	_speaker = side
	for k in 2:
		var c: Control = _cards[k]
		if c == null or not is_instance_valid(c):
			continue
		var on := k == side
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "modulate", Color.WHITE if on else DIMMED, 0.2)
		tw.tween_property(c, "scale", Vector2.ONE if on else Vector2(0.9, 0.9), 0.25).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		if on:
			_actors.move_child(c, -1)
			if changed:
				var hop := c.create_tween()
				hop.tween_property(c, "position:y", _card_y - 18, 0.1).set_ease(Tween.EASE_OUT)
				hop.tween_property(c, "position:y", _card_y, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _show_plate(nm: String, col: Color, side: int) -> void:
	_plate.visible = true
	var st := UI.sb(col, 8, Color.TRANSPARENT, 0, 0)
	st.skew = Vector2(UI.SHEAR, 0)
	st.content_margin_left = 30
	st.content_margin_right = 30
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	_plate.add_theme_stylebox_override("panel", st)
	_plate_lbl.text = nm
	_plate_lbl.add_theme_color_override("font_color", UI.BG6 if UI.is_light(col) else Color.WHITE)
	_plate.reset_size()
	var vw := size.x if size.x > 0 else 720.0
	var vh := size.y if size.y > 0 else 1280.0
	var w := _plate.get_combined_minimum_size().x
	var y := vh - _box_h - _box_bot - 30
	var x := 44.0 if side != 1 else vw - w - 44.0
	if _tour and side == 0:
		x = 18.0 + _card_sz.x + 16.0
	_plate.position = Vector2(x + (-30 if side != 1 else 30), y)
	_plate.modulate.a = 0
	var tw := _plate.create_tween().set_parallel()
	tw.tween_property(_plate, "position:x", x, 0.2).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_property(_plate, "modulate:a", 1.0, 0.15)


func _finish(skipped: bool) -> void:
	if _done:
		return
	_done = true
	G.s.story[scene_id] = true
	G.save()
	if skipped:
		G.medal("story_skip")
	_remove_pads()
	_close_opened()
	if _tour and _sc.has("end_screen") and UI.main.current != _sc.end_screen:
		UI.main.show_screen(_sc.end_screen)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_meta("story_tour"):
		remove_meta("story_tour")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		var cb := on_done
		queue_free()
		if cb.is_valid():
			cb.call())
