extends Control
## Автобой в стиле AFK Arena / RAID: шкала ходов, ульты, катсцены, QTE.

const UnitView = preload("res://scripts/unit_view.gd")
const Ring = preload("res://scripts/fx_ring.gd")
const Qte = preload("res://scripts/qte.gd")
const BgScript = preload("res://scripts/bg.gd")
const BOSS_ACTIONS := 45

var cfg: Dictionary
var units: Array = []
var auto := true
var speed := 1
var over := false
var ult_queue: Array = []
var actions := 0
var round_n := 1
var boss_dmg := 0
var field: Control
var fx: Control
var title_lbl: Label
var info_lbl: Label
var auto_btn: Button
var speed_btn: Button
var vs: Vector2
var _last_target = null
var _last_killed := false
var hp_ally: ProgressBar
var hp_enemy: ProgressBar
var score_lbl: Label
var combo_lbl: Label
var combo := 0
var max_combo := 0
var total_dmg := 0
var judges := {300: 0, 100: 0, 50: 0, 0: 0}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	vs = get_viewport_rect().size
	auto = G.s.get("auto", true)
	speed = int(G.s.get("speed", 1))
	if speed == 3 and G.vip_level() < 1 and not G.dev_mode:
		speed = 2
	var bg: Control = BgScript.new()
	bg.base = UI.hsl(333, 0.15, 0.08)
	bg.density = 0.7
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# затемнение "плейфилда" как dim фона карты
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.35)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dimr)
	field = Control.new()
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(field)
	fx = Control.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	_build_hud()
	_spawn_units()
	_refresh_hud()
	_intro()


# ---------------- HUD как в геймплее osu! ----------------
func _build_hud() -> void:
	# полоски HP (как health bar в osu!)
	hp_ally = UI.progress(1, 1, Color.WHITE, 12, Color(1, 1, 1, 0.12))
	hp_ally.position = Vector2(16, 16)
	hp_ally.size = Vector2(vs.x * 0.5, 12)
	add_child(hp_ally)
	hp_enemy = UI.progress(1, 1, UI.RED, 8, Color(1, 1, 1, 0.12))
	hp_enemy.position = Vector2(16, 36)
	hp_enemy.size = Vector2(vs.x * 0.42, 8)
	add_child(hp_enemy)
	title_lbl = UI.label(cfg.get("title", L.t("БОЙ")), 15, UI.LIGHT, true)
	title_lbl.position = Vector2(16, 50)
	title_lbl.size = Vector2(vs.x * 0.6, 24)
	title_lbl.clip_text = true
	add_child(title_lbl)
	info_lbl = UI.label("", 14, UI.DIM, true)
	info_lbl.position = Vector2(16, 72)
	add_child(info_lbl)
	# счёт справа сверху
	score_lbl = UI.label("00000000", 40, Color.WHITE, false, HORIZONTAL_ALIGNMENT_RIGHT)
	score_lbl.add_theme_font_override("font", UI.font_italic)
	score_lbl.position = Vector2(vs.x - 330, 6)
	score_lbl.size = Vector2(250, 50)
	add_child(score_lbl)
	var sr: float = cfg.get("sr", 0.0)
	if sr > 0:
		var chip := UI.star_chip(sr, 14)
		chip.position = Vector2(vs.x - 190, 60)
		add_child(chip)
	var pause := Button.new()
	pause.text = UI.IC.pause
	pause.add_theme_font_override("font", UI.font_icon)
	pause.add_theme_font_size_override("font_size", 22)
	pause.custom_minimum_size = Vector2(56, 56)
	pause.position = Vector2(vs.x - 70, 10)
	for st in ["normal", "hover", "pressed"]:
		pause.add_theme_stylebox_override(st, UI.sb(UI.BG3 if st != "hover" else UI.BG2, 99, Color.TRANSPARENT, 0, 0))
	pause.pressed.connect(_pause_menu)
	add_child(pause)
	# комбо слева снизу
	combo_lbl = UI.label("0x", 64, Color.WHITE)
	combo_lbl.add_theme_font_override("font", UI.font_italic)
	combo_lbl.position = Vector2(16, vs.y - 196)
	combo_lbl.size = Vector2(300, 80)
	combo_lbl.pivot_offset = Vector2(0, 60)
	add_child(combo_lbl)
	# моды-кнопки
	var bot := UI.hbox(10)
	bot.position = Vector2(16, vs.y - 104)
	bot.size = Vector2(vs.x - 32, 84)
	add_child(bot)
	auto_btn = UI.button("", UI.BG3, Vector2(0, 80), 20)
	auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_btn.pressed.connect(func():
		auto = not auto
		G.s.auto = auto
		G.save()
		_refresh_hud())
	bot.add_child(auto_btn)
	speed_btn = UI.button("", UI.BG3, Vector2(0, 80), 20)
	speed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_btn.pressed.connect(_toggle_speed)
	bot.add_child(speed_btn)
	var skip := UI.button("SKIP  " + UI.IC.ffwd, UI.BG2, Vector2(0, 80), 20)
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.pressed.connect(func():
		if G.vip_level() < 3 and not G.dev_mode:
			UI.toast(L.t("Пропуск боя доступен с VIP 3. Подпишись на NEKOREZKA!"), UI.YELLOW, UI.IC.crown)
			return
		Engine.time_scale = 12.0
		speed = 12)
	bot.add_child(skip)


func _pause_menu() -> void:
	if over:
		return
	var prev := Engine.time_scale
	Engine.time_scale = 0.0001
	var v := UI.vbox(4)
	v.add_child(UI.wrap_label(L.t("Это засчитается как чок на 99%, если сдашься."), 18, UI.LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := func(): Engine.time_scale = prev
	var quit := func():
		Engine.time_scale = 1.0
		_finish(false)
	UI.popup(L.t("ПАУЗА"), v, [[L.t("ПРОДОЛЖИТЬ"), Color("88b300"), resume], [L.t("СДАТЬСЯ"), UI.RED, quit]], false, 560, UI.IC.pause)


func _toggle_speed() -> void:
	speed = speed % 3 + 1
	if speed == 3 and G.vip_level() < 1 and not G.dev_mode:
		UI.toast(L.t("NC (x3) только для VIP 1+. Посмотри рекламу или подпишись!"), UI.YELLOW, UI.IC.crown)
		speed = 1
	G.s.speed = speed
	G.save()
	_refresh_hud()


func _mod_style(b: Button, on: bool, col: Color) -> void:
	for st in ["normal", "hover", "pressed"]:
		var s := UI.sb(col if on else UI.BG4, 8, col, 0 if on else 3, 10)
		s.skew = Vector2(UI.SHEAR, 0)
		if st == "hover":
			s.bg_color = s.bg_color.lightened(0.1)
		b.add_theme_stylebox_override(st, s)
	var fg := UI.BG5 if on and UI.is_light(col) else Color.WHITE
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)


func _refresh_hud() -> void:
	auto_btn.text = L.t("AT  ·  АВТО")
	_mod_style(auto_btn, auto, UI.BLUE)
	var sp := mini(speed, 3)
	speed_btn.text = ["NM  ·  x1", "DT  ·  x2", "NC  ·  x3"][sp - 1] if speed <= 3 else ">>"
	_mod_style(speed_btn, sp > 1, UI.RED if sp == 2 else UI.PURPLE)
	if not over and speed <= 3:
		Engine.time_scale = float(speed)
	var extra := ""
	if cfg.get("mode", "") == "boss":
		extra = L.t("  ·  ходов %d/%d") % [actions, BOSS_ACTIONS]
	if _enrage() > 1.0:
		extra += L.t("  ·  ЯРОСТЬ x%.1f") % _enrage()
	info_lbl.text = L.t("раунд %d%s") % [round_n, extra]
	score_lbl.text = "%08d" % mini(total_dmg, 99999999)
	var ah := 0.0
	var am := 0.0
	var eh := 0.0
	var em := 0.0
	for u in units:
		if u.side == 0:
			ah += maxf(0, u.hp)
			am += u.maxhp
		else:
			eh += maxf(0, u.hp)
			em += u.maxhp
		if u.view:
			u.view.glow = u.side == 0 and not auto and u.alive and u.energy >= 100
	if am > 0:
		var tw := hp_ally.create_tween()
		tw.tween_property(hp_ally, "value", ah / am, 0.25)
		hp_ally.max_value = 1.0
	if em > 0:
		hp_enemy.max_value = 1.0
		var tw2 := hp_enemy.create_tween()
		tw2.tween_property(hp_enemy, "value", eh / em, 0.25)


func _bump_combo() -> void:
	combo_lbl.text = "%dx" % combo
	combo_lbl.scale = Vector2(1.25, 1.25)
	var tw := combo_lbl.create_tween()
	tw.tween_property(combo_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------- юниты ----------------
func _make_unit(id: String, lvl: int, stars: int, side: int, boss := false) -> Dictionary:
	var st: Dictionary = G.stats(id, lvl, stars, boss)
	if side == 0 and G.s.heroes.has(id):
		st = G.hero_stats(id)  # свои герои - с учётом сетапа (клава, планшет, моник, скин)
	var h := DB.hero(id)
	return {
		"id": id, "name": h.name, "f": h.f, "role": h.role, "side": side, "lvl": lvl, "stars": stars,
		"hp": st.hp, "maxhp": st.hp, "atk": st.atk, "def": st.def, "spd": st.spd,
		"energy": 0.0, "tm": randf() * 300.0, "shield": 0, "buffs": [], "stun": 0, "taunt": 0,
		"alive": true, "boss": boss, "immortal": boss and cfg.get("mode", "") == "boss", "dmg": 0, "view": null, "slot": 0,
	}


func _spawn_units() -> void:
	var allies := []
	for id in G.s.team:
		if G.s.heroes.has(id):
			var o: Dictionary = G.s.heroes[id]
			allies.append(_make_unit(id, o.lvl, o.stars, 0))
	# танки вперёд
	allies.sort_custom(func(a, b): return (0 if a.role == "tank" else 1) < (0 if b.role == "tank" else 1))
	var enemies := []
	for e in cfg.enemies:
		enemies.append(_make_unit(e.id, int(e.lvl), int(e.stars), 1, e.get("boss", false)))
	_place(allies, 0)
	_place(enemies, 1)
	units = allies + enemies


func _place(list: Array, side: int) -> void:
	var w := vs.x
	var front_y: float
	var back_y: float
	if side == 1:
		back_y = vs.y * 0.09
		front_y = vs.y * 0.255
	else:
		front_y = vs.y * 0.465
		back_y = vs.y * 0.63
	for i in list.size():
		var u: Dictionary = list[i]
		u.slot = i
		var pos: Vector2
		if i < 2:
			pos = Vector2(w * (0.34 if i == 0 else 0.66), front_y)
		else:
			pos = Vector2(w * [0.18, 0.5, 0.82][i - 2], back_y)
		var v: Control = UnitView.new()
		v.setup(u)
		v.position = pos - Vector2(UnitView.W / 2.0, 0)
		if u.boss:
			v.scale = Vector2(1.18, 1.18)
		v.set_meta("home", v.position)
		v.tapped.connect(_on_unit_tapped.bind(u))
		field.add_child(v)
		u.view = v


func _center(u: Dictionary) -> Vector2:
	var v: Control = u.view
	return v.position + Vector2(UnitView.W / 2.0, 95) * v.scale


func _alive(side: int) -> Array:
	return units.filter(func(x): return x.alive and x.side == side)


func _on_unit_tapped(u: Dictionary) -> void:
	if over or u.side != 0 or not u.alive:
		return
	if u.energy < 100:
		UI.float_text(fx, _center(u), "%d%%" % int(u.energy), UI.CYAN, 24, 0.5, 30)
		return
	if auto:
		UI.toast(L.t("Выключи АВТО, чтобы кастовать ульты вручную"), UI.GOLD)
		return
	if not ult_queue.has(u):
		ult_queue.append(u)
		UI.float_text(fx, _center(u), "ULT!", UI.GOLD, 34, 0.5, 40)


# ---------------- основной цикл ----------------
func _intro() -> void:
	await get_tree().process_frame
	var l := UI.title("READY?", 90, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.size = Vector2(vs.x, 120)
	l.position = Vector2(0, vs.y * 0.4)
	l.pivot_offset = l.size / 2
	fx.add_child(l)
	l.scale = Vector2(2, 2)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		l.text = "GO!"
		Sfx.play("legend", 1.5))
	tw.tween_interval(0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)
	await tw.finished
	_loop()


func _loop() -> void:
	while not over:
		if not ult_queue.is_empty():
			var q: Dictionary = ult_queue.pop_front()
			if q.alive and q.energy >= 100:
				await _cast_ult(q, true)
				if _check_end():
					return
			continue
		var u := _next_actor()
		if u.is_empty():
			_finish(false)
			return
		await _take_turn(u)
		actions += 1
		if actions % maxi(1, units.filter(func(x): return x.alive).size()) == 0:
			round_n += 1
		_refresh_hud()
		if _check_end():
			return
		if cfg.get("mode", "") == "boss" and actions >= BOSS_ACTIONS:
			_finish(true)
			return


func _next_actor() -> Dictionary:
	var best := {}
	var best_t := INF
	for u in units:
		if not u.alive:
			continue
		var t: float = (1000.0 - u.tm) / maxf(1.0, u.spd)
		if t < best_t:
			best_t = t
			best = u
	if best.is_empty():
		return best
	for u in units:
		if u.alive:
			u.tm += u.spd * best_t
	best.tm = 0.0
	return best


func _check_end() -> bool:
	if over:
		return true
	if _alive(1).is_empty():
		_finish(true)
		return true
	if _alive(0).is_empty():
		_finish(cfg.get("mode", "") == "boss")
		return true
	return false


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _take_turn(u: Dictionary) -> void:
	# тики баффов
	for b in u.buffs:
		b.turns -= 1
	u.buffs = u.buffs.filter(func(b): return b.turns > 0)
	if u.stun > 0:
		u.stun -= 1
		UI.float_text(fx, _center(u), L.t("СТАН"), Color("ffd84a"), 28, 0.6, 40)
		await _wait(0.35)
		return
	if u.taunt > 0:
		u.taunt -= 1
	if u.energy >= 100 and (u.side == 1 or auto):
		await _cast_ult(u, false)
		return
	await _basic(u)


func _pick_target(att: Dictionary) -> Dictionary:
	var foes := _alive(1 - att.side)
	if foes.is_empty():
		return {}
	var taunters := foes.filter(func(x): return x.taunt > 0)
	if not taunters.is_empty():
		return taunters[randi() % taunters.size()]
	if att.role == "dps" and randf() < 0.4:
		var low: Dictionary = foes[0]
		for f in foes:
			if float(f.hp) / f.maxhp < float(low.hp) / low.maxhp:
				low = f
		return low
	var front := foes.filter(func(x): return x.slot < 2)
	if not front.is_empty() and randf() < 0.7:
		return front[randi() % front.size()]
	return foes[randi() % foes.size()]


func _basic(u: Dictionary) -> void:
	var t := _pick_target(u)
	if t.is_empty():
		return
	var v: Control = u.view
	var home: Vector2 = v.get_meta("home")
	var dir := (_center(t) - _center(u)) * 0.35
	var tw := v.create_tween()
	tw.tween_property(v, "position", home + dir, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	var mult := 1.0
	_deal(u, t, mult)
	u.energy = minf(100.0, u.energy + (30.0 if u.role == "dps" else 25.0))
	if u.role == "sup" and randf() < 0.35:
		# сапорты иногда подлечивают
		var allies := _alive(u.side)
		var low: Dictionary = allies[0]
		for a in allies:
			if float(a.hp) / a.maxhp < float(low.hp) / low.maxhp:
				low = a
		_heal(low, int(u.atk * 0.6))
	var tw2 := v.create_tween()
	tw2.tween_property(v, "position", home, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _wait(0.22)


func _atk_of(u: Dictionary) -> float:
	var m := 1.0
	for b in u.buffs:
		if b.stat == "atk":
			m += b.v
		elif b.stat == "atk_down":
			m -= b.v
	return u.atk * maxf(0.2, m)


func _def_of(u: Dictionary) -> float:
	var m := 1.0
	for b in u.buffs:
		if b.stat == "def_down":
			m -= b.v
	return u.def * maxf(0.1, m)


func _deal(att: Dictionary, tgt: Dictionary, mult: float, force_crit := false) -> int:
	if not tgt.alive:
		return 0
	var a := _atk_of(att)
	var d := _def_of(tgt)
	var k := a / (a + d)
	var fm := DB.faction_mult(att.f, tgt.f)
	var crit := force_crit or randf() < 0.15
	var dmg := int(maxf(1.0, a * mult * k * fm * randf_range(0.92, 1.08) * (1.6 if crit else 1.0) * _enrage()))
	_last_target = tgt
	# щит
	var absorbed := mini(int(tgt.shield), dmg)
	tgt.shield -= absorbed
	var real := dmg - absorbed
	tgt.hp -= real
	att.dmg += dmg
	if att.side == 0:
		total_dmg += dmg
		combo += 1
		max_combo = maxi(max_combo, combo)
		_bump_combo()
	if tgt.immortal:
		boss_dmg += dmg
		tgt.hp = maxi(1, int(tgt.hp))
		if tgt.hp <= 1:
			tgt.hp = tgt.maxhp
	tgt.energy = minf(100.0, tgt.energy + 10.0)
	var pos := _center(tgt) + Vector2(randf_range(-30, 30), randf_range(-40, 0))
	var col := Color.WHITE
	var fs := 32
	var txt := UI.fmt(dmg)
	if crit:
		col = Color("ffd84a")
		fs = 42
		txt = L.t("КРИТ ") + txt
	if fm > 1.0:
		txt += "▲"
	elif fm < 1.0:
		col = col.darkened(0.3)
	if att.side == 1:
		col = Color("ff7777") if not crit else Color("ffaa55")
	UI.float_text(fx, pos, txt, col, fs, 0.8, 70)
	if str(dmg).contains("727"):
		_wysi(pos)
	var ring: Control = Ring.new()
	ring.position = _center(tgt)
	ring.col = DB.faction_color(att.f)
	fx.add_child(ring)
	Sfx.play("hit", randf_range(0.9, 1.15), -4.0)
	var tv: Control = tgt.view
	tv.modulate = Color(3, 3, 3)
	var tw := tv.create_tween()
	tw.tween_property(tv, "modulate", Color.WHITE, 0.2)
	if tgt.hp <= 0:
		_die(tgt)
		if att.side == 0:
			_last_killed = true
	return dmg


func _enrage() -> float:
	if cfg.get("mode", "") == "boss":
		return 1.0
	return 1.0 + maxi(0, round_n - 12) * 0.3


func _wysi(pos: Vector2) -> void:
	Sfx.play("legend", 1.2)
	UI.float_text(fx, pos + Vector2(0, -60), "WYSI", UI.PINK, 70, 1.4, 120)
	UI.toast(L.t("727 В ЦИФРАХ УРОНА! WHEN YOU SEE IT!"), UI.PINK)


func _heal(u: Dictionary, amount: int) -> void:
	if not u.alive:
		return
	var real := mini(amount, u.maxhp - u.hp)
	u.hp += real
	UI.float_text(fx, _center(u) + Vector2(randf_range(-20, 20), 0), "+" + UI.fmt(amount), UI.GREEN, 28, 0.8, 60)


func _die(u: Dictionary) -> void:
	u.alive = false
	u.hp = 0
	u.stun = 0
	u.taunt = 0
	u.shield = 0
	ult_queue.erase(u)
	var v: Control = u.view
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "modulate", Color(0.35, 0.35, 0.35, 0.55), 0.4)
	tw.tween_property(v, "rotation", deg_to_rad(randf_range(-12, 12)), 0.4)
	UI.float_text(fx, _center(u), ["MISS", L.t("ЧОК"), "X", "COMBO BREAK", "RIP"][randi() % 5], Color("ff3355"), 34, 1.0, 50)
	if u.side == 0 and combo > 0:
		combo = 0
		_bump_combo()
		combo_lbl.modulate = UI.RED
		var ctw := combo_lbl.create_tween()
		ctw.tween_property(combo_lbl, "modulate", Color.WHITE, 0.6)
	Sfx.play("miss", 1.3, -6.0)


# ---------------- ульты ----------------
func _cast_ult(u: Dictionary, manual: bool) -> void:
	u.energy = 0.0
	_refresh_hud()
	var h := DB.hero(u.id)
	var ult: Dictionary = h.ult
	await _cinematic(u, ult)
	var q := 1.0
	if u.side == 0:
		var j := 0
		if manual:
			var prev := Engine.time_scale
			Engine.time_scale = 1.0
			var qte: Control = Qte.new()
			qte.color = DB.rarity_color(h.r) if h.r >= 2 else UI.PINK
			add_child(qte)
			j = await qte.done
			Engine.time_scale = prev
		else:
			var r := randf()
			j = 300 if r < 0.65 else (100 if r < 0.92 else 50)
			UI.float_text(fx, _center(u) + Vector2(0, -80), str(j), {300: Color("66ccff"), 100: Color("88ff66"), 50: Color("ffcc33")}[j], 36, 0.6, 30)
		q = {300: 1.5, 100: 1.0, 50: 0.75, 0: 0.5}[j]
		judges[j] += 1
	_last_killed = false
	_last_target = null
	for e in ult.fx:
		if over:
			return
		await _apply_fx(u, e, q)
	_refresh_hud()
	await _wait(0.25)


func _cinematic(u: Dictionary, ult: Dictionary) -> void:
	Sfx.play("ult")
	var mine: bool = u.side == 0
	var accent := UI.PINK if mine else UI.RED
	var band := Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.size = Vector2(vs.x + 200, 250)
	band.position = Vector2(-100, vs.y * 0.35)
	band.clip_contents = true
	fx.add_child(band)
	var bp := PanelContainer.new()
	var bs := UI.sb(UI.hsl(accent.h * 360.0, 0.4, 0.14, 0.96), 0, Color.TRANSPARENT, 0, 0)
	bs.skew = Vector2(0.35, 0)
	bs.border_color = accent
	bs.border_width_top = 5
	bs.border_width_bottom = 5
	bp.add_theme_stylebox_override("panel", bs)
	bp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band.add_child(bp)
	var tri := UI.triangles(UI.hsl(accent.h * 360.0, 0.45, 0.2), 1.5)
	tri.speed = 6.0
	band.add_child(tri)
	var card: Control = UI.hero_card(u.id, u.lvl, u.stars, Vector2(172, 222))
	card.position = Vector2(130 if mine else vs.x - 110, 14)
	band.add_child(card)
	var tx := 330.0 if mine else 130.0
	var nl := UI.label(u.name, 26, UI.LIGHT, true)
	nl.position = Vector2(tx, 30)
	band.add_child(nl)
	var ul := UI.title(ult.name, 42, Color.WHITE)
	ul.position = Vector2(tx, 66)
	band.add_child(ul)
	var sl := UI.title("\"" + ult.shout + "\"", 26, accent)
	sl.position = Vector2(tx, 140)
	band.add_child(sl)
	var from := -vs.x if mine else vs.x
	band.position.x = from - 100
	var tw := band.create_tween()
	tw.tween_property(band, "position:x", -100.0, 0.2).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(band, "position:x", -from - 100, 0.18).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
	tw.tween_callback(band.queue_free)
	await tw.finished
	_flash(Color(1, 1, 1, 0.45))


func _flash(c: Color) -> void:
	var f := ColorRect.new()
	f.color = c
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "modulate:a", 0.0, 0.3)
	tw.tween_callback(f.queue_free)
	UI.shake(field, 16, 0.3)


func _apply_fx(u: Dictionary, e: Dictionary, q: float) -> void:
	var foes := _alive(1 - u.side)
	var allies := _alive(u.side)
	match e.t:
		"nuke":
			var t: Dictionary
			if e.get("back", false):
				var back := foes.filter(func(x): return x.slot >= 2)
				t = back[randi() % back.size()] if not back.is_empty() else _pick_target(u)
			else:
				t = _pick_target(u)
			if t.is_empty():
				return
			if randf() < e.get("miss", 0.0):
				Sfx.play("miss")
				UI.float_text(fx, _center(t), "COMBO BREAK", Color("ff3355"), 44, 1.0, 60)
				_last_target = t
				await _wait(0.3)
				return
			_deal(u, t, e.m * q, e.get("crit", false))
			await _wait(0.3)
		"aoe":
			for t in foes:
				_deal(u, t, e.m * q)
				await _wait(0.06)
			await _wait(0.2)
		"multi":
			for i in int(e.n):
				var alive := _alive(1 - u.side)
				if alive.is_empty():
					break
				_deal(u, alive[randi() % alive.size()], e.m * q)
				await _wait(0.09)
			await _wait(0.15)
		"execute":
			if foes.is_empty():
				return
			var low: Dictionary = foes[0]
			for f in foes:
				if float(f.hp) / f.maxhp < float(low.hp) / low.maxhp:
					low = f
			var bonus := 1.5 if float(low.hp) / low.maxhp < 0.3 else 1.0
			_deal(u, low, e.m * q * bonus, bonus > 1.0)
			await _wait(0.3)
		"reset_on_kill":
			if _last_killed:
				u.energy = 100.0
				UI.float_text(fx, _center(u), L.t("ЕЩЁ РАЗ!"), UI.GOLD, 40, 1.0, 60)
				Sfx.play("coin")
		"heal":
			for a in allies:
				_heal(a, int(_atk_of(u) * e.m * q))
			Sfx.play("coin", 0.8)
			await _wait(0.3)
		"shield":
			for a in allies:
				a.shield += int(_atk_of(u) * e.m * q * 1.5)
				UI.float_text(fx, _center(a), L.t("ЩИТ"), UI.CYAN, 26, 0.7, 40)
			await _wait(0.25)
		"shield_self":
			u.shield += int(_atk_of(u) * e.m * q * 1.5)
			UI.float_text(fx, _center(u), L.t("ЩИТ"), UI.CYAN, 30, 0.7, 40)
			await _wait(0.2)
		"buff_atk":
			for a in allies:
				a.buffs.append({"stat": "atk", "v": e.v * q, "turns": int(e.turns) + 1})
				UI.float_text(fx, _center(a), L.t("АТК ▲"), UI.GREEN, 24, 0.7, 40)
			await _wait(0.2)
		"debuff_def":
			for t in foes:
				t.buffs.append({"stat": "def_down", "v": e.v, "turns": int(e.turns) + 1})
				UI.float_text(fx, _center(t), L.t("ЗАЩ ▼"), UI.RED, 24, 0.7, 40)
			await _wait(0.2)
		"debuff_atk":
			for t in foes:
				t.buffs.append({"stat": "atk_down", "v": e.v, "turns": int(e.turns) + 1})
				UI.float_text(fx, _center(t), L.t("АТК ▼"), UI.RED, 24, 0.7, 40)
			await _wait(0.2)
		"stun":
			var pool := foes.duplicate()
			pool.shuffle()
			for i in mini(int(e.n), pool.size()):
				if pool[i].immortal:
					continue
				pool[i].stun = maxi(pool[i].stun, int(e.turns))
				UI.float_text(fx, _center(pool[i]), L.t("СТАН!"), Color("ffd84a"), 30, 0.8, 40)
			await _wait(0.2)
		"stun_target":
			var lt = _last_target
			if lt is Dictionary and lt.alive and not lt.immortal:
				lt.stun = maxi(lt.stun, int(e.turns))
				UI.float_text(fx, _center(lt), L.t("СТАН!"), Color("ffd84a"), 30, 0.8, 40)
			await _wait(0.2)
		"taunt":
			u.taunt = int(e.turns) + 1
			UI.float_text(fx, _center(u), L.t("ТАУНТ!"), Color("ff9a3c"), 30, 0.8, 40)
			await _wait(0.2)
		"energy":
			for a in allies:
				if a != u:
					a.energy = minf(100.0, a.energy + e.v)
			UI.float_text(fx, _center(u), L.t("+ЭНЕРГИЯ"), UI.CYAN, 26, 0.7, 40)
		"drain_energy":
			for t in foes:
				t.energy = maxf(0.0, t.energy - e.v)
		"revive":
			for a in units:
				if a.side == u.side and not a.alive:
					a.alive = true
					a.hp = int(a.maxhp * e.pct)
					a.tm = 0.0
					var v: Control = a.view
					v.modulate = Color.WHITE
					v.rotation = 0
					UI.float_text(fx, _center(a), L.t("ВОСКРЕС!"), UI.GOLD, 32, 1.0, 50)
			await _wait(0.3)
		"cleanse":
			for a in allies:
				a.stun = 0
				a.buffs = a.buffs.filter(func(b): return b.stat == "atk")
			UI.float_text(fx, _center(u), L.t("ОЧИЩЕНИЕ"), Color.WHITE, 26, 0.7, 40)


# ---------------- финал ----------------
func _finish(win: bool) -> void:
	if over:
		return
	over = true
	Engine.time_scale = 1.0
	ult_queue.clear()
	await _wait(0.5)
	var allies := units.filter(func(x): return x.side == 0)
	var deaths := allies.filter(func(x): return not x.alive).size()
	var hp_sum := 0.0
	for a in allies:
		hp_sum += float(a.hp) / a.maxhp
	var hp_avg := hp_sum / maxi(1, allies.size())
	var grade := "D"
	if win:
		if deaths == 0 and hp_avg > 0.8:
			grade = "SS"
		elif deaths == 0:
			grade = "S"
		elif deaths <= 1:
			grade = "A"
		elif deaths <= 3:
			grade = "B"
		else:
			grade = "C"
	var mvp: Dictionary = allies[0] if not allies.is_empty() else {}
	for a in allies:
		if a.dmg > mvp.dmg:
			mvp = a
	G.quest_add("battle")
	if cfg.get("mode", "") != "boss":
		G.medal("first_win" if win else "first_loss")
		if win and grade == "SS":
			G.medal("ss")
	var info := {"grade": grade, "boss_dmg": boss_dmg, "deaths": deaths}
	var reward: Dictionary = {}
	if cfg.has("on_end"):
		var r = cfg.on_end.call(win, info)
		if r is Dictionary:
			reward = r
	_show_result(win, grade, mvp, reward)


func _show_result(win: bool, grade: String, mvp: Dictionary, reward: Dictionary) -> void:
	Sfx.play("win" if win else "lose")
	var boss_mode: bool = cfg.get("mode", "") == "boss"
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(UI.BG6.r, UI.BG6.g, UI.BG6.b, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var gcol: Color = UI.GRADE.get(grade, UI.RED)
	var tri := UI.triangles(UI.hsl(gcol.h * 360.0, 0.3, 0.1), 0.6)
	tri.modulate.a = 0.7
	root.add_child(tri)
	var v := UI.vbox(14)
	var sc := UI.scroll(UI.margin(v, 22, 30))
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_bottom = -96
	root.add_child(sc)
	var head := UI.title(L.t("ПОБЕДА") if win else (L.t("БОЙ ОКОНЧЕН") if boss_mode else L.t("ПОРАЖЕНИЕ")), 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(head)
	var sub: String = "FULL COMBO" if win and grade in ["SS", "S"] else ("CLEAR" if win else ["CHOKE 99.9%", "COMBO BREAK", "FAILED", "UNRANKED"][randi() % 4])
	if boss_mode:
		sub = L.t("урон по боссу")
	v.add_child(UI.label(cfg.get("title", ""), 16, UI.LIGHT, true, HORIZONTAL_ALIGNMENT_CENTER))
	# кольцо ранга
	var frac: float = {"SS": 1.0, "S": 0.965, "A": 0.92, "B": 0.85, "C": 0.75}.get(grade, 0.45)
	var rc := CenterContainer.new()
	rc.add_child(UI.rank_circle(grade if not boss_mode else ("S" if boss_dmg > 0 else "D"), frac, 300))
	v.add_child(rc)
	v.add_child(UI.chip(sub, gcol if win else UI.RED, 20))
	v.get_child(v.get_child_count() - 1).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# счёт
	var score := UI.title(UI.fmt_sep(boss_dmg if boss_mode else total_dmg), 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(score)
	# статистика как на экране результатов
	var tot: int = judges[300] + judges[100] + judges[50] + judges[0]
	var acc := 100.0
	if tot > 0:
		acc = 100.0 * (judges[300] * 300 + judges[100] * 100 + judges[50] * 50) / (tot * 300.0)
	var sp := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
	var sg := UI.hbox(24)
	sg.alignment = BoxContainer.ALIGNMENT_CENTER
	sg.add_child(UI.stat(L.t("ТОЧНОСТЬ"), "%.2f%%" % acc))
	sg.add_child(UI.stat(L.t("МАКС. КОМБО"), "%dx" % max_combo))
	sg.add_child(UI.stat("300", str(judges[300]), Color("66ccff")))
	sg.add_child(UI.stat("100", str(judges[100]), Color("88da20")))
	sg.add_child(UI.stat("50", str(judges[50]), Color("ffcc22")))
	sg.add_child(UI.stat("X", str(judges[0]), UI.RED))
	sp.add_child(sg)
	v.add_child(sp)
	if not mvp.is_empty():
		var mp := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 12)
		var mh := UI.hbox(14)
		var c: Control = UI.hero_card(mvp.id, mvp.lvl, mvp.stars, Vector2(90, 116))
		mh.add_child(c)
		var mv := UI.vbox(2)
		mv.add_child(UI.chip("MVP", UI.YELLOW, 15))
		mv.add_child(UI.label(mvp.name, 24, Color.WHITE, true))
		mv.add_child(UI.label(L.t("урон ") + UI.fmt_sep(mvp.dmg), 17, UI.LIGHT))
		mh.add_child(mv)
		mh.add_child(UI.spacer())
		if not reward.is_empty():
			var rv := UI.vbox(2)
			rv.add_child(UI.label(L.t("НАГРАДА"), 14, UI.LIGHT, true, HORIZONTAL_ALIGNMENT_RIGHT))
			rv.add_child(UI.res_row(reward, 20, 26))
			mh.add_child(rv)
		mp.add_child(mh)
		v.add_child(mp)
	if not win and not boss_mode:
		v.add_child(UI.wrap_label([L.t("Совет: прокачай героев или призови новых."), L.t("Совет: выключи AT и попадай по кружкам - x1.5 урона ульты."),
			L.t("Совет: аим бьёт тех, тех бьёт стрим, стрим бьёт аим."), L.t("Совет: EXPERT-герои не падают с неба. Они падают с подписки.")][randi() % 4], 18, UI.LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	# футер
	var foot := PanelContainer.new()
	foot.add_theme_stylebox_override("panel", UI.sb(UI.BG6, 0, Color.TRANSPARENT, 0, 12))
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -96
	root.add_child(foot)
	var row := UI.hbox(10)
	foot.add_child(row)
	if win and not reward.is_empty():
		var x2 := UI.button(UI.IC.youtube + L.t("  x2 НАГРАДА"), UI.YT_RED, Vector2(0, 70), 19)
		x2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		x2.pressed.connect(func():
			x2.disabled = true
			UI.main.ads.offer_ad(L.t("Удвоение награды за бой"), func():
				G.add(reward)
				UI.reward_popup(reward, L.t("x2 НАГРАДА"))))
		row.add_child(x2)
	if not win and not boss_mode:
		var up := UI.button(UI.IC.up + L.t("  ПРОКАЧКА"), UI.BG2, Vector2(0, 70), 19)
		up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		up.pressed.connect(func():
			_close()
			UI.main.show_screen("heroes"))
		row.add_child(up)
	var ok := UI.button(L.t("ДАЛЕЕ  ") + UI.IC.right, UI.PINK, Vector2(0, 70), 21)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(_close)
	row.add_child(ok)
	root.modulate.a = 0
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.3)
	score.pivot_offset = Vector2(300, 30)


func _close() -> void:
	Engine.time_scale = 1.0
	if cfg.has("on_close"):
		cfg.on_close.call()
	UI.main.refresh_screen()
	queue_free()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
