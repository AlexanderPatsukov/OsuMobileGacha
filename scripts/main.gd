extends Control
## Корневая сцена: топбар, нижняя навигация, переключение экранов, оверлеи.

signal app_focus(focused: bool)
signal chat_added(msg: Array)

const BgScript = preload("res://scripts/bg.gd")
const AdsScript = preload("res://scripts/ads.gd")
const BattleScript = preload("res://scripts/battle.gd")
const LoadingScript = preload("res://scripts/loading.gd")
const F = preload("res://scripts/features.gd")
const Story = preload("res://scripts/story.gd")
const CD = preload("res://scripts/chat_data.gd")
const Welcome = preload("res://scripts/welcome.gd")
const SCREENS := {
	"heroes": preload("res://scripts/screens/heroes.gd"),
	"summon": preload("res://scripts/screens/summon.gd"),
	"home": preload("res://scripts/screens/home.gd"),
	"campaign": preload("res://scripts/screens/campaign.gd"),
	"shop": preload("res://scripts/screens/shop.gd"),
}
const NAV := [["heroes", "ГЕРОИ", "\uf0c0", Color("66ccff")], ["summon", "ПРИЗЫВ", "\uf522", Color("ff66aa")], ["home", "МЕНЮ", "\uf111", Color("aa88ff")],
	["campaign", "КАМПАНИЯ", "\uf279", Color("ffcc22")], ["shop", "ДОНАТ", "\uf004", Color("b3d944")]]

var ads: Node
var content: Control
var current := ""
var screen: Control
var nav_btns := {}
var nav_badges := {}
var res_labels := {}
var name_lbl: Label
var vip_chip: PanelContainer
var avatar_holder: CenterContainer
var _avatar_id := ""
var lvl_lbl: Label
var ticker: Label
var online_lbl: Label
var battle_layer: CanvasLayer
var focused := true
var _ticker_x := 0.0
var _online := 72727
var chat_log: Array = []  # [ник, текст, vip, свой?, канал]
var _chat_next := 2
var _spam_t := 0
var _medal_queue: Array = []
var _medal_showing := false
var _covered := false
var _under: Array = []  # фон + интерфейс: прячем, когда сверху непрозрачный полноэкранный слой


func _ready() -> void:
	UI.main = self
	# самый первый запуск: сначала язык, потом сцена пересобирается уже на нём
	if String(G.s.get("lang", "")) == "":
		set_process(false)
		Welcome.language_screen(self, func(code: String): Welcome.apply_language(code, false))
		return
	UI.preload_portraits()
	var bg: Control = BgScript.new()
	bg.base = UI.BG5
	bg.density = 0.8
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := UI.vbox(0)
	_under = [bg, root]
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.add_child(_build_topbar())
	root.add_child(_build_ticker())
	content = Control.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.clip_contents = true
	root.add_child(content)
	root.add_child(_build_nav())

	battle_layer = CanvasLayer.new()
	battle_layer.layer = 20
	add_child(battle_layer)
	var ol := CanvasLayer.new()
	ol.layer = 50
	add_child(ol)
	UI.overlay = Control.new()
	UI.overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.overlay.theme = UI.theme
	ol.add_child(UI.overlay)

	ads = AdsScript.new()
	add_child(ads)

	G.changed.connect(_refresh_top)
	G.medal_unlocked.connect(func(m): _medal_queue.append(m))
	G.heroes_changed.connect(_refresh_top)
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)

	for i in 10:
		_bot_chat("", "#russian" if i % 3 else "")
	show_screen("home")
	_refresh_top()
	_new_ticker()

	# смена языка из профиля: без фейковой загрузки и утренних попапов
	if G.has_meta("quick_reload"):
		G.remove_meta("quick_reload")
		return
	var loading: Control = LoadingScript.new()
	UI.overlay.add_child(loading)
	loading.finished.connect(_after_loading)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		app_focus.emit(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		app_focus.emit(true)


func _process(delta: float) -> void:
	_update_cover()
	if ticker:
		_ticker_x -= 130 * delta
		ticker.position.x = _ticker_x + 70
		if _ticker_x < -ticker.size.x:
			_new_ticker()


## Под боем / призывом / полноэкранными оверлеями главный интерфейс не виден - не тратим на него кадр.
func _update_cover() -> void:
	var covered := battle_layer.get_child_count() > 0
	if not covered:
		for c in UI.overlay.get_children():
			if c.has_meta("opaque") and c.visible and not c.is_queued_for_deletion() and c.modulate.a > 0.99 and absf(c.position.x) < 1.0:
				covered = true
				break
	_covered = covered
	if _under[0].visible == covered:
		for n in _under:
			n.visible = not covered
	# медали показываем, когда закончились бой/призыв/загрузка и катсцены
	if not covered and not _medal_showing and not _medal_queue.is_empty() and not _holds_medals():
		_medal_showing = true
		var mp: Control = F.medal_unlock(_medal_queue.pop_front())
		mp.tree_exited.connect(func(): _medal_showing = false)


func _holds_medals() -> bool:
	for c in UI.overlay.get_children():
		if c.has_meta("hold_medals") and c.visible and not c.is_queued_for_deletion():
			return true
	return false


func _new_ticker() -> void:
	var tpl: String = L.t(DB.TICKER_TEMPLATES[randi() % DB.TICKER_TEMPLATES.size()])
	ticker.text = tpl % DB.random_nick() + L.t("   •   Сервер RU-727 работает стабильно (почти)")
	_ticker_x = size.x if size.x > 0 else 720


func _tick() -> void:
	G.update_energy()
	_online = clampi(_online + randi_range(-150, 170), 60000, 99999)
	online_lbl.text = L.t("%s онлайн") % _fmt_spaces(_online)
	_refresh_badges()
	_chat_next -= 1
	if _chat_next <= 0:
		_chat_next = randi_range(2, 6)
		_bot_chat()
	_spam_t += 1
	var tm := Time.get_time_dict_from_system()
	if tm.minute == 27 and (tm.hour == 7 or tm.hour == 19):
		G.medal("wysi_time")
	if _spam_t >= 140 and current == "home" and UI.overlay.get_child_count() == 0 and battle_layer.get_child_count() == 0:
		_spam_t = 0
		_random_spam()
	if screen and screen.has_method("tick"):
		screen.tick()


func _pick_channel() -> String:
	var x := randi() % 100
	for i in CD.CHANNELS.size():
		x -= CD.CHANNEL_WEIGHTS[i]
		if x < 0:
			return CD.CHANNELS[i]
	return "#russian"


var _recent_lines: Array = []
var _last_thread := -1


func _channel_line(chan: String) -> String:
	var pool: Array
	match chan:
		"#osu":
			pool = CD.OSU
		"#lobby":
			pool = CD.LOBBY
		"#nekorezka":
			pool = CD.NEKOREZKA
		_:
			pool = DB.CHAT_LINES if randf() < 0.4 else CD.RUSSIAN
	# не повторяем недавние фразы
	var line: String = pool.pick_random()
	for i in 6:
		if not line in _recent_lines:
			break
		line = pool.pick_random()
	_recent_lines.append(line)
	if _recent_lines.size() > 25:
		_recent_lines.pop_front()
	return L.t(line)


func _bot_chat(text := "", chan := "") -> void:
	if text == "":
		var r := randf()
		if r < 0.07:
			# BanchoBot объявляет чужие выбивания
			var tpl: String = L.t(DB.TICKER_TEMPLATES.pick_random())
			_push_chat(["BanchoBot", tpl % DB.random_nick(), 10, false, "#russian"])
			return
		if r < 0.2:
			var ti := randi() % CD.THREADS.size()
			if ti == _last_thread:
				ti = (ti + 1) % CD.THREADS.size()
			_last_thread = ti
			_bot_thread(CD.THREADS[ti])
			return
	if chan == "":
		chan = _pick_channel()
	var msg := [DB.random_nick(), text if text != "" else _channel_line(chan), randi_range(0, 10), false, chan]
	_push_chat(msg)


## Переписка: два бота по очереди отвечают друг другу.
func _bot_thread(lines: Array) -> void:
	var nicks := [DB.random_nick(), DB.random_nick()]
	var vips := [randi_range(0, 10), randi_range(0, 10)]
	for i in lines.size():
		if i > 0:
			await get_tree().create_timer(randf_range(1.5, 3.5)).timeout
		_push_chat([nicks[i % 2], L.t(lines[i]), vips[i % 2], false, "#russian"])


func _push_chat(msg: Array) -> void:
	chat_log.append(msg)
	if chat_log.size() > 60:
		chat_log.pop_front()
	chat_added.emit(msg)


func post_chat(text: String, chan := "#russian") -> void:
	_push_chat([G.s.name, text, G.vip_level(), true, chan])
	await get_tree().create_timer(randf_range(1.0, 2.5)).timeout
	# ответ по ключевому слову, иначе общий
	var low := text.to_lower()
	var reply := ""
	for k in CD.KEYWORDS:
		if k in low or L.t(k) in low:
			reply = L.t(String(CD.KEYWORDS[k].pick_random())).replace("{name}", G.s.name)
			break
	if reply == "":
		var tpl: String = L.t(DB.CHAT_REPLIES[randi() % DB.CHAT_REPLIES.size()])
		reply = tpl % G.s.name
	_bot_chat(reply, chan)
	# иногда подключается второй
	if randf() < 0.35:
		await get_tree().create_timer(randf_range(1.0, 2.5)).timeout
		_bot_chat(String(["+", L.t("согл"), L.t("ахахах"), L.t("база"), L.t("кринж"), "WYSI", L.t("чел..."), L.t("реально")].pick_random()), chan)


func _fmt_spaces(n: int) -> String:
	var s := str(n)
	if s.length() > 3:
		s = s.substr(0, s.length() - 3) + " " + s.substr(s.length() - 3)
	return s


# ---------------- верх (тулбар как в lazer) ----------------
func _build_topbar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.sb(UI.BG6, 0, Color.TRANSPARENT, 0, 10))
	p.custom_minimum_size.y = 80
	var h := UI.hbox(8)
	p.add_child(h)
	# профиль
	var prof := Button.new()
	prof.flat = true
	prof.custom_minimum_size = Vector2(236, 66)
	for k in ["normal", "hover", "pressed", "focus"]:
		var st := UI.sb(UI.BG4 if k != "normal" else Color(0, 0, 0, 0), 10, Color.TRANSPARENT, 0, 0)
		prof.add_theme_stylebox_override(k, st)
	prof.pressed.connect(_open_profile)
	h.add_child(prof)
	var ph := UI.hbox(10)
	ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof.add_child(ph)
	avatar_holder = CenterContainer.new()
	avatar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(avatar_holder)
	var pv := UI.vbox(2)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_child(pv)
	name_lbl = UI.label("", 20, Color.WHITE, true)
	name_lbl.clip_text = true
	name_lbl.custom_minimum_size.x = 150
	pv.add_child(name_lbl)
	var ph2 := UI.hbox(6)
	ph2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vip_chip = UI.chip("VIP 0", UI.YELLOW, 14)
	ph2.add_child(vip_chip)
	lvl_lbl = UI.label("", 15, UI.LIGHT, true)
	ph2.add_child(lvl_lbl)
	pv.add_child(ph2)
	h.add_child(UI.spacer())
	# валюты
	for k in ["pp", "gems", "energy"]:
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UI.sb(UI.BG4, 99, Color.TRANSPARENT, 0, 6))
		var ph3 := UI.hbox(4)
		pill.add_child(ph3)
		ph3.add_child(UI.icon(k, 28))
		var l := UI.label("0", 18, Color.WHITE, true)
		l.custom_minimum_size.x = 62
		ph3.add_child(l)
		res_labels[k] = l
		var plus := Button.new()
		plus.text = UI.IC.plus
		plus.add_theme_font_override("font", UI.font_icon)
		plus.add_theme_font_size_override("font_size", 13)
		plus.custom_minimum_size = Vector2(28, 28)
		for st in ["normal", "hover", "pressed"]:
			plus.add_theme_stylebox_override(st, UI.sb(UI.PINK if st != "hover" else UI.PINK.lightened(0.15), 99, Color.TRANSPARENT, 0, 0))
		plus.pressed.connect(_on_plus.bind(k))
		var pc := CenterContainer.new()
		pc.add_child(plus)
		ph3.add_child(pc)
		var cc := CenterContainer.new()
		cc.add_child(pill)
		h.add_child(cc)
	return p


func _build_ticker() -> Control:
	var p := Control.new()
	p.custom_minimum_size.y = 32
	p.clip_contents = true
	var bgc := ColorRect.new()
	bgc.color = UI.BG5
	bgc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(bgc)
	var line := ColorRect.new()
	line.color = Color(UI.PINK.r, UI.PINK.g, UI.PINK.b, 0.5)
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_top = -2
	p.add_child(line)
	ticker = UI.label("", 16, UI.LIGHT, true)
	ticker.position = Vector2(720, 4)
	p.add_child(ticker)
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", UI.sb(UI.BG6, 0, Color.TRANSPARENT, 0, 10))
	p.add_child(op)
	var oh := UI.hbox(6)
	op.add_child(oh)
	oh.add_child(UI.icon_label(UI.IC.circle, 10, Color("88da20")))
	online_lbl = UI.label(L.t("72 727 онлайн"), 15, Color.WHITE, true)
	oh.add_child(online_lbl)
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", UI.sb(UI.BG5, 0, Color.TRANSPARENT, 0, 6))
	lp.add_child(UI.chip("LIVE", UI.PINK, 13))
	p.add_child(lp)
	p.resized.connect(func():
		op.position = Vector2(p.size.x - op.size.x, 0)
		op.size.y = p.size.y - 2
		lp.size.y = p.size.y - 2)
	return p


func _refresh_top() -> void:
	res_labels.pp.text = UI.fmt(int(G.s.pp))
	res_labels.gems.text = UI.fmt(int(G.s.gems))
	res_labels.energy.text = "%d/%d" % [int(G.s.energy), G.ENERGY_MAX]
	name_lbl.text = G.s.name + (" [DEV]" if G.dev_mode else "")
	(vip_chip.get_child(0) as Label).text = "VIP %d" % G.vip_level()
	lvl_lbl.text = UI.IC.fist + " " + UI.fmt(G.team_power())
	var best: String = G.sorted_heroes()[0] if not G.s.heroes.is_empty() else "pippi"
	if best != _avatar_id:
		_avatar_id = best
		for c in avatar_holder.get_children():
			c.queue_free()
		var av: Control = UI.hero_card(best, 1, 1, Vector2(56, 56))
		av.show_name = false
		av.show_level = false
		av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar_holder.add_child(av)
	_refresh_badges()


func _on_plus(k: String) -> void:
	match k:
		"pp":
			ads.offer_ad(L.t("Быстрый AFK: +2 часа AFK-награды"), func():
				var r := G.afk_fast()
				UI.reward_popup(r))
		"gems":
			show_screen("shop")
		"energy":
			ads.offer_ad(L.t("+30 энергии (батарейка планшета)"), func():
				G.add({"energy": 30})
				UI.reward_popup({"energy": 30}))


# ---------------- низ (футер как в song select) ----------------
func _build_nav() -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size.y = 100
	var bgp := ColorRect.new()
	bgp.color = UI.BG6
	bgp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(bgp)
	var h := UI.hbox(8)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -14
	h.offset_top = 10
	h.offset_bottom = -12
	wrap.add_child(h)
	for n in NAV:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_screen.bind(n[0]))
		b.pressed.connect(func(): Sfx.play("click"))
		b.mouse_entered.connect(func(): Sfx.play("hover", 1.0, -14.0))
		h.add_child(b)
		nav_btns[n[0]] = b
		var v := UI.vbox(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var il := UI.icon_label(n[2], 26, Color.WHITE)
		v.add_child(il)
		var tl := UI.label(n[1], 14, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(tl)
		b.add_child(v)
		b.set_meta("parts", [il, tl])
		var bp := UI.chip("!", UI.PINK, 13)
		bp.position = Vector2(10, -8)
		bp.visible = false
		b.add_child(bp)
		nav_badges[n[0]] = bp
	return wrap


func _refresh_badges() -> void:
	if nav_badges.is_empty():
		return
	nav_badges.summon.visible = int(G.s.tickets) > 0 or int(G.s.gems) >= G.SUMMON_COST or int(G.s.t727) > 0
	nav_badges.home.visible = G.quest_ready_count() > 0 or G.afk_pending().sec > 3600
	nav_badges.shop.visible = not bool(G.s.subscribed)
	nav_badges.campaign.visible = int(G.s.energy) >= G.STAGE_COST
	var any_up := false
	for id in G.s.heroes:
		var o: Dictionary = G.s.heroes[id]
		if int(o.copies) >= int(o.stars) and int(o.stars) < G.MAX_STARS:
			any_up = true
			break
	nav_badges.heroes.visible = any_up


func show_screen(id: String) -> void:
	if screen:
		screen.queue_free()
	current = id
	screen = SCREENS[id].new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.add_child(screen)
	for n in NAV:
		var k: String = n[0]
		var active: bool = k == id
		var b: Button = nav_btns[k]
		var col: Color = n[3]
		for st in ["normal", "hover", "pressed", "focus"]:
			var s := UI.sb(col.darkened(0.1) if active else UI.BG4, 8, Color.TRANSPARENT, 0, 0)
			s.skew = Vector2(UI.SHEAR, 0)
			if not active:
				s.border_color = col
				s.border_width_top = 4
				if st == "hover":
					s.bg_color = UI.BG3
			b.add_theme_stylebox_override(st, s)
		var parts: Array = b.get_meta("parts")
		var fg := UI.BG5 if UI.is_light(col) else Color.WHITE
		(parts[0] as Label).add_theme_color_override("font_color", fg if active else col)
		(parts[1] as Label).add_theme_color_override("font_color", fg if active else UI.LIGHT)
	screen.modulate.a = 0
	screen.position.y = 30
	var tw := screen.create_tween().set_parallel()
	tw.tween_property(screen, "modulate:a", 1.0, 0.18)
	tw.tween_property(screen, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	# Pippi объясняет экран при первом заходе (после вступления)
	if Story.seen("tut_intro"):
		Story.once("tut_" + id)


func refresh_screen() -> void:
	show_screen(current)


# ---------------- бой ----------------
## cfg: {mode, enemies:[{id,lvl,stars,boss?}], title, on_end: Callable(win:bool, info:Dictionary)}
func start_battle(cfg: Dictionary) -> void:
	var b: Control = BattleScript.new()
	b.cfg = cfg
	b.theme = UI.theme
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# окна (башня, вторая арена от двойного тапа и т.п.) лежат выше слоя боя и закрыли бы его:
	# прячем их на время боя и возвращаем после. Пуши, звонки и медали появятся уже поверх.
	var hidden: Array = []
	for c in UI.overlay.get_children():
		if c is CanvasItem and c.visible and not c.is_queued_for_deletion():
			c.visible = false
			hidden.append(c)
	b.tree_exited.connect(func():
		for c in hidden:
			if is_instance_valid(c) and not c.is_queued_for_deletion():
				c.visible = true)
	battle_layer.add_child(b)


# ---------------- профиль ----------------
func _open_profile() -> void:
	var v := UI.vbox(14)
	v.add_child(UI.label(L.t("Ник:"), 22, Color.WHITE, true))
	var le := LineEdit.new()
	le.text = G.s.name
	le.max_length = 20
	le.custom_minimum_size.y = 60
	le.add_theme_font_size_override("font_size", 24)
	v.add_child(le)
	v.add_child(UI.label(L.t("Сервер: RU-727   ID: %d") % (absi(hash(G.s.name)) % 9000000 + 1000000), 20, Color(1, 1, 1, 0.7)))
	v.add_child(UI.label(L.t("Всего призывов: %d   Реклам: %d") % [int(G.s.pulls), int(G.s.ads_total)], 20, Color(1, 1, 1, 0.7)))
	v.add_child(UI.label(L.t("Рейтинг арены: %d   Башня: этаж %d") % [int(G.s.arena_rating), int(G.s.tower)], 20, Color(1, 1, 1, 0.7)))
	var md := UI.button(UI.IC.medal + L.t("  МЕДАЛИ  %d / %d") % [G.s.medals.size(), G.MEDALS.size()], UI.YELLOW, Vector2(0, 60), 20)
	md.pressed.connect(func(): F.medals())
	v.add_child(md)
	var snd := CheckButton.new()
	snd.text = L.t("Звук")
	snd.button_pressed = G.s.sound
	snd.add_theme_font_size_override("font_size", 22)
	snd.toggled.connect(func(on): G.s.sound = on; G.save())
	v.add_child(snd)
	var lang_b := UI.button(UI.IC.chat + "  " + L.t("Язык") + ": " + ("Русский" if L.lang == "ru" else "English"), UI.BG3, Vector2(0, 56), 20)
	lang_b.pressed.connect(func(): Welcome.language_popup())
	v.add_child(lang_b)
	var ver := UI.button(L.t("Версия 7.27.0 (build 727)"), UI.BG3, Vector2(0, 50), 18)
	var taps := [0]
	ver.pressed.connect(func():
		taps[0] += 1
		if taps[0] >= 7:
			taps[0] = 0
			G.dev_mode = not G.dev_mode
			if G.dev_mode:
				G.medal("dev")
				G.add({"pp": 7_270_000, "gems": 727_000, "hc": 727_000, "tickets": 100, "energy": 600})
			UI.toast(L.t("Режим разработчика: ") + (L.t("ВКЛ (бесконечные ресурсы)") if G.dev_mode else L.t("ВЫКЛ")), UI.GOLD)
			_refresh_top())
	v.add_child(ver)
	var reset := UI.button(L.t("Сбросить прогресс"), UI.RED, Vector2(0, 54), 20)
	var do_reset := func():
		G.reset_save()
	reset.pressed.connect(func():
		UI.confirm(L.t("Точно?"), L.t("Удалить вообще всё? Герои, ник, язык, настройки, скины, медали и просмотренный сюжет. Игра начнётся с нуля, как в первый раз."), L.t("Удалить"), do_reset, UI.RED))
	v.add_child(reset)
	UI.popup(L.t("ПРОФИЛЬ"), v, [[L.t("Сохранить"), UI.GREEN, func():
		var t := le.text.strip_edges()
		if t != "":
			G.s.name = t
			G.save()
			_refresh_top()]])


# ---------------- после загрузки ----------------
func _after_loading() -> void:
	if not G.s.seen_intro:
		G.s.seen_intro = true
		G.save()
		await _wait_popup(Welcome.nickname_popup())
		await _wait_popup(tos_popup())
	if not Story.seen("tut_intro"):
		await _wait_popup(Story.play("tut_intro"))
	await _wait_popup(_daily_login_popup())
	if not G.s.subscribed:
		await _wait_popup(ads.special_offer_popup())


# ---------------- пользовательское соглашение ----------------
const TOS := [
	["1.", "Игрок обязуется донатить. Отсутствие собственных денег не освобождает его от этой обязанности: деньги мамы тоже считаются."],
	["2.", "Игрок обязуется смотреть рекламу. Каждый день. Со звуком. Не сворачивая."],
	["3.", "Игрок безвозмездно и бессрочно передаёт права на свою душу ООО \"NEKOREZKA Games\". Душа возврату и обмену не подлежит, в том числе после анранка карты."],
	["4.", "Игрок обязуется каждый день выполнять дейлики, чтобы богатый азиат, задонативший $72 727, мог спокойно попустить его на арене."],
	["5.", "Игрок признаёт, что mrekk играет лучше него. Навсегда."],
	["6.", "Пропуск ежедневного входа карается личным письмом от peppy."],
	["7.", "Запрещено: жаловаться на pp-реворк, писать \"ez\" в #russian, играть на мышке без уважения."],
	["8.", "Подписка на канал NEKOREZKA является добровольно-обязательной."],
	["9.", "Администрация вправе в любой момент понерфить вашего любимого героя без объяснения причин."],
	["7.27", "Отказ от соглашения считается согласием."],
]
const TOS_REFUSE := [
	["ТОЧНО НЕ ПРИНИМАЮ", "Отказ невозможен. См. пункт 7.27"],
	["НУ ПОЖАЛУЙСТА", "Ваш отказ передан богатому азиату. Он смеётся."],
	["", "Отказ засчитан как согласие (п. 7.27). Спасибо!"],
]


func tos_popup() -> Control:
	var v := UI.vbox(10)
	v.add_child(UI.wrap_label(L.t("Перед началом игры примите соглашение. Его никто не читает, мы знаем."), 18, UI.LIGHT, HORIZONTAL_ALIGNMENT_CENTER))
	var lv := UI.vbox(12)
	for c in TOS:
		var h := UI.hbox(10)
		var n := UI.label(c[0], 19, UI.PINK, true)
		n.custom_minimum_size.x = 54
		n.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		n.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(n)
		var t := UI.wrap_label(c[1], 19, UI.CONTENT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		lv.add_child(h)
	lv.add_child(UI.wrap_label(L.t("Нажимая любую кнопку ниже, вы также соглашаетесь с тем, что WYSI. Мелкий шрифт юридически обязывающий."), 13, UI.DIM))
	var box := UI.panel(UI.BG6, 10, Color.TRANSPARENT, 0, 14)
	var sc := UI.scroll(lv)
	sc.custom_minimum_size.y = 480
	box.add_child(sc)
	v.add_child(box)
	var ref := {"n": 0, "root": null}
	ref.root = UI.popup(L.t("ПОЛЬЗОВАТЕЛЬСКОЕ СОГЛАШЕНИЕ"), v, [
		[L.t("ПРИНИМАЮ"), UI.PINK, func(): UI.toast(L.t("Душа успешно передана. Приятной игры!"), UI.PINK, UI.IC.skull)],
		[L.t("НЕ ПРИНИМАЮ"), UI.BG2, func(): _tos_refuse(ref), false],
	], false, 660, UI.IC.skull)
	return ref.root


func _tos_refuse(ref: Dictionary) -> void:
	var step: Array = TOS_REFUSE[mini(ref.n, TOS_REFUSE.size() - 1)]
	ref.n += 1
	Sfx.play("error")
	UI.toast(step[1], UI.RED, UI.IC.skull)
	var root: Control = ref.root
	if not is_instance_valid(root):
		return
	if step[0] == "":
		UI.close_popup(root)
		G.medal("tos3")
		return
	for b in root.find_children("*", "Button", true, false):
		if b.text.begins_with(L.t("НЕ ПРИНИМАЮ")) or b.text == L.t(TOS_REFUSE[0][0]) or b.text == L.t(TOS_REFUSE[1][0]):
			b.text = L.t(step[0])
	var cc := root.find_children("*", "CenterContainer", true, false)
	if not cc.is_empty() and cc[0].get_child_count() > 0:
		UI.shake(cc[0].get_child(0))


func _wait_popup(p) -> void:
	if p is Control and is_instance_valid(p):
		await p.tree_exited


func _daily_login_popup() -> Control:
	var v := UI.vbox(12)
	var idx := int(G.s.login_idx) % 7
	var can_claim: bool = G.s.login_claimed_day != G.today()
	v.add_child(UI.label(L.t("Заходи каждый день - получай награды!"), 20, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in 7:
		var r: Dictionary = G.LOGIN_REWARDS[i]
		var done := i < idx or (i == idx and not can_claim)
		var today_i := i == idx and can_claim
		var cell := UI.panel(UI.PINK.darkened(0.3) if today_i else (Color("2a5a2a") if done else UI.BG3), 12, Color.WHITE if today_i else Color.TRANSPARENT, 3 if today_i else 0, 8)
		cell.custom_minimum_size = Vector2(135, 120)
		var cv := UI.vbox(4)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(UI.label(L.t("День %d") % (i + 1), 18, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
		cv.add_child(UI.res_row(r, 20, 30))
		if done:
			cv.add_child(UI.label(L.t("ПОЛУЧЕНО"), 14, UI.GREEN, true, HORIZONTAL_ALIGNMENT_CENTER))
		cell.add_child(cv)
		grid.add_child(cell)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	v.add_child(gc)
	var btns := []
	if can_claim:
		btns = [[L.t("ЗАБРАТЬ"), UI.GREEN, func():
			G.s.login_idx = int(G.s.login_idx) + 1
			G.s.login_claimed_day = G.today()
			G.add(G.LOGIN_REWARDS[idx])
			UI.reward_popup(G.LOGIN_REWARDS[idx], L.t("ЕЖЕДНЕВНАЯ НАГРАДА"))]]
	else:
		btns = [[L.t("Завтра ещё"), UI.BG3, null]]
	return UI.popup(L.t("ЕЖЕДНЕВНЫЙ ВХОД"), v, btns, true, 640)


# ---------------- мобильный спам ----------------
func _random_spam() -> void:
	match randi() % 3:
		0:
			rate_us_popup()
		1:
			_friend_invite()
		_:
			if not G.s.subscribed:
				ads.special_offer_popup()
			else:
				rate_us_popup()


func rate_us_popup() -> void:
	var v := UI.vbox(14)
	v.add_child(UI.wrap_label(L.t("Тебе нравится osu! LEGENDS?\nОцени нас на 5 звёзд!"), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var row := UI.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var root_ref := [null]
	for i in 5:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 96)
		b.flat = true
		var st := UI.icon("star", 80)
		st.position = Vector2(8, 8)
		b.add_child(st)
		var n := i + 1
		b.pressed.connect(func():
			UI.close_popup(root_ref[0])
			Sfx.play("coin")
			if n == 1:
				G.medal("rate1")
			if n < 5:
				UI.message(L.t("СПАСИБО ЗА 5★!"), L.t("Ты нажал на %d★, но мы уверены, что ты имел в виду 5★.\nОценка 5★ засчитана. Держи 50 гемов.") % n)
			else:
				UI.message(L.t("СПАСИБО ЗА 5★!"), L.t("Ты лучший. Теперь подпишись на NEKOREZKA, раз такой хороший.\nДержи 50 гемов."))
			G.add({"gems": 50}))
		row.add_child(b)
	v.add_child(row)
	root_ref[0] = UI.popup(L.t("ОЦЕНИ ИГРУ"), v, [[L.t("Позже"), UI.BG3, func(): UI.toast(L.t("\"Позже\" не принимается. Мы спросим ещё раз."), UI.GOLD)]])


func _friend_invite() -> void:
	var nick := DB.random_nick()
	var v := UI.vbox(12)
	var h := UI.hbox(12)
	var all := DB.all_summonable()
	h.add_child(UI.hero_card(all[randi() % all.size()], randi_range(20, 120), randi_range(1, 6), Vector2(110, 140)))
	var tv := UI.vbox(4)
	tv.add_child(UI.label(nick, 24, UI.CYAN, true))
	tv.add_child(UI.label(L.t("VIP %d • Мощь %s • в сети") % [randi_range(1, 10), UI.fmt(randi_range(50000, 2000000))], 17, Color(1, 1, 1, 0.7)))
	tv.add_child(UI.wrap_label(L.t("приглашает тебя в пати на клан-босса!"), 20, Color.WHITE))
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	v.add_child(h)
	var accept := func():
		UI.toast(L.t("%s: го, только не чокай") % nick, UI.CYAN)
		preload("res://scripts/popups.gd").clan()
	var decline := func():
		_bot_chat(L.t("@%s кинул меня с клан-боссом, не дружите с ним") % G.s.name)
		UI.toast(L.t("%s обиделся и написал в мировой чат") % nick, UI.RED)
	UI.popup(L.t("ПРИГЛАШЕНИЕ"), v, [[L.t("Отклонить"), UI.BG3, decline], [L.t("Принять"), UI.GREEN, accept]])
