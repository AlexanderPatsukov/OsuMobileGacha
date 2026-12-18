extends Control
## Кольцо точности + буква ранга, как на экране результатов osu!lazer.

const SEGS := [["D", 0.0], ["C", 0.7], ["B", 0.8], ["A", 0.9], ["S", 0.95], ["SS", 1.0]]

var grade := "S"
var frac := 0.95
var shown := 0.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "shown", frac, 1.2).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2
	var r := minf(size.x, size.y) * 0.5 - 6
	# фон-сегменты по рангам
	for i in SEGS.size() - 1:
		var a0: float = SEGS[i][1]
		var a1: float = SEGS[i + 1][1]
		var col: Color = UI.GRADE[SEGS[i][0]]
		draw_arc(c, r * 0.97, -PI / 2 + TAU * a0, -PI / 2 + TAU * a1 - 0.02, 32, Color(col.r, col.g, col.b, 0.35), r * 0.06, true)
	draw_arc(c, r * 0.8, 0, TAU, 72, Color(1, 1, 1, 0.08), r * 0.16, true)
	# заполненная часть
	var gc: Color = UI.GRADE.get(grade, Color.WHITE)
	if shown > 0.001:
		draw_arc(c, r * 0.8, -PI / 2, -PI / 2 + TAU * shown, 96, Color.WHITE, r * 0.16, true)
	draw_circle(c, r * 0.66, UI.BG5)
	# буква
	var f: Font = UI.font_italic
	var fs := int(r * (0.85 if grade.length() == 1 else 0.7))
	var w := f.get_string_size(grade, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var a := clampf(shown / maxf(frac, 0.01), 0, 1)
	var glow := 0.5 + 0.5 * sin(_t * 3.0)
	draw_string(f, c + Vector2(-w / 2 + 4, fs * 0.36 + 4), grade, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(gc.r, gc.g, gc.b, 0.25 * glow * a))
	draw_string(f, c + Vector2(-w / 2, fs * 0.36), grade, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(gc.r, gc.g, gc.b, a))
