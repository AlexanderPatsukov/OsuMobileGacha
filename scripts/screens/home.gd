extends Control
## Главное меню как в osu!: печенька + плитки меню, AFK-сундук, мини-чат.

const P = preload("res://scripts/popups.gd")
const Cookie = preload("res://scripts/cookie.gd")
const F = preload("res://scripts/features.gd")
const Gear = preload("res://scripts/gear.gd")
const Events = preload("res://scripts/events/events.gd")
const DM = preload("res://scripts/dm.gd")

var afk_lbl: Label
var afk_bar: ProgressBar
var afk_res: HBoxContainer
var chat_box: VBoxContainer
var bubble: Label
var _bubble_t := 0


func _ready() -> void:
	var v := UI.vbox(14)
	var sc := UI.scroll(UI.margin(v, 16))
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sc)

	# --- шапка: мощь + VIP ---
	var top := UI.hbox(10)
	var pw := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
	pw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ph := UI.hbox(12)
	ph.add_child(UI.icon_label(UI.IC.fist, 30, UI.PINK))
	ph.add_child(UI.stat(L.t("МОЩЬ ОТРЯДА"), UI.fmt_sep(G.team_power()), Color.WHITE))
	pw.add_child(ph)
	top.add_child(pw)
	var vipb := UI.button(UI.IC.crown + "  VIP %d" % G.vip_level(), UI.YELLOW, Vector2(220, 0), 22)
	vipb.pressed.connect(func(): P.vip())
	top.add_child(vipb)
	v.add_child(top)

	# --- ивенты: выпадающая панель ---
	v.add_child(Events.menu_widget())

	# --- печенька ---
	var cw := Control.new()
	cw.custom_minimum_size.y = 400
	var cookie: Control = Cookie.new()
	cookie.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cookie.clicked.connect(func(): UI.main.show_screen("campaign"))
	cw.add_child(cookie)
	# лучший герой выглядывает сбоку
	var ids := G.sorted_heroes()
	var best: String = ids[0] if not ids.is_empty() else "pippi"
	var o: Dictionary = G.s.heroes.get(best, {"lvl": 1, "stars": 1})
	var card: Control = UI.hero_card(best, o.lvl, o.stars, Vector2(150, 196))
	card.rotation = -0.08
	cw.add_child(card)
	UI.on_tap(card, func(): P.hero_detail(best))
	var bp := UI.panel(UI.BG3, 12, UI.PINK, 2, 10)
	bubble = UI.wrap_label("", 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	bubble.custom_minimum_size.x = 150
	bp.add_child(bubble)
	cw.add_child(bp)
	var offer_ref := [null]
	var hint := UI.label(L.t("нажми на кружок, чтобы играть"), 16, UI.LIGHT, false, HORIZONTAL_ALIGNMENT_CENTER)
	cw.add_child(hint)
	cw.resized.connect(func():
		card.position = Vector2(4, cw.size.y - 210)
		bp.position = Vector2(cw.size.x - 180, 20)
		hint.size = Vector2(cw.size.x, 24)
		hint.position = Vector2(0, cw.size.y - 22)
		if is_instance_valid(offer_ref[0]):
			offer_ref[0].position = Vector2(cw.size.x - 122, 150))
	var ctw := card.create_tween().set_loops()
	ctw.tween_property(card, "rotation", -0.03, 1.6).set_trans(Tween.TRANS_SINE)
	ctw.tween_property(card, "rotation", -0.1, 1.6).set_trans(Tween.TRANS_SINE)
	_say(best)
	v.add_child(cw)

	# --- плитки меню (цвета как у кнопок главного меню osu!) ---
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var acts := [
		[UI.IC.play, L.t("ИГРАТЬ"), Color("6644cc"), func(): UI.main.show_screen("campaign"), ""],
		[UI.IC.trophy, L.t("АРЕНА"), Color("ee3399"), func(): P.arena(), ""],
		[UI.IC.users, L.t("КЛАН"), Color("3f7fd1"), func(): P.clan(), ""],
		[UI.IC.music, "osu!", Color("eeaa00"), func(): P.osu_training(), ""],
		[UI.IC.list, L.t("ЗАДАНИЯ"), Color("a5cc00"), func(): P.quests(), "q"],
		[UI.IC.mail, L.t("ПОЧТА"), Color("66ccff"), func(): P.mail(), "m"],
		[UI.IC.chat, L.t("ЧАТ"), UI.BG2, func(): P.chat("@dm" if DM.unread() > 0 else "#russian"), "d"],
		[UI.IC.youtube, L.t("ГЕМЫ"), UI.YT_RED, _ad_gems, ""],
		[UI.IC.dice, L.t("КОЛЕСО"), Color("ff8800"), func(): F.wheel(), "w"],
		[UI.IC.rocket, L.t("БАШНЯ"), UI.PURPLE, func(): F.tower(), ""],
		[UI.IC.medal, L.t("МЕДАЛИ"), Color("c9a227"), func(): F.medals(), ""],
		[UI.IC.keyboard, L.t("ДЕВАЙСЫ"), Color("e08a00"), func(): Gear.devices(), ""],
	]
	for a in acts:
		var b := UI.tile(a[0], a[1], a[2], Vector2(150, 104))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(a[3])
		var n := 0
		if a[4] == "q":
			n = G.quest_ready_count()
		elif a[4] == "m":
			n = P.mail_unread()
		elif a[4] == "w":
			n = 1 if G.s.wheel_day != G.today() else 0
		elif a[4] == "d":
			n = DM.unread()
		if n > 0:
			var bd := UI.chip(str(n), UI.RED if a[4] == "d" else UI.PINK, 14)
			bd.position = Vector2(10, -6)
			b.add_child(bd)
		grid.add_child(b)
	v.add_child(grid)

	# --- AFK ---
	var afk := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 16)
	var av := UI.vbox(10)
	var ah := UI.hbox(14)
	var icb := UI.panel(UI.PINK, 10, Color.TRANSPARENT, 0, 0)
	icb.custom_minimum_size = Vector2(70, 70)
	icb.add_child(UI.icon_label(UI.IC.box, 32, Color.WHITE))
	ah.add_child(icb)
	var atv := UI.vbox(4)
	atv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var th := UI.hbox(8)
	th.add_child(UI.label(L.t("AFK-СУНДУК"), 22, Color.WHITE, true))
	th.add_child(UI.spacer())
	afk_lbl = UI.label("", 16, UI.LIGHT, true)
	th.add_child(afk_lbl)
	atv.add_child(th)
	afk_bar = UI.progress(0, G.AFK_MAX_SEC, UI.PINK, 8)
	atv.add_child(afk_bar)
	afk_res = UI.hbox(6)
	atv.add_child(afk_res)
	ah.add_child(atv)
	av.add_child(ah)
	var arow := UI.hbox(10)
	var collect := UI.button(UI.IC.check + L.t("  СОБРАТЬ"), UI.PINK, Vector2(0, 60), 20)
	collect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collect.pressed.connect(func():
		var p := G.afk_pending()
		if p.sec < 10:
			UI.toast(L.t("Сундук пуст. Подожди немного (это же AFK-игра)"), UI.YELLOW, UI.IC.hourglass)
			return
		var r := G.afk_collect()
		r.erase("sec")
		UI.reward_popup(r, L.t("AFK-НАГРАДА"))
		tick())
	arow.add_child(collect)
	var fast := UI.button(UI.IC.ffwd + L.t("  БЫСТРЫЙ AFK"), UI.BG2, Vector2(0, 60), 18)
	fast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fast.pressed.connect(func():
		UI.main.ads.offer_ad(L.t("2 часа AFK-награды мгновенно"), func():
			UI.reward_popup(G.afk_fast(), L.t("БЫСТРЫЙ AFK"))))
	arow.add_child(fast)
	av.add_child(arow)
	afk.add_child(av)
	v.add_child(afk)

	# --- мини-чат ---
	var cp := UI.panel(UI.BG6, 10, Color.TRANSPARENT, 0, 12)
	var cv := UI.vbox(4)
	var chh := UI.hbox(8)
	chh.add_child(UI.chip("#russian", UI.BG3, 14))
	chh.add_child(UI.chip("#osu", Color(0, 0, 0, 0), 14, UI.DIM))
	chh.add_child(UI.spacer())
	chh.add_child(UI.label(UI.IC.chat + L.t("  открыть"), 14, UI.DIM))
	cv.add_child(chh)
	chat_box = UI.vbox(2)
	cv.add_child(chat_box)
	cp.add_child(cv)
	UI.on_tap(cp, func(): P.chat())
	v.add_child(cp)
	_refresh_chat()
	UI.main.chat_added.connect(_on_chat)

	# --- плавающий оффер ---
	if not G.s.subscribed:
		var offer := UI.button(L.t("-100%\nОФФЕР"), UI.YT_RED, Vector2(116, 84), 18)
		offer.pressed.connect(func(): UI.main.ads.special_offer_popup())
		cw.add_child(offer)
		offer_ref[0] = offer
		offer.position = Vector2(598, 150)
		var otw := offer.create_tween().set_loops()
		otw.tween_property(offer, "rotation", 0.1, 0.2)
		otw.tween_property(offer, "rotation", -0.1, 0.2)
		otw.tween_property(offer, "rotation", 0.0, 0.2)
		otw.tween_interval(1.2)
	tick()


func _exit_tree() -> void:
	if UI.main and UI.main.chat_added.is_connected(_on_chat):
		UI.main.chat_added.disconnect(_on_chat)


func _ad_gems() -> void:
	UI.main.ads.offer_ad(L.t("+100 гемов"), func():
		G.add({"gems": 100})
		UI.reward_popup({"gems": 100}))


func _say(id: String) -> void:
	var h := DB.hero(id)
	var lines := [h.quote, L.t("подпишись на NEKOREZKA"), "727", "WYSI", L.t("прокачай меня"), L.t("го арену"), L.t("нажми на кружок")]
	bubble.text = "%s: \"%s\"" % [h.name, lines[randi() % lines.size()]]


func _on_chat(_m: Array) -> void:
	_refresh_chat()


func _refresh_chat() -> void:
	for c in chat_box.get_children():
		c.queue_free()
	var log: Array = UI.main.chat_log
	var shown: Array = []
	for i in range(log.size() - 1, -1, -1):
		var lm: Array = log[i]
		if lm.size() < 5 or lm[4] == "#russian":
			shown.push_front(lm)
			if shown.size() >= 3:
				break
	for m in shown:
		var h := UI.hbox(8)
		var nl := UI.label(m[0] + ":", 16, UI.PINK if m[3] else (Color("ffcc22") if int(m[2]) >= 2 else UI.BLUE), true)
		h.add_child(nl)
		var tl := UI.label(m[1], 16, UI.CONTENT)
		tl.clip_text = true
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tl)
		chat_box.add_child(h)


func tick() -> void:
	var p := G.afk_pending()
	afk_lbl.text = UI.IC.clock + " " + G.fmt_time(p.sec) + " / 12:00:00"
	afk_bar.value = p.sec
	for c in afk_res.get_children():
		c.queue_free()
	afk_res.add_child(UI.res_row({"pp": p.pp, "hc": p.hc, "gems": p.gems}, 18, 24))
	afk_res.alignment = BoxContainer.ALIGNMENT_BEGIN
	_bubble_t += 1
	if _bubble_t % 6 == 0 and is_instance_valid(bubble):
		var ids := G.sorted_heroes()
		_say(ids[0] if not ids.is_empty() else "pippi")
