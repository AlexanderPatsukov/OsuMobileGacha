extends Control
## Карточка героя в стиле osu!lazer: скруглённый портрет, плашка star rating, мод-иконка фракции.

var hero_id := ""
var lvl := 1
var stars := 1
var show_name := true
var show_level := true
var dim := false
var selected := false
var badge := ""  # например "NEW" или "x3"
var _t := 0.0
var _art: Control
var _fg: Control
var _border: Control
var _h: Dictionary
var _anim := false
# стили кешируются: _draw не должен создавать объекты каждый кадр
var _st_pill := StyleBoxFlat.new()
var _st_mod := StyleBoxFlat.new()
var _st_badge := StyleBoxFlat.new()
var _st_border := StyleBoxFlat.new()
var _st_sel := StyleBoxFlat.new()
var _st_dim := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_h = DB.hero(hero_id)
	_art = Control.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)
	_fg = Control.new()
	_fg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fg.draw.connect(_draw_fg)
	add_child(_fg)
	_init_styles()
	# переливающаяся рамка EXPERT/727 - отдельный слой, чтобы каждый кадр перерисовывать только её
	_anim = not _h.is_empty() and _h.r >= 4 and not dim
	if _anim:
		_border = Control.new()
		_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_border.draw.connect(_draw_border)
		add_child(_border)
	set_process(_anim)
	resized.connect(func():
		_init_styles()
		_art.queue_redraw()
		_fg.queue_redraw())


func _init_styles() -> void:
	var rad := _radius()
	_st_pill.set_corner_radius_all(99)
	_st_mod.skew = Vector2(UI.SHEAR, 0)
	_st_badge.bg_color = UI.PINK
	_st_badge.set_corner_radius_all(99)
	for st in [_st_border, _st_sel]:
		st.draw_center = false
		st.set_corner_radius_all(rad)
		st.anti_aliasing = true
	_st_sel.border_color = Color("88da20")
	_st_sel.set_border_width_all(4)
	_st_dim.bg_color = Color(UI.BG6.r, UI.BG6.g, UI.BG6.b, 0.7)
	_st_dim.set_corner_radius_all(rad)
	if not _h.is_empty():
		_st_border.border_color = DB.rarity_color(_h.r)
		_st_border.set_border_width_all(3 if _h.r >= 4 else 2)


func _radius() -> int:
	return int(clampf(size.x * 0.07, 5, 14))


func _process(delta: float) -> void:
	_t += delta
	# невидимые и прокрученные за край карточки не перерисовываем
	if not is_visible_in_tree() or not get_global_rect().intersects(get_viewport_rect()):
		return
	_border.queue_redraw()


func _draw() -> void:
	if _fg:
		_fg.queue_redraw()


## Скруглённый прямоугольник как выпуклый полигон - им же "обрезаем" портрет без clip_children.
static func rrect(s: Vector2, r: float, seg := 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := [Vector2(s.x - r, r), Vector2(s.x - r, s.y - r), Vector2(r, s.y - r), Vector2(r, r)]
	for k in 4:
		for i in seg + 1:
			var a := -PI / 2 + PI / 2 * k + PI / 2 * i / seg
			pts.append(cs[k] + Vector2(cos(a), sin(a)) * r)
	return pts


func _clip(poly: PackedVector2Array, shape: PackedVector2Array) -> Array:
	return Geometry2D.intersect_polygons(poly, shape)


func _draw_art() -> void:
	if _h.is_empty():
		return
	var s := size
	if s.x < 2 or s.y < 2:
		return
	var rc: Color = DB.rarity_color(_h.r)
	var fc: Color = DB.faction_color(_h.f)
	var base := UI.hsl(rc.h * 360.0, 0.35, 0.16)
	var shape := rrect(s, _radius())
	_art.draw_colored_polygon(shape, base)
	var tex: Texture2D = UI.portrait(hero_id)
	if tex:
		var ts2 := tex.get_size()
		var k := maxf(s.x / ts2.x, s.y / ts2.y)
		var src_size := s / k
		var src := Rect2(Vector2((ts2.x - src_size.x) / 2, 0 if ts2.y > ts2.x * 1.1 else (ts2.y - src_size.y) / 2), src_size)
		var uvs := PackedVector2Array()
		for p in shape:
			uvs.append((src.position + p / s * src.size) / ts2)
		_art.draw_polygon(shape, PackedColorArray([Color.WHITE]), uvs, tex)
	else:
		# статичные треугольники-фактура (у героев с портретом их всё равно не видно)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(hero_id)
		for i in 7:
			var ts := rng.randf_range(0.25, 0.7) * s.x
			var p := Vector2(rng.randf() * s.x, rng.randf() * s.y)
			var col := base.lightened(rng.randf_range(0.03, 0.12))
			for part in _clip(PackedVector2Array([p + Vector2(0, -ts * 0.57), p + Vector2(ts * 0.5, ts * 0.29), p + Vector2(-ts * 0.5, ts * 0.29)]), shape):
				_art.draw_colored_polygon(part, col)
		if _h.has("icon"):
			# моб/босс: мод-иконка
			var c := s * Vector2(0.5, 0.42)
			var r := s.x * 0.36
			for i in 3:
				_art.draw_circle(c, r * (1.25 - i * 0.18), Color(fc.r, fc.g, fc.b, 0.08 + i * 0.05))
			_art.draw_arc(c, r, 0, TAU, 48, fc, maxf(2.0, s.x * 0.02), true)
			var ic: String = _h.icon
			var fs := int(r * 1.1)
			var w := UI.font_icon.get_string_size(ic, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_art.draw_string(UI.font_icon, c + Vector2(-w / 2, fs * 0.36), ic, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	# затемнение снизу под ник: полосы с вершинным градиентом (≈ квадратичная кривая)
	if show_name:
		var gh := s.y * 0.42
		var y0 := s.y - gh
		var bands := 4
		for i in bands:
			var ya := y0 + gh * i / bands
			var yb := y0 + gh * (i + 1) / bands
			for part in _clip(PackedVector2Array([Vector2(-1, ya), Vector2(s.x + 1, ya), Vector2(s.x + 1, yb), Vector2(-1, yb)]), shape):
				var cols := PackedColorArray()
				for v in part:
					var t := clampf((v.y - y0) / gh, 0.0, 1.0)
					cols.append(Color(UI.BG6.r, UI.BG6.g, UI.BG6.b, 0.92 * t * t))
				_art.draw_polygon(part, cols)


func _draw_border() -> void:
	var rc: Color = DB.rarity_color(_h.r)
	_st_border.border_color = UI.rainbow(_t * 0.4) if _h.r == 5 else rc.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 4.0))
	_border.draw_style_box(_st_border, Rect2(Vector2.ZERO, size))


func _draw_fg() -> void:
	if _h.is_empty():
		return
	var s := size
	var rc: Color = DB.rarity_color(_h.r)
	var small := s.x < 120
	# имя + уровень + звёзды
	if show_name:
		var fs := int(clampf(s.x / 8.0, 11, 24))
		var nm: String = _h.name
		var f: Font = UI.font_heavy
		var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > s.x - 12:
			fs = maxi(9, int(fs * (s.x - 12) / w))
		var ny: float = s.y - (fs * 0.9 + 8 if show_level and not small else 8)
		_fg.draw_string(f, Vector2(8, ny), nm, HORIZONTAL_ALIGNMENT_LEFT, s.x - 12, fs, Color.WHITE)
		if show_level and not small:
			var lfs := int(clampf(s.x / 11.0, 10, 17))
			_fg.draw_string(UI.font_bold, Vector2(8, s.y - 8), "Lv.%d" % lvl, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs, UI.LIGHT)
			var sr := clampf(s.x / 30.0, 3.5, 7)
			for i in stars:
				var c := Vector2(s.x - 10 - sr - i * sr * 2.3, s.y - 8 - lfs * 0.36)
				_fg.draw_colored_polygon(preload("res://scripts/icon.gd").star_points(c, sr, sr * 0.45), UI.YELLOW)
	var tiny := s.x < 80
	# плашка star rating
	var sr_v := DB.star_rating(hero_id)
	var pfs := int(clampf(s.x / 10.5, 10, 18))
	var ptxt := UI.IC.star + " %.2f" % sr_v
	var pw := UI.font_heavy.get_string_size(ptxt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs).x + pfs * 0.9
	var pr := Rect2(Vector2(6, 6), Vector2(pw, pfs + 6))
	_st_pill.bg_color = DB.star_color(sr_v)
	if not tiny:
		_fg.draw_style_box(_st_pill, pr)
		_fg.draw_string(UI.font_heavy, pr.position + Vector2(pfs * 0.45, pfs + 1), ptxt, HORIZONTAL_ALIGNMENT_LEFT, -1, pfs, Color("ffd966") if sr_v >= 6.5 else Color(0, 0, 0, 0.8))
	# мод-иконка фракции
	var fac: Dictionary = DB.FACTIONS[_h.f]
	var mfs := int(clampf(s.x / 11.5, 9, 16))
	var mt: String = fac.letter
	var mw := UI.font_heavy.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, mfs).x + mfs
	var mr := Rect2(Vector2(s.x - mw - 6, 6), Vector2(mw, mfs + 8))
	_st_mod.bg_color = fac.color
	_st_mod.set_corner_radius_all(int(mfs * 0.45))
	if not tiny:
		_fg.draw_style_box(_st_mod, mr)
		_fg.draw_string(UI.font_heavy, mr.position + Vector2(mfs * 0.5, mfs + 2), mt, HORIZONTAL_ALIGNMENT_LEFT, -1, mfs, UI.BG5)
	# бейдж
	if badge != "":
		var bfs := int(clampf(s.x / 11.0, 10, 17))
		var bw := UI.font_heavy.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs).x + bfs
		var br := Rect2(Vector2(s.x - bw - 6, mr.end.y + 5), Vector2(bw, bfs + 6))
		_fg.draw_style_box(_st_badge, br)
		_fg.draw_string(UI.font_heavy, br.position + Vector2(bfs * 0.5, bfs + 1), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs, Color.WHITE)
	# рамка (у анимированных - в отдельном слое _border)
	if not _anim:
		_st_border.border_color = DB.rarity_color(_h.r)
		_fg.draw_style_box(_st_border, Rect2(Vector2.ZERO, s))
	if selected:
		_fg.draw_style_box(_st_sel, Rect2(Vector2.ZERO, s).grow(-1))
		var cfs := int(clampf(s.x / 6.0, 14, 30))
		var cc := s * Vector2(0.5, 0.45)
		_fg.draw_circle(cc, cfs * 0.85, Color("88da20"))
		var cw := UI.font_icon.get_string_size(UI.IC.check, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x
		_fg.draw_string(UI.font_icon, cc + Vector2(-cw / 2, cfs * 0.36), UI.IC.check, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, UI.BG5)
	if dim:
		_fg.draw_style_box(_st_dim, Rect2(Vector2.ZERO, s))
		var lfs2 := int(clampf(s.x / 6.0, 14, 30))
		var lw := UI.font_icon.get_string_size(UI.IC.lock, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs2).x
		_fg.draw_string(UI.font_icon, s * Vector2(0.5, 0.45) + Vector2(-lw / 2, lfs2 * 0.36), UI.IC.lock, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs2, UI.LIGHT)
