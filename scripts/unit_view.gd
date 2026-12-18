extends Control
## Юнит на поле боя: карточка + полоски HP/щита/энергии + статусы.

signal tapped

const W := 130
const H := 204

var u: Dictionary
var card: Control
var hp_disp := 1.0
var hp_lag := 1.0
var glow := false
var _t := 0.0


func setup(unit: Dictionary) -> void:
	u = unit
	custom_minimum_size = Vector2(W, H)
	size = Vector2(W, H)
	pivot_offset = size / 2
	card = UI.hero_card(u.id, u.lvl, u.stars, Vector2(W - 10, 150))
	card.position = Vector2(5, 20)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if u.get("boss", false):
		card.badge = "BOSS"
	add_child(card)
	hp_disp = float(u.hp) / u.maxhp
	hp_lag = hp_disp


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit()


func _process(delta: float) -> void:
	_t += delta
	var target := clampf(float(u.hp) / u.maxhp, 0, 1)
	hp_disp = lerpf(hp_disp, target, minf(1.0, delta * 14.0))
	if hp_lag > target:
		hp_lag = maxf(target, hp_lag - delta * 0.6)
	else:
		hp_lag = target
	queue_redraw()


func _bar(r: Rect2, frac: float, col: Color) -> void:
	if frac <= 0.001:
		return
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(r.size.y / 2))
	draw_style_box(s, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * frac), r.size.y)))


func _draw() -> void:
	var f: Font = UI.font_heavy
	# статусы сверху чипами
	var st := []
	if u.stun > 0:
		st.append(["STUN", UI.YELLOW])
	if u.taunt > 0:
		st.append(["TAUNT", UI.ORANGE])
	for b in u.buffs:
		match b.stat:
			"atk":
				st.append([UI.IC.up + "ATK", Color("88da20")])
			"def_down":
				st.append(["-DEF", UI.RED])
			"atk_down":
				st.append(["-ATK", UI.RED])
	var x := 4.0
	for s in st:
		var w := f.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10
		if x + w > W:
			break
		var sb := StyleBoxFlat.new()
		sb.bg_color = s[1]
		sb.set_corner_radius_all(8)
		draw_style_box(sb, Rect2(x, 1, w, 16))
		draw_string(f, Vector2(x + 5, 13), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.BG5)
		x += w + 3
	# свечение готовой ульты
	if glow and u.alive:
		var a := 0.55 + 0.45 * sin(_t * 8.0)
		var gs := StyleBoxFlat.new()
		gs.draw_center = false
		gs.border_color = Color(1, 0.4, 0.67, a)
		gs.set_border_width_all(5)
		gs.set_corner_radius_all(14)
		gs.expand_margin_left = 3
		gs.expand_margin_right = 3
		gs.expand_margin_top = 3
		gs.expand_margin_bottom = 3
		draw_style_box(gs, Rect2(5, 20, W - 10, 150))
		var txt := "ULT!"
		var tw := UI.font_italic.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		draw_string_outline(UI.font_italic, Vector2((W - tw) / 2, 108), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 8, Color(0, 0, 0, 0.7))
		draw_string(UI.font_italic, Vector2((W - tw) / 2, 108), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UI.PINK)
	# HP
	var by := 176.0
	var bw := W - 10.0
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6)
	back.set_corner_radius_all(6)
	draw_style_box(back, Rect2(5, by, bw, 11))
	_bar(Rect2(5, by, bw, 11), hp_lag, Color(1, 1, 1, 0.7))
	var hc := Color("88da20") if u.side == 0 else UI.RED
	if hp_disp < 0.3 and u.side == 0:
		hc = UI.ORANGE
	_bar(Rect2(5, by, bw, 11), hp_disp, hc)
	if u.shield > 0:
		_bar(Rect2(5, by - 1, bw, 5), clampf(float(u.shield) / u.maxhp, 0, 1), Color(0.85, 0.95, 1.0, 0.95))
	# энергия
	var ey := by + 15
	var ep := clampf(u.energy / 100.0, 0, 1)
	draw_style_box(back, Rect2(5, ey, bw, 6))
	_bar(Rect2(5, ey, bw, 6), ep, UI.PINK if ep >= 1.0 else UI.BLUE)
