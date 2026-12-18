extends Control
## Иконки валют: глифы FontAwesome в цветных кружках (как бейджи в osu!).

const KINDS := {
	"gems": ["", Color("66ccff")],
	"hc": ["", Color("ff8e5d")],
	"tickets": ["", Color("ffcc22")],
	"energy": ["", Color("b3d944")],
	"vip": ["", Color("ffcc22")],
	"arena": ["", Color("ff5a5a")],
	"star": ["", Color("ffcc22")],
}

var kind := "pp"


func _draw() -> void:
	var s := size
	var c := s / 2
	var r := minf(s.x, s.y) * 0.5
	if kind == "pp":
		draw_circle(c, r, Color("ff66aa"))
		_txt("pp", c, r * 1.0, Color.WHITE, UI.font_heavy)
		return
	if kind == "t727":
		draw_circle(c, r, Color("18158e"))
		draw_arc(c, r - 1.5, 0, TAU, 32, Color.from_hsv(fmod(Time.get_ticks_msec() / 1500.0, 1.0), 0.6, 1.0), 3.0, true)
		_txt("727", c, r * 0.72, Color("ffd966"), UI.font_heavy)
		queue_redraw()
		return
	var d: Array = KINDS.get(kind, ["", Color.GRAY])
	var col: Color = d[1]
	draw_circle(c, r, Color(col.r, col.g, col.b, 0.18))
	_txt(d[0], c, r * 1.05, col, UI.font_icon)


func _txt(t: String, c: Vector2, fs: float, col: Color, f: Font) -> void:
	var isz := int(fs)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, isz).x
	draw_string(f, c + Vector2(-w / 2, isz * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, col)


static func star_points(c: Vector2, ro: float, ri: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := ro if i % 2 == 0 else ri
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts
