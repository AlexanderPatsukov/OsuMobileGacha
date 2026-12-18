extends Control
## Ульта-QTE: попади по кружку в такт approach circle. 300 / 100 / 50 / MISS.

signal done(judgement: int)

const APPROACH := 0.9
const R := 70.0

var center := Vector2(360, 640)
var t := -0.25
var finished := false
var hint: Label
var number := 1
var color := Color("ff66aa")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := get_viewport_rect().size
	center = Vector2(randf_range(150, vs.x - 150), randf_range(vs.y * 0.3, vs.y * 0.7))
	hint = UI.label(L.t("ТАПНИ ПО КРУЖКУ В ТАКТ! (или Z/X)"), 28, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	hint.size = Vector2(vs.x, 40)
	hint.position = Vector2(0, center.y - 220 if center.y > 400 else center.y + 180)
	add_child(hint)


func _process(delta: float) -> void:
	if finished:
		return
	t += delta
	if t > APPROACH + 0.32:
		_judge(0)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	if finished:
		return
	var appear := clampf((t + 0.25) / 0.25, 0, 1)
	var k := maxf(0.0, 1.0 - t / APPROACH)
	var ar := R * (1.0 + 2.4 * k)
	draw_arc(center, ar, 0, TAU, 64, Color(color.r, color.g, color.b, appear), 5.0, true)
	draw_circle(center, R, Color(color.r, color.g, color.b, 0.95 * appear))
	draw_arc(center, R, 0, TAU, 64, Color(1, 1, 1, appear), 7.0, true)
	var f: Font = UI.font_heavy
	var s := str(number)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	draw_string(f, center + Vector2(-w / 2, 22), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Color(1, 1, 1, appear))


func _gui_input(e: InputEvent) -> void:
	if finished:
		return
	if e is InputEventMouseButton and e.pressed:
		_hit(e.position)


func _unhandled_input(e: InputEvent) -> void:
	if finished:
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_Z, KEY_X]:
		_hit(get_local_mouse_position())
		get_viewport().set_input_as_handled()


func _hit(pos: Vector2) -> void:
	if t < -0.05:
		return
	if pos.distance_to(center) > R * 1.35:
		return
	var err := absf(t - APPROACH)
	var j := 0
	if err < 0.09:
		j = 300
	elif err < 0.18:
		j = 100
	elif err < 0.3:
		j = 50
	_judge(j)


func _judge(j: int) -> void:
	finished = true
	queue_redraw()
	var txt: String = {300: "300", 100: "100", 50: "50", 0: "MISS"}[j]
	var col: Color = {300: Color("66ccff"), 100: Color("88ff66"), 50: Color("ffcc33"), 0: Color("ff3355")}[j]
	if j > 0:
		Sfx.play("hit", 1.0 + (0.1 if j == 300 else 0.0))
		var ring: Control = preload("res://scripts/fx_ring.gd").new()
		ring.position = center
		ring.col = color
		ring.r0 = R
		ring.r1 = R * 1.8
		add_child(ring)
	else:
		Sfx.play("miss")
	UI.float_text(self, center, txt, col, 64, 0.6, 40)
	hint.text = {300: L.t("ИДЕАЛЬНО! x1.5 урона"), 100: L.t("Норм. x1.0"), 50: L.t("Ну такое. x0.75"), 0: "COMBO BREAK. x0.5"}[j]
	hint.add_theme_color_override("font_color", col)
	await get_tree().create_timer(0.45).timeout
	done.emit(j)
	queue_free()
