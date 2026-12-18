extends Control
## Анимация призыва: кружки, вспышки, для UR/727 - полный WYSI-экран.

const Ring = preload("res://scripts/fx_ring.gd")

var results: Array = []
var idx := 0
var stage := Control.new()
var skip_all := false
var _busy := false
var _rays_t := 0.0
var _rays_col := Color.WHITE
var _rays_on := false
var tap_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var bg := ColorRect.new()
	bg.color = UI.BG6
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(UI.triangles(UI.BG6.lightened(0.02), 0.8))
	var rays := Control.new()
	rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		if not _rays_on:
			return
		var c := rays.size / 2
		for i in 16:
			var a := _rays_t * 0.6 + i * TAU / 16.0
			var pts := PackedVector2Array([c, c + Vector2(cos(a - 0.08), sin(a - 0.08)) * 1400, c + Vector2(cos(a + 0.08), sin(a + 0.08)) * 1400])
			rays.draw_colored_polygon(pts, Color(_rays_col.r, _rays_col.g, _rays_col.b, 0.13)))
	add_child(rays)
	set_meta("rays", rays)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	tap_lbl = UI.label("", 26, Color(1, 1, 1, 0.7), true, HORIZONTAL_ALIGNMENT_CENTER)
	add_child(tap_lbl)
	var skip := UI.button("SKIP  " + UI.IC.ffwd, UI.BG2, Vector2(170, 56), 18)
	skip.pressed.connect(func():
		skip_all = true
		if not _busy:
			_summary())
	add_child(skip)
	var layout := func():
		var sz := size if size.x > 0 else get_viewport_rect().size
		skip.position = Vector2(sz.x - 210, 20)
		tap_lbl.size = Vector2(sz.x, 40)
		tap_lbl.position = Vector2(0, sz.y - 90)
	resized.connect(layout)
	layout.call()
	_next()


func _process(delta: float) -> void:
	_rays_t += delta
	(get_meta("rays") as Control).queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not _busy:
		_next()


func _clear_stage() -> void:
	for c in stage.get_children():
		c.queue_free()


func _next() -> void:
	if skip_all or idx >= results.size():
		_summary()
		return
	_busy = true
	_clear_stage()
	var r: Dictionary = results[idx]
	idx += 1
	var vs := size if size.x > 0 else get_viewport_rect().size
	var c := vs / 2
	var col: Color = DB.rarity_color(r.r)
	tap_lbl.text = "%d / %d" % [idx, results.size()]
	# кружок с approach circle
	var circ := Control.new()
	circ.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(circ)
	var st := {"k": 1.0}
	circ.draw.connect(func():
		var rr := 90.0
		var tint := Color.WHITE if r.r < 3 else col
		circ.draw_arc(c, rr * (1.0 + 2.5 * st.k), 0, TAU, 64, tint, 6.0, true)
		circ.draw_circle(c, rr, UI.PINK)
		circ.draw_arc(c, rr, 0, TAU, 64, Color.WHITE, 8.0, true)
		var f: Font = UI.font_heavy
		var w := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 80).x
		circ.draw_string(f, c + Vector2(-w / 2, 28), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Color.WHITE))
	var tw := circ.create_tween()
	var setk := func(k: float):
		st.k = k
		circ.queue_redraw()
	tw.tween_method(setk, 1.0, 0.0, 0.7 if r.r < 4 else 1.4)
	await tw.finished
	Sfx.play("hit")
	circ.queue_free()
	_rays_col = col
	_rays_on = r.r >= 3
	var ring: Control = Ring.new()
	ring.position = c
	ring.col = col
	ring.r0 = 90
	ring.r1 = 400
	ring.speed = 1.5
	stage.add_child(ring)
	var flash := ColorRect.new()
	flash.color = col if r.r >= 3 else Color.WHITE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(flash)
	var ftw := flash.create_tween()
	ftw.tween_property(flash, "modulate:a", 0.0, 0.6 if r.r >= 4 else 0.3)
	if r.r >= 4:
		Sfx.play("legend")
		var big := UI.title("WYSI" if r.r == 5 else "EXPERT!", 130, col if r.r < 5 else Color("ffd966"), HORIZONTAL_ALIGNMENT_CENTER)
		big.size = Vector2(vs.x, 180)
		big.position = Vector2(0, vs.y * 0.12)
		big.pivot_offset = big.size / 2
		big.scale = Vector2(3, 3)
		stage.add_child(big)
		var btw := big.create_tween()
		btw.tween_property(big, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if r.r == 5:
			var rb := big.create_tween().set_loops()
			for i in 6:
				rb.tween_property(big, "modulate", Color.from_hsv(i / 6.0, 0.6, 1.0), 0.15)
		UI.shake(stage, 30, 0.6)
	elif r.r == 3:
		Sfx.play("gacha", 1.2)
	else:
		Sfx.play("gacha")
	# карта
	var card: Control = UI.hero_card(r.id, 1, 1, Vector2(340, 440))
	card.position = c - Vector2(170, 200)
	card.pivot_offset = Vector2(170, 220)
	card.scale = Vector2(0.1, 0.1)
	if r.new:
		card.badge = "NEW!"
	stage.add_child(card)
	var ctw := card.create_tween()
	ctw.tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var h := DB.hero(r.id)
	var nl := UI.title(h.name, 46, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	nl.size = Vector2(vs.x, 60)
	nl.position = Vector2(0, c.y + 250)
	stage.add_child(nl)
	var tl := UI.label("%s  ★%.2f  ·  %s" % [DB.RARITY_NAMES[h.r], DB.star_rating(r.id), h.title], 22, DB.star_color(DB.star_rating(r.id)) if h.r < 5 else Color("ffd966"), true, HORIZONTAL_ALIGNMENT_CENTER)
	tl.size = Vector2(vs.x, 40)
	tl.position = Vector2(0, c.y + 322)
	stage.add_child(tl)
	var ql := UI.label("\"%s\"" % h.quote if r.new else L.t("Дубликат → +1 копия для звезды"), 22, UI.PINK if r.new else UI.CYAN, false, HORIZONTAL_ALIGNMENT_CENTER)
	ql.size = Vector2(vs.x, 36)
	ql.position = Vector2(0, c.y + 368)
	stage.add_child(ql)
	if r.r >= 4:
		UI.main._bot_chat(L.t("ОГО %s выбил %s %s!!!") % [G.s.name, DB.RARITY_NAMES[r.r], h.name])
	await get_tree().create_timer(0.35).timeout
	_busy = false
	tap_lbl.text = L.t("%d / %d - тапни дальше") % [idx, results.size()]


func _summary() -> void:
	_busy = true
	_clear_stage()
	_rays_on = false
	tap_lbl.text = ""
	var vs := size if size.x > 0 else get_viewport_rect().size
	var v := UI.vbox(16)
	v.size = Vector2(vs.x, vs.y)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_child(v)
	v.add_child(UI.title(L.t("Результат призыва"), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = mini(5, results.size())
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var best := 0
	for i in results.size():
		var r: Dictionary = results[i]
		best = maxi(best, r.r)
		var card: Control = UI.hero_card(r.id, 1, 1, Vector2(126, 162))
		card.show_level = false
		if r.new:
			card.badge = "NEW"
		card.scale = Vector2.ZERO
		card.pivot_offset = Vector2(64, 82)
		grid.add_child(card)
		var tw := card.create_tween()
		tw.tween_interval(i * 0.05)
		tw.tween_property(card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	v.add_child(gc)
	var comment: String = [L.t("Ну... бывает."), L.t("Неплохо!"), L.t("Норм ролл."), L.t("INSANE! Красавчик!"), L.t("EXPERT!!! Скрин в чат!"), "727!!! WHEN YOU SEE IT!!!"][best]
	v.add_child(UI.title(comment, 30, DB.rarity_color(best) if best < 5 else Color("ffd966"), HORIZONTAL_ALIGNMENT_CENTER))
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var ok := UI.button(UI.IC.check + L.t("  ГОТОВО"), UI.PINK, Vector2(260, 76), 24)
	ok.pressed.connect(func():
		UI.main.refresh_screen()
		queue_free())
	row.add_child(ok)
	v.add_child(row)
	Sfx.play("win")
