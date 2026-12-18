extends Node
## UI-фреймворк в стиле osu!lazer: палитра, шрифты Exo 2 + FontAwesome, скошенные кнопки,
## диалоги, уведомления, полноэкранные оверлеи.

const IconScript = preload("res://scripts/icon.gd")
const HeroCardScript = preload("res://scripts/hero_card.gd")
const BgScript = preload("res://scripts/bg.gd")
const RankScript = preload("res://scripts/rank_circle.gd")

# ---------- палитра (как OverlayColourProvider в lazer, hue 333) ----------
var BG6 := hsl(333, 0.10, 0.06)
var BG5 := hsl(333, 0.10, 0.10)
var BG4 := hsl(333, 0.10, 0.15)
var BG3 := hsl(333, 0.10, 0.20)
var BG2 := hsl(333, 0.10, 0.25)
var BG1 := hsl(333, 0.10, 0.30)
var DIM := hsl(333, 0.15, 0.45)
var LIGHT := hsl(333, 0.40, 0.80)
var CONTENT := hsl(333, 0.40, 0.92)
var BG := BG6
const PINK := Color("ff66aa")
const PINK_D := Color("cc3378")
const BLUE := Color("66ccff")
const GREEN := Color("88b300")
const LIME := Color("b3d944")
const YELLOW := Color("ffcc22")
const ORANGE := Color("ff8e5d")
const RED := Color("ff5a5a")
const PURPLE := Color("8866ee")
const GOLD := Color("ffcc22")
const CYAN := Color("66ccff")
const YT_RED := Color("ff0033")
const GRADE := {"SS": Color("de31ae"), "S": Color("02b5c3"), "A": Color("88da20"), "B": Color("e3b130"), "C": Color("ff8e5d"), "D": Color("ff5a5a")}
const SHEAR := 0.2

# ---------- иконки FontAwesome (через fallback шрифта можно писать прямо в тексте) ----------
const IC := {
	"play": "", "users": "", "user": "", "star": "", "gem": "", "bolt": "",
	"gear": "", "mail": "", "chat": "", "trophy": "", "crown": "", "gift": "",
	"heart": "", "like": "", "bell": "", "cart": "", "dice": "", "music": "",
	"cplay": "", "coins": "", "x": "", "check": "", "clock": "", "skull": "",
	"fire": "", "map": "", "flag": "", "medal": "", "ticket": "", "list": "",
	"forward": "", "robot": "", "eye": "", "send": "", "shield": "", "up": "",
	"right": "", "left": "", "plus": "", "home": "", "fist": "", "box": "",
	"wand": "", "rocket": "", "hourglass": "", "mouse": "", "keyboard": "", "pen": "", "desktop": "", "palette": "", "gauge_h": "",
	"crosshair": "", "gauge": "", "ghost": "", "bug": "", "ad": "", "tv": "",
	"bullseye": "", "battery": "", "repeat": "", "lock": "", "info": "",
	"warn": "", "chart": "", "ranking": "", "circle": "", "dot": "", "ffwd": "",
	"pause": "", "award": "", "cert": "", "gamepad": "", "pulse": "", "sliders": "",
	"shuffle": "", "youtube": "", "sack": "", "knight": "", "hand": "", "question": "",
	"book": "",
	"phone": "", "phone_off": "", "dm": "", "pin": "",
}

var main: Control
var overlay: Control
var font: FontVariation
var font_bold: FontVariation
var font_heavy: FontVariation
var font_italic: FontVariation
var font_icon: Font
var theme: Theme
var _tex_cache := {}
var _toasts: Array = []


static func hsl(h: float, s: float, l: float, a := 1.0) -> Color:
	# HSL -> RGB
	h = fposmod(h, 360.0) / 360.0
	var q := l * (1.0 + s) if l < 0.5 else l + s - l * s
	var p := 2.0 * l - q
	var f := func(t: float) -> float:
		t = fposmod(t, 1.0)
		if t < 1.0 / 6.0:
			return p + (q - p) * 6.0 * t
		if t < 0.5:
			return q
		if t < 2.0 / 3.0:
			return p + (q - p) * (2.0 / 3.0 - t) * 6.0
		return p
	return Color(f.call(h + 1.0 / 3.0), f.call(h), f.call(h - 1.0 / 3.0), a)


func _load_font(p: String) -> Font:
	if ResourceLoader.exists(p):
		return load(p)
	var ff := FontFile.new()
	ff.load_dynamic_font(p)
	return ff


## Прогрев кеша глифов на экране загрузки (по шагу за кадр): иначе первый показ экрана растеризует шрифты и дёргается.
## Текстовые шрифты в MSDF - им хватает одного размера; иконкам - набор ходовых размеров.
func warm_fonts_steps() -> Array:
	var chars := L.t("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюяABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:;!?%\"\"---+*/()[]#@&$_'\"·★×...")
	var icons := ""
	for k in IC:
		icons += IC[k]
	var steps: Array = []
	for f in [font, font_bold, font_heavy, font_italic]:
		steps.append(func(): f.get_string_size(chars, HORIZONTAL_ALIGNMENT_LEFT, -1, 22))
	for fs in [12, 14, 15, 16, 17, 18, 19, 20, 22, 24, 26, 28, 30, 32, 36, 40]:
		steps.append(func(): font_icon.get_string_size(icons, HORIZONTAL_ALIGNMENT_LEFT, -1, fs))
	return steps


func _fv(base: Font, w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = base
	f.variation_opentype = {"wght": w}
	f.fallbacks = [font_icon, _load_font("res://assets/fonts/fa-brands-400.ttf")]
	return f


func _ready() -> void:
	var fa := FontVariation.new()
	fa.base_font = _load_font("res://assets/fonts/fa-solid-900.ttf")
	fa.fallbacks = [_load_font("res://assets/fonts/fa-brands-400.ttf")]
	font_icon = fa
	var exo := _load_font("res://assets/fonts/Exo2.ttf")
	var exo_i := _load_font("res://assets/fonts/Exo2-Italic.ttf")
	font = _fv(exo, 600)
	font_bold = _fv(exo, 700)
	font_heavy = _fv(exo, 800)
	font_italic = _fv(exo_i, 800)
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 22
	_btn_styles(theme, "Button", BG3)
	theme.set_color("font_color", "Button", Color.WHITE)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.4))
	theme.set_constant("outline_size", "Button", 0)
	theme.set_font("font", "Button", font_bold)
	theme.set_constant("outline_size", "Label", 0)
	theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.35))
	theme.set_constant("shadow_offset_x", "Label", 0)
	theme.set_constant("shadow_offset_y", "Label", 2)
	theme.set_stylebox("panel", "PanelContainer", sb(BG4, 10))
	theme.set_stylebox("panel", "Panel", sb(BG4, 10))
	theme.set_stylebox("normal", "LineEdit", sb(BG6, 8, BG2, 2, 14))
	theme.set_stylebox("focus", "LineEdit", sb(BG6, 8, PINK, 2, 14))
	theme.set_color("font_placeholder_color", "LineEdit", DIM)
	var grab := sb(BG1, 4, Color.TRANSPARENT, 0, 0)
	theme.set_stylebox("grabber", "VScrollBar", grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", sb(PINK, 4, Color.TRANSPARENT, 0, 0))
	theme.set_stylebox("grabber_pressed", "VScrollBar", sb(PINK, 4, Color.TRANSPARENT, 0, 0))
	var sc := sb(Color(0, 0, 0, 0), 4, Color.TRANSPARENT, 0, 0)
	sc.content_margin_left = 6
	theme.set_stylebox("scroll", "VScrollBar", sc)
	theme.set_stylebox("panel", "TooltipPanel", sb(BG3, 8))
	theme.set_color("font_color", "CheckButton", Color.WHITE)
	get_tree().root.theme = theme


func _btn_styles(t: Object, type_or_btn, col: Color) -> void:
	var states := {"normal": col, "hover": col.lightened(0.12), "pressed": col.darkened(0.2), "disabled": col.darkened(0.45)}
	for k in states:
		var s := sb(states[k], 8, Color.TRANSPARENT, 0, 14)
		s.skew = Vector2(SHEAR, 0)
		s.shadow_color = Color(0, 0, 0, 0.25)
		s.shadow_size = 4
		s.shadow_offset = Vector2(0, 2)
		if t is Theme:
			t.set_stylebox(k, type_or_btn, s)
		else:
			t.add_theme_stylebox_override(k, s)
	if t is Theme:
		t.set_stylebox("focus", type_or_btn, StyleBoxEmpty.new())
	else:
		t.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


# ---------------- примитивы ----------------
func sb(bg: Color, radius := 10, border := Color.TRANSPARENT, bw := 0, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	s.anti_aliasing = true
	return s


func is_light(c: Color) -> bool:
	return c.get_luminance() > 0.62


func label(text: String, fs := 22, col := Color.WHITE, heavy := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = L.t(text)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if heavy:
		l.add_theme_font_override("font", font_heavy)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func title(text: String, fs := 40, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, fs, col, false, align)
	l.add_theme_font_override("font", font_italic)
	return l


func wrap_label(text: String, fs := 20, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, fs, col, false, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 100
	return l


## Скошенная кнопка как ShearedButton в lazer.
func button(text: String, bg := PINK, min_size := Vector2(0, 64), fs := 22) -> Button:
	var b := Button.new()
	b.text = L.t(text)
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_font_override("font", font_heavy)
	_btn_styles(b, null, bg)
	if is_light(bg):
		for k in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(k, BG5)
	b.pressed.connect(func(): Sfx.play("click"))
	b.mouse_entered.connect(func(): Sfx.play("hover", 1.0, -14.0))
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2
		b.scale = Vector2(0.95, 0.95))
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	return b


## Иконка + подпись (как кнопки главного меню osu!).
func tile(icon_ch: String, text: String, bg: Color, min_size := Vector2(160, 120)) -> Button:
	var b := button("", bg, min_size, 20)
	var v := vbox(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fg := BG5 if is_light(bg) else Color.WHITE
	var i := label(icon_ch, 38, fg, false, HORIZONTAL_ALIGNMENT_CENTER)
	i.add_theme_font_override("font", font_icon)
	v.add_child(i)
	v.add_child(label(text, 17, fg, true, HORIZONTAL_ALIGNMENT_CENTER))
	b.add_child(v)
	return b


func icon_label(icon_ch: String, fs := 24, col := Color.WHITE) -> Label:
	var l := label(icon_ch, fs, col, false, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", font_icon)
	return l


func chip(text: String, bg: Color, fs := 16, fg = null) -> PanelContainer:
	var p := PanelContainer.new()
	var s := sb(bg, 99, Color.TRANSPARENT, 0, 10)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, fs, fg if fg is Color else (BG5 if is_light(bg) else Color.WHITE), true, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_constant_override("shadow_offset_y", 0)
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


## Плашка star rating как в lazer: "★ 6.81"
func star_chip(sr: float, fs := 16) -> PanelContainer:
	var c := DB.star_color(sr)
	var fg := Color("ffd966") if sr >= 6.5 else Color(0, 0, 0, 0.75)
	return chip(IC.star + " %.2f" % sr, c, fs, fg)


func panel(bg = null, radius := 10, border := Color.TRANSPARENT, bw := 0, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg if bg is Color else BG4, radius, border, bw, pad))
	return p


func vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func hbox(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


func spacer(h := true) -> Control:
	var c := Control.new()
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func scroll(content: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	return sc


func margin(c: Control, m := 16, top := -1) -> MarginContainer:
	var mc := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		mc.add_theme_constant_override("margin_" + side, m)
	mc.add_theme_constant_override("margin_top", m if top < 0 else top)
	mc.add_child(c)
	return mc


## Заголовок секции как в lazer: розовая полоска + текст.
func section(text: String, icon_ch := "", col := PINK) -> Control:
	var h := hbox(10)
	var bar := ColorRect.new()
	bar.color = col
	bar.custom_minimum_size = Vector2(5, 26)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bc := CenterContainer.new()
	bc.add_child(bar)
	h.add_child(bc)
	if icon_ch != "":
		h.add_child(icon_label(icon_ch, 20, col))
	h.add_child(label(text, 22, Color.WHITE, true))
	return h


func progress(value: float, max_v: float, col := PINK, h := 10, bg = null) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size.y = h
	p.show_percentage = false
	p.max_value = max_v
	p.value = value
	p.add_theme_stylebox_override("background", sb(bg if bg is Color else Color(0, 0, 0, 0.45), h / 2, Color.TRANSPARENT, 0, 0))
	p.add_theme_stylebox_override("fill", sb(col, h / 2, Color.TRANSPARENT, 0, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Блок статистики как в профиле osu!: подпись + значение.
func stat(caption: String, value: String, col := Color.WHITE) -> VBoxContainer:
	var v := vbox(0)
	v.add_child(label(caption, 15, LIGHT))
	v.add_child(label(value, 26, col, true))
	return v


## Табы как в lazer: текст + подчёркивание у активного.
func tabs(names: Array, active: int, cb: Callable, col := PINK) -> HBoxContainer:
	var h := hbox(18)
	for i in names.size():
		var b := Button.new()
		b.flat = true
		b.text = L.t(names[i])
		b.add_theme_font_override("font", font_bold)
		b.add_theme_font_size_override("font_size", 19)
		var on := i == active
		b.add_theme_color_override("font_color", Color.WHITE if on else LIGHT)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		for k in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color.TRANSPARENT
			s.border_color = col if on else Color.TRANSPARENT
			s.border_width_bottom = 3
			s.content_margin_bottom = 6
			b.add_theme_stylebox_override(k, s)
		var ii := i
		b.pressed.connect(func():
			Sfx.play("click")
			cb.call(ii))
		h.add_child(b)
	return h


func icon(kind: String, sz := 32) -> Control:
	var i: Control = IconScript.new()
	i.kind = kind
	i.custom_minimum_size = Vector2(sz, sz)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


func res_row(res: Dictionary, fs := 22, isz := 28) -> HBoxContainer:
	var h := hbox(6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in res:
		if int(res[k]) == 0:
			continue
		h.add_child(icon(k, isz))
		h.add_child(label(fmt(int(res[k])), fs, Color.WHITE, true))
		h.add_child(gap(0))
	return h


func hero_card(id: String, lvl := 1, stars := 1, sz := Vector2(140, 180)) -> Control:
	var c: Control = HeroCardScript.new()
	c.hero_id = id
	c.lvl = lvl
	c.stars = stars
	c.custom_minimum_size = sz
	c.size = sz
	return c


func triangles(col: Color, density := 1.0) -> Control:
	var t: Control = BgScript.new()
	t.base = col
	t.density = density
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t


func rank_circle(grade: String, frac: float, sz := 260.0) -> Control:
	var r: Control = RankScript.new()
	r.grade = grade
	r.frac = frac
	r.custom_minimum_size = Vector2(sz, sz)
	return r


## Тап без драга (чтобы скролл списков не открывал карточки).
func on_tap(c: Control, cb: Callable) -> void:
	var start := [Vector2.ZERO]
	c.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				start[0] = e.global_position
			elif e.global_position.distance_to(start[0]) < 16:
				Sfx.play("click")
				cb.call())


func fmt(n: int) -> String:
	var a := absi(n)
	var sign := "-" if n < 0 else ""
	if a >= 1_000_000_000:
		return sign + "%.2fB" % (a / 1e9)
	if a >= 1_000_000:
		return sign + "%.2fM" % (a / 1e6)
	if a >= 10_000:
		return sign + "%.1fK" % (a / 1e3)
	return str(n)


func fmt_sep(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Фоновая загрузка всех аватарок (на экране загрузки), чтобы "Герои" не подвисали при первом открытии.
func preload_portraits() -> void:
	for h in DB.HEROES:
		var p := "res://assets/portraits/%s.png" % h.id
		if ResourceLoader.exists(p):
			ResourceLoader.load_threaded_request(p)


func portrait(id: String) -> Texture2D:
	if _tex_cache.has(id):
		return _tex_cache[id]
	# у Pippi аватарка зависит от надетого скина
	if id == "pippi" and String(G.s.get("pippi_skin", "classic")) != "classic":
		var sp := "res://assets/skins/pippi_%s.png" % G.s.pippi_skin
		if ResourceLoader.exists(sp):
			_tex_cache[id] = load(sp)
			return _tex_cache[id]
	var tex: Texture2D = null
	var pp := "res://assets/portraits/%s.png" % id
	var st := ResourceLoader.load_threaded_get_status(pp)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS or st == ResourceLoader.THREAD_LOAD_LOADED:
		tex = ResourceLoader.load_threaded_get(pp)
		_tex_cache[id] = tex
		return tex
	for ext in ["png", "jpg", "webp"]:
		var p := "res://assets/portraits/%s.%s" % [id, ext]
		if ResourceLoader.exists(p):
			tex = load(p)
			break
		var gp := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(gp):
			var img := Image.load_from_file(gp)
			if img:
				tex = ImageTexture.create_from_image(img)
				break
	_tex_cache[id] = tex
	return tex


func forget_portrait(id: String) -> void:
	_tex_cache.erase(id)


func forget_all_portraits() -> void:
	_tex_cache.clear()


# ---------------- уведомления (как в lazer: справа сверху) ----------------
func toast(text: String, col := PINK, icon_ch := "") -> void:
	if not overlay:
		return
	if icon_ch == "":
		icon_ch = IC.bell
	var w := 470.0
	var p := PanelContainer.new()
	var st := sb(BG4, 10, Color.TRANSPARENT, 0, 0)
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 10
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size.x = w
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := hbox(0)
	p.add_child(h)
	var ic := PanelContainer.new()
	var is_ := sb(col, 10, Color.TRANSPARENT, 0, 0)
	is_.corner_radius_top_right = 0
	is_.corner_radius_bottom_right = 0
	ic.add_theme_stylebox_override("panel", is_)
	ic.custom_minimum_size = Vector2(62, 0)
	ic.add_child(icon_label(icon_ch, 24, BG5 if is_light(col) else Color.WHITE))
	h.add_child(ic)
	var l := wrap_label(text, 19, Color.WHITE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(margin(l, 12, 10))
	overlay.add_child(p)
	_toasts.append(p)
	var vw := overlay.size.x if overlay.size.x > 0 else 720.0
	p.position = Vector2(vw, 110)
	Sfx.play("pop", 1.3, -6.0)
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	var y := 110.0
	for t in _toasts:
		if t == p:
			break
		y += t.size.y + 8
	p.position.y = y
	var tw := p.create_tween()
	tw.tween_property(p, "position:x", vw - w - 12, 0.35).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(p, "position:x", vw + 10, 0.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_toasts.erase(p)
		p.queue_free())


func dim() -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(0, 0, 0, 0.6)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	return d


# ---------------- диалог (как PopupDialog в lazer) ----------------
## buttons: [[текст, цвет, callable или null, закрывать_ли(bool)]]
func popup(title_text: String, body: Control, buttons: Array = [], closable := true, width := 640, icon_ch := "") -> Control:
	var root := dim()
	overlay.add_child(root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var holder := Control.new()
	center.add_child(holder)
	var p := PanelContainer.new()
	var ps := sb(BG5, 14, Color.TRANSPARENT, 0, 0)
	ps.shadow_color = Color(0, 0, 0, 0.5)
	ps.shadow_size = 24
	p.add_theme_stylebox_override("panel", ps)
	p.custom_minimum_size.x = width
	p.clip_contents = false
	var tri := triangles(BG4, 0.5)
	tri.modulate.a = 0.6
	tri.clip_contents = true
	p.add_child(tri)
	var v := vbox(16)
	var mc := margin(v, 24, 62)
	p.add_child(mc)
	var tl := title(title_text, 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tl)
	v.add_child(body)
	if not buttons.is_empty():
		v.add_child(gap(4))
		for bd in buttons:
			var b := button(bd[0], bd[1], Vector2(0, 62), 22)
			var cb = bd[2]
			var close_after: bool = bd[3] if bd.size() > 3 else true
			b.pressed.connect(func():
				if close_after:
					close_popup(root)
				if cb is Callable:
					cb.call())
			v.add_child(b)
	# иконка сверху в кольце
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(96, 96)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ich := icon_ch if icon_ch != "" else IC.info
	ic.draw.connect(func():
		ic.draw_circle(Vector2(48, 48), 46, BG5)
		ic.draw_arc(Vector2(48, 48), 42, 0, TAU, 48, PINK, 5.0, true)
		var w := font_icon.get_string_size(ich, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		ic.draw_string(font_icon, Vector2(48 - w / 2, 61), ich, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, PINK))
	holder.add_child(p)
	holder.add_child(ic)
	var x: Button = null
	if closable:
		x = Button.new()
		x.text = IC.x
		x.flat = true
		x.add_theme_font_override("font", font_icon)
		x.add_theme_font_size_override("font_size", 22)
		x.add_theme_color_override("font_color", LIGHT)
		x.add_theme_color_override("font_hover_color", Color.WHITE)
		x.custom_minimum_size = Vector2(56, 56)
		x.pressed.connect(func(): close_popup(root))
		holder.add_child(x)
	p.resized.connect(func():
		holder.custom_minimum_size = p.size
		ic.position = Vector2(p.size.x / 2 - 48, -48)
		if x:
			x.position = Vector2(p.size.x - 62, 6))
	Sfx.play("pop")
	holder.scale = Vector2(0.85, 0.85)
	holder.modulate.a = 0
	holder.resized.connect(func(): holder.pivot_offset = holder.size / 2)
	var tw := holder.create_tween().set_parallel()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 1.0, 0.15)
	return root


func close_popup(root: Control) -> void:
	if is_instance_valid(root) and not root.is_queued_for_deletion():
		var tw := root.create_tween()
		tw.tween_property(root, "modulate:a", 0.0, 0.12)
		tw.tween_callback(root.queue_free)


func message(title_text: String, text: String, ok_text := "ОК", cb = null, icon_ch := "") -> Control:
	var l := wrap_label(text, 22, CONTENT, HORIZONTAL_ALIGNMENT_CENTER)
	return popup(title_text, l, [[ok_text, PINK, cb]], true, 620, icon_ch)


func confirm(title_text: String, text: String, yes_text: String, cb: Callable, col := PINK, icon_ch := "") -> void:
	var l := wrap_label(text, 22, CONTENT, HORIZONTAL_ALIGNMENT_CENTER)
	popup(title_text, l, [[yes_text, col, cb], [L.t("Отмена"), BG2, null]], true, 620, icon_ch if icon_ch != "" else IC.question)


func reward_popup(res: Dictionary, title_text := "НАГРАДА!") -> void:
	var v := vbox(14)
	v.add_child(res_row(res, 36, 46))
	Sfx.play("coin")
	popup(title_text, v, [[L.t("ЗАБРАТЬ"), PINK, null]], false, 560, IC.gift)


# ---------------- полноэкранный оверлей (как оверлеи lazer: ранкинги, чат, профиль) ----------------
## Возвращает {root, body} - body это VBox внутри скролла.
func screen_overlay(title_text: String, subtitle: String, icon_ch: String, col := PINK, scrollable := true) -> Dictionary:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("opaque", true)
	overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = BG5
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var v := vbox(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(v)
	# хедер с треугольниками
	var head := Control.new()
	head.custom_minimum_size.y = 150
	head.clip_contents = true
	var hb := ColorRect.new()
	hb.color = hsl(col.h * 360.0, 0.35, 0.18)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head.add_child(hb)
	head.add_child(triangles(hsl(col.h * 360.0, 0.4, 0.22), 1.2))
	var hh := hbox(18)
	hh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hh.offset_left = 28
	hh.offset_right = -20
	var ic := icon_label(icon_ch, 54, col)
	hh.add_child(ic)
	var tv := vbox(0)
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_child(title(title_text, 42, Color.WHITE))
	tv.add_child(label(subtitle, 18, hsl(col.h * 360.0, 0.5, 0.82)))
	hh.add_child(tv)
	head.add_child(hh)
	var line := ColorRect.new()
	line.color = col
	line.custom_minimum_size.y = 4
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -4
	head.add_child(line)
	v.add_child(head)
	var body := vbox(12)
	if scrollable:
		var sc := scroll(margin(body, 18))
		v.add_child(sc)
	else:
		var mc := margin(body, 18)
		mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(mc)
	# футер с кнопкой "назад" как в osu!
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", sb(BG6, 0, Color.TRANSPARENT, 0, 0))
	foot.custom_minimum_size.y = 84
	var fh := hbox(10)
	foot.add_child(fh)
	var back := button(IC.left + L.t("  НАЗАД"), PINK, Vector2(220, 84), 24)
	var bs := sb(PINK, 0, Color.TRANSPARENT, 0, 20)
	bs.skew = Vector2(SHEAR, 0)
	bs.corner_radius_top_right = 14
	bs.expand_margin_left = 20
	back.add_theme_stylebox_override("normal", bs)
	back.pressed.connect(func(): close_popup(root))
	fh.add_child(back)
	var fr := hbox(10)
	fr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fr.alignment = BoxContainer.ALIGNMENT_END
	fh.add_child(fr)
	v.add_child(foot)
	root.position.x = 80
	root.modulate.a = 0
	var tw := root.create_tween().set_parallel()
	tw.tween_property(root, "position:x", 0.0, 0.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 1.0, 0.2)
	Sfx.play("whoosh", 1.2, -6.0)
	return {"root": root, "body": body, "footer": fr}


func float_text(parent: Control, pos: Vector2, text: String, col := Color.WHITE, fs := 34, dur := 0.9, rise := 90.0) -> void:
	var l := label(text, fs, col, false, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", font_italic)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	parent.add_child(l)
	l.size = Vector2(320, fs + 12)
	l.position = pos - l.size / 2
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.4, 0.4)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK)
	tw.tween_property(l, "scale", Vector2.ONE, 0.08)
	tw.parallel().tween_property(l, "position:y", l.position.y - rise, dur).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, dur * 0.5).set_delay(dur * 0.5)
	tw.tween_callback(l.queue_free)


func pulse(node: Control, amount := 1.08, period := 0.8) -> Tween:
	node.resized.connect(func(): node.pivot_offset = node.size / 2)
	node.pivot_offset = node.size / 2
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "scale", Vector2(amount, amount), period / 2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "scale", Vector2.ONE, period / 2).set_trans(Tween.TRANS_SINE)
	return tw


func shake(node: Control, strength := 14.0, dur := 0.35) -> void:
	var base := node.position
	var tw := node.create_tween()
	var steps := 8
	for i in steps:
		var k := 1.0 - float(i) / steps
		tw.tween_property(node, "position", base + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, dur / steps)
	tw.tween_property(node, "position", base, 0.03)


func rainbow(t: float) -> Color:
	return Color.from_hsv(fmod(t, 1.0), 0.65, 1.0)
