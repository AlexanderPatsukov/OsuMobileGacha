extends Node
## Смоук-тест: прокликивает экраны/попапы/бой и сохраняет скриншоты в user://shots.

const P = preload("res://scripts/popups.gd")
const EnF = preload("res://scripts/features.gd")
const EnStory = preload("res://scripts/story.gd")
const EnEvents = preload("res://scripts/events/events.gd")
const EnWelcome = preload("res://scripts/welcome.gd")
const DMs = preload("res://scripts/dm.gd")

var main: Control
var shot_i := 0


func _ready() -> void:
	# тесты пишут в save727_test.json (см. G._save_path), настоящий сейв не трогаем вообще
	assert(G.SAVE_PATH.ends_with("_test.json"), "smoke запущен не на тестовом сейве")
	if not G.SAVE_PATH.ends_with("_test.json"):
		get_tree().quit()
		return
	G.s = G._new_state()
	G.s.seen_intro = true
	G.s.lang = "ru"
	L.set_lang("ru")
	# обучение Pippi снимаем отдельно, при обходе экранов оно не мешает
	for sid in preload("res://scripts/story_data.gd").SCENES:
		if sid.begins_with("tut_"):
			G.s.story[sid] = true
	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(0.5).timeout
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	await _shot("loading")
	# закрыть загрузку
	for c in UI.overlay.get_children():
		c.queue_free()
	await _wait(0.3)
	await _shot("home")
	for s in ["heroes", "summon", "campaign", "shop"]:
		main.show_screen(s)
		await _wait(0.5)
		await _shot(s)
	main.show_screen("home")
	await _wait(0.3)
	G.give_hero("mrekk"); G.give_hero("osushallah"); G.give_hero("chicony")
	# девайсы: полный блатной сетап на OsuShallah
	const Gear = preload("res://scripts/gear.gd")
	var pw0 := G.power_of("osushallah")
	for gid in ["kb_wooting", "tab_wacom", "mon_360", "skin_fakin", "kb_razer", "mon_144", "skin_mrekk", "tab_xppen"]:
		G.give_gear(gid)
	for gid in ["kb_ardor", "kb_ardor", "tab_parblo"]:
		G.give_gear(gid)
	G.auto_equip("osushallah")
	print("gear power ", pw0, " -> ", G.power_of("osushallah"), " full_set=", G.has_full_set("osushallah"))
	main._medal_queue.clear()
	P.hero_detail("osushallah")
	await _shot("hero_detail")
	var sc: ScrollContainer = UI.overlay.find_children("*", "ScrollContainer", true, false)[0]
	sc.scroll_vertical = 420
	await _shot("hero_setup")
	_close_all()
	G.give_hero("rafis")
	Gear.pick("rafis", "kb", func(): pass)
	await _shot("gear_pick")
	_close_all()
	Gear.devices()
	await _shot("devices")
	_close_all()
	Gear.reveal("tab_wacom", "Коробка с Авито")
	await _wait(0.8)
	await _shot("gear_reveal")
	_close_all()
	P.formation(func(): pass, 5000)
	await _shot("formation")
	_close_all()
	P.quests()
	await _shot("quests")
	_close_all()
	P.mail()
	await _shot("mail")
	_close_all()
	P.vip()
	await _shot("vip")
	_close_all()
	P.chat()
	await _wait(3.5)
	await _shot("chat")
	_close_all()
	P.arena()
	await _shot("arena")
	_close_all()
	# chahmed228: звонок, угрозы в личку, вкладка ЛС
	DMs.incoming_call(func(_a): pass)
	await _shot("call_ring")
	_press_icon(UI.IC.phone)
	await _wait(3.6)
	await _shot("call_talk")
	_close_all()
	DMs.send(DMs.CHAHMED, "я знаю твой адрес")
	DMs.toxic_result("toxic_nub727", true)
	await _wait(0.6)
	await _shot("dm_push")
	P.chat("@dm")
	await _wait(9.0)
	await _shot("dm_chat")
	_close_all()
	P.leaderboard()
	await _shot("leaderboard")
	_close_all()
	P.clan()
	await _shot("clan")
	_close_all()
	main.ads.special_offer_popup()
	await _shot("offer")
	_close_all()
	# новые фичи: медали, колесо, бан, башня
	const F = preload("res://scripts/features.gd")
	G.medal("first_pull")
	G.medal("got_727")
	G.medal("tos3")
	main._medal_queue.clear()
	F.medal_unlock(G.medal_info("got_727"))
	await _wait(1.2)
	await _shot("medal_unlock")
	_close_all()
	F.medals()
	await _shot("medals")
	_close_all()
	F.wheel()
	await _wait(0.3)
	await _shot("wheel")
	F._wheel_result(1)
	await _shot("wheel_almost")
	_close_all()
	F.wheel()
	G.s.wheel_day = ""
	await _wait(0.3)
	for b in UI.overlay.find_children("*", "Button", true, false):
		if b.text.contains("БЕСПЛАТНО"):
			b.pressed.emit()
	await _wait(2.0)
	await _shot("wheel_spinning")
	await _wait(3.5)
	await _shot("wheel_result")
	_close_all()
	F.restricted()
	await _wait(1.0)
	await _shot("restricted")
	_close_all()
	await _wait(0.2)
	main._medal_queue.clear()
	_close_all()
	await _wait(0.2)
	G.s.tower = 9
	G.s.story["tower_intro"] = true
	F.tower()
	await _shot("tower")
	_close_all()
	# сюжет: проверяем, что все говорящие существуют, и снимаем пару сцен
	const Story = preload("res://scripts/story.gd")
	for sid in Story.D.ORDER:
		assert(Story.D.SCENES.has(sid), sid)
		for ln in Story.D.SCENES[sid].lines:
			if not ln[0] in ["", "you"] and DB.hero(ln[0]).is_empty():
				push_error("story: нет героя " + ln[0] + " в " + sid)
	assert(Story.D.SCENES.size() == Story.D.ORDER.size())
	var vn: Control = Story.play("ch1_start")
	await _wait(0.5)
	for i in 7:
		vn._advance()
		vn._advance()
	await _wait(0.7)
	await _shot("story_ch1")
	vn._advance()
	vn._advance()
	await _wait(0.7)
	await _shot("story_ch1_talala_stream")
	_close_all()
	G.s.story.erase("tower_intro")
	vn = Story.play("tower_intro")
	await _wait(0.5)
	for i in 5:
		vn._advance()
		vn._advance()
	await _wait(0.7)
	await _shot("story_tower")
	_close_all()
	# обучение Pippi: экскурсия по вкладкам с подсветкой
	G.s.story.erase("tut_intro")
	vn = Story.play("tut_intro")
	await _wait(0.6)
	for step in [[4, "tut_tile_arena"], [7, "tut_heroes_otryad"], [3, "tut_summon_x10"], [4, "tut_shop_kit"], [4, "tut_nyasha_wardrobe"], [1, "tut_x18"]]:
		for i in step[0]:
			vn._advance()
			vn._advance()
		await _wait(0.9)
		await _shot(step[1])
	vn._finish(false)
	await _wait(0.5)
	assert(main.current == "home")
	# мини-обучение экрана
	G.s.story.erase("tut_summon")
	main.show_screen("summon")
	await _wait(0.8)
	for i in 1:
		vn = UI.overlay.get_child(UI.overlay.get_child_count() - 1)
		vn._advance()
		vn._advance()
	await _wait(0.8)
	await _shot("tut_summon_pity")
	_close_all()
	# ивенты: выпадающее меню, три мини-игры, мега-баннер, чат
	const Events = preload("res://scripts/events/events.gd")
	UI.set_meta("events_open", true)
	main.show_screen("home")
	await _wait(0.8)
	await _shot("events_menu")
	Events.open_event("haters")
	await _wait(3.0)
	var hg: Control = UI.overlay.get_child(UI.overlay.get_child_count() - 1)
	await _shot("event_haters")
	hg.t = 59.5
	await _wait(1.0)
	await _shot("event_haters_end")
	_close_all()
	Events.open_event("mapping")
	await _wait(3.2)
	await _shot("event_mapping")
	var mg: Control = UI.overlay.get_child(UI.overlay.get_child_count() - 1)
	mg.round_n = 3
	mg._end(false)
	await _wait(0.5)
	await _shot("event_mapping_end")
	_close_all()
	Events.open_event("flappy")
	await _wait(0.3)
	var fg: Control = UI.overlay.get_child(UI.overlay.get_child_count() - 1)
	for i in 8:
		fg._flap()
		await _wait(0.33)
	await _shot("event_flappy")
	_close_all()
	Events._result("flappy", 7)
	await _wait(0.4)
	await _shot("event_reward")
	_close_all()
	Events.mega_banner()
	await _wait(3.5)
	await _shot("event_mega_banner")
	Events._pay(Events.PACKS[1], func(): pass)
	await _wait(3.4)
	await _shot("event_pay_declined")
	_close_all()
	for i in 6:
		main._bot_chat()
	main._bot_thread(["тест переписки", "ответ", "ещё", "конец"])
	P.chat()
	await _wait(0.5)
	await _shot("chat")
	_close_all()
	main._medal_queue.clear()
	# гардероб: витрина с цензурой, покупка 18+ и "снятие цензуры"
	const Pippi = preload("res://scripts/pippi.gd")
	main.show_screen("shop")
	await _wait(0.5)
	await _shot("shop_wardrobe_banner")
	Pippi.wardrobe()
	await _shot("wardrobe")
	_close_all()
	G.s.gems = int(G.s.gems) + 5000
	assert(G.buy_pippi_skin("x18"))
	assert(G.s.pippi_skin == "x18" and G.s.heroes.has("pippi"))
	Pippi.uncensor("x18")
	await _wait(1.0)
	await _shot("uncensor_progress")
	await _wait(3.5)
	await _shot("uncensor_done")
	_close_all()
	vn = Story.play("pippi_x18")
	await _wait(0.8)
	await _shot("pippi_x18_story")
	_close_all()
	assert(G.buy_pippi_skin("mascot2007"))
	G.s.gems = int(G.s.gems) + 5000
	assert(G.buy_pippi_skin("bunny"))
	Pippi.wardrobe()
	await _shot("wardrobe_bunny")
	_close_all()
	vn = Story.play("pippi_bunny")
	await _wait(0.8)
	await _shot("pippi_bunny_story")
	_close_all()
	G.set_pippi_skin("mascot2007")
	P.hero_detail("pippi")
	await _shot("pippi_mascot_detail")
	_close_all()
	G.set_pippi_skin("classic")
	main._medal_queue.clear()
	main.show_screen("home")
	G.s.stage = 25
	Story.gallery()
	await _shot("story_gallery")
	G.s.stage = 0
	_close_all()
	main._medal_queue.clear()
	main.tos_popup()
	await _shot("tos")
	_close_all()
	main._daily_login_popup()
	await _shot("login")
	_close_all()
	main.rate_us_popup()
	await _shot("rate_us")
	_close_all()
	main._friend_invite()
	await _shot("invite")
	_close_all()
	main.ads.show_ad(func(): print("ad reward"))
	await _wait(1.0)
	await _shot("ad_player")
	_close_all()
	# призыв x10
	G.s.gems = 99999
	var res := G.summon(10, "mrekk")
	print("summon: ", res)
	var a: Control = load("res://scripts/summon_anim.gd").new()
	a.results = res
	UI.overlay.add_child(a)
	await _wait(1.6)
	await _shot("summon_reveal")
	a.skip_all = true
	a._summary()
	await _wait(1.0)
	await _shot("summon_summary")
	_close_all()
	var res2 := G.summon(1, "std", true)
	var a2: Control = load("res://scripts/summon_anim.gd").new()
	a2.results = res2
	UI.overlay.add_child(a2)
	await _wait(1.9)
	await _shot("summon_727")
	_close_all()
	# osu!
	P.osu_training()
	await _wait(2.0)
	await _shot("osu")
	_close_all()
	# бой
	G.s.auto = true
	G.s.speed = 3
	G.dev_mode = true
	main.start_battle({"mode": "campaign", "title": "ТЕСТ", "enemies": DB.stage_enemies(3), "on_end": func(win, info):
		print("battle end win=", win, " info=", info)
		return {"pp": 100}})
	await _wait(2.5)
	await _shot("battle")
	for i in 60:
		await _wait(1.0)
		var b = main.battle_layer.get_child(0) if main.battle_layer.get_child_count() > 0 else null
		if b and b.over:
			break
	await _wait(1.0)
	await _shot("battle_result")
	# ручная ульта с QTE
	for c in main.battle_layer.get_children():
		c.queue_free()
	G.s.auto = false
	main.start_battle({"mode": "boss", "title": "БОСС", "enemies": [{"id": "relax", "lvl": 20, "stars": 3, "boss": true}], "on_end": func(win, info):
		print("boss end ", info)
		return {}})
	await _wait(1.5)
	var bt = main.battle_layer.get_child(0)
	for u in bt.units:
		if u.side == 0:
			u.energy = 100.0
			bt.ult_queue.append(u)
			break
	await _wait(1.25)
	await _shot("battle_qte")
	for i in 90:
		await _wait(1.0)
		if bt.over:
			break
	await _wait(1.0)
	await _shot("boss_result")
	await _chahmed_fresh()
	await _english()
	print("SMOKE OK")
	_restore_save()
	get_tree().quit()


## Английская версия: пересобираем главную сцену на EN, обходим экраны и ищем русский текст.
func _english() -> void:
	_close_all()
	main.queue_free()
	await _wait(0.3)
	G.s.lang = "en"
	L.set_lang("en")
	G.set_meta("quick_reload", true)
	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _wait(0.6)
	var leaks := {}
	for sc in ["home", "heroes", "summon", "campaign", "shop"]:
		main.show_screen(sc)
		await _wait(0.6)
		await _shot("en_" + sc)
		_leaks(leaks)
	UI.set_meta("events_open", true)
	main.show_screen("home")
	await _wait(0.5)
	_leaks(leaks)
	for f in [func(): P.hero_detail("mrekk"), func(): EnF.tower(), func(): EnF.wheel(), func(): EnF.medals(), func(): P.arena(), func(): P.chat("@dm"), func(): DMs.incoming_call(func(_a): pass),
			func(): P.quests(), func(): P.mail(), func(): P.vip(), func(): P.chat(), func(): EnEvents.mega_banner(),
			func(): preload("res://scripts/gear.gd").devices(), func(): preload("res://scripts/pippi.gd").wardrobe(), func(): main._open_profile(),
			func(): main.tos_popup(), func(): main._daily_login_popup(), func(): EnStory.gallery()]:
		f.call()
		await _wait(0.7)
		_leaks(leaks)
		_close_all()
		await _wait(0.1)
	EnF.wheel()
	await _shot("en_wheel")
	_close_all()
	P.hero_detail("mrekk")
	await _shot("en_hero")
	_close_all()
	main.tos_popup()
	await _shot("en_tos")
	_close_all()
	var vn: Control = EnStory.play("ch1_start")
	await _wait(0.5)
	for i in 8:
		vn._advance()
		vn._advance()
	await _wait(0.6)
	await _shot("en_story")
	_leaks(leaks)
	_close_all()
	G.s.story.erase("tut_intro")
	vn = EnStory.play("tut_intro")
	await _wait(0.5)
	for i in 4:
		vn._advance()
		vn._advance()
	await _wait(0.9)
	await _shot("en_tour")
	_close_all()
	EnWelcome.nickname_popup()
	await _shot("en_nickname")
	_close_all()
	EnWelcome.language_screen(UI.overlay, func(_c): pass)
	await _shot("language_screen")
	_close_all()
	var keys := leaks.keys()
	keys.sort()
	print("EN LEAKS: ", keys.size())
	for k in keys:
		print("  LEAK ", k)


func _leaks(out: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("[А-Яа-яЁё]")
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not n.is_visible_in_tree():
			continue
		if (n is Label or n is Button) and re.search(n.text):
			out[String(n.text).replace("\n", " / ").left(110)] = true
		for c in n.get_children():
			stack.append(c)


## chahmed228 против стартового отряда новичка: должен проигрывать и звонить после боя.
func _chahmed_fresh() -> void:
	for c in main.battle_layer.get_children():
		c.queue_free()
	var keep_heroes = G.s.heroes
	var keep_team = G.s.team
	var fresh := G._new_state()
	G.s.heroes = fresh.heroes
	G.s.team = fresh.team
	G.s.auto = true
	G.s.speed = 3
	var rng := RandomNumberGenerator.new()
	var wins := 0
	for k in 3:
		rng.seed = 727 + k
		var o: Dictionary = P._chahmed_opponent(rng)
		var res := [null]
		main.start_battle({"mode": "arena", "title": "chahmed", "enemies": o.team, "on_end": func(win, _info):
			res[0] = win
			DMs.chahmed_result(win)
			return {}})
		for i in 90:
			await _wait(1.0)
			if res[0] != null:
				break
		print("chahmed fresh: my power ", G.team_power(), " vs ", o.power, " win=", res[0])
		if res[0]:
			wins += 1
		if k == 0:
			await _wait(2.6)
			await _shot("chahmed_call_after_win")
		_close_all()
		for c in main.battle_layer.get_children():
			c.queue_free()
		await _wait(0.5)
	print("chahmed fresh wins: %d/3" % wins)
	G.s.heroes = keep_heroes
	G.s.team = keep_team
	G.s.auto = false


func _press_icon(txt: String) -> void:
	var stack: Array = [UI.overlay]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and n.text == txt:
			n.pressed.emit()
			return
		stack.append_array(n.get_children())


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _close_all() -> void:
	for c in UI.overlay.get_children():
		c.queue_free()


func _shot(name: String) -> void:
	await _wait(0.45)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		shot_i += 1
		var p := "user://shots/%02d_%s.png" % [shot_i, name]
		img.save_png(p)
		print("shot ", ProjectSettings.globalize_path(p))


## Удаляем только тестовый сейв.
func _restore_save() -> void:
	if G.SAVE_PATH.ends_with("_test.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE_PATH))
