extends Node
## "Монетизация": реклама (видосы NEKOREZKA), лайки, подписка с "проверкой".

const Videos = preload("res://scripts/videos.gd")
const AdPlayer = preload("res://scripts/ad_player.gd")
const AD_LIMIT := 15
const LIKE_COOLDOWN := 180

var videos: Array = []
var _thumb_cache := {}
var _last_video := ""


func _ready() -> void:
	AdPlayer.load_bundled_wry()
	videos = Videos.VIDEOS.duplicate(true)
	_fetch_channel()


# ---------------- видосы ----------------
func _fetch_channel() -> void:
	var req := HTTPRequest.new()
	req.use_threads = true  # страница канала ~1 МБ: скачивание/распаковка не должны идти в главном потоке
	add_child(req)
	req.timeout = 15
	req.request_completed.connect(func(result, code, _h, body: PackedByteArray):
		req.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			return
		# разбор регуляркой - тоже в фоне, иначе это заметный фриз
		WorkerThreadPool.add_task(_parse_channel.bind(body)))
	var err := req.request(Videos.CHANNEL_URL + "/videos", PackedStringArray(["User-Agent: Mozilla/5.0", "Accept-Language: ru"]))
	if err != OK:
		req.queue_free()


func _parse_channel(body: PackedByteArray) -> void:
	var txt := body.get_string_from_utf8()
	var re := RegEx.new()
	re.compile("\"videoId\":\"([A-Za-z0-9_-]{11})\"")
	var ids: Array = []
	var seen := {}
	for m in re.search_all(txt):
		var id := m.get_string(1)
		if not seen.has(id):
			seen[id] = true
			ids.append(id)
	_add_videos.call_deferred(ids)


func _add_videos(ids: Array) -> void:
	var known := {}
	for v in videos:
		known[v[0]] = true
	var added := 0
	for id in ids:
		if not known.has(id):
			known[id] = true
			videos.push_front([id, L.t("Новый видос NEKOREZKA")])
			added += 1
	if added > 0:
		print(L.t("[ads] новых видео с канала: "), added)


func random_video() -> Array:
	if videos.is_empty():
		return ["", "NEKOREZKA"]
	var v: Array = videos[randi() % videos.size()]
	var tries := 0
	while v[0] == _last_video and tries < 5 and videos.size() > 1:
		v = videos[randi() % videos.size()]
		tries += 1
	_last_video = v[0]
	return v


func video_url(id: String) -> String:
	return "https://www.youtube.com/watch?v=" + id


func open_video(id: String) -> void:
	OS.shell_open(video_url(id))


func load_thumb(id: String, target: TextureRect) -> void:
	if _thumb_cache.has(id):
		target.texture = _thumb_cache[id]
		return
	var req := HTTPRequest.new()
	req.use_threads = true
	add_child(req)
	req.timeout = 10
	req.request_completed.connect(func(result, code, _h, body: PackedByteArray):
		req.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			return
		var img := Image.new()
		if img.load_jpg_from_buffer(body) != OK:
			return
		var tex := ImageTexture.create_from_image(img)
		_thumb_cache[id] = tex
		if is_instance_valid(target):
			target.texture = tex)
	if req.request("https://i.ytimg.com/vi/%s/hqdefault.jpg" % id) != OK:
		req.queue_free()


## Ждём, пока игрок уйдёт в браузер и вернётся. Возвращает секунды отсутствия (-1 = не уходил).
func measure_away(wait_leave := 5.0) -> float:
	var t := 0.0
	while UI.main.focused and t < wait_leave:
		await get_tree().process_frame
		t += get_process_delta_time()
	if UI.main.focused:
		return -1.0
	var start := Time.get_ticks_msec()
	while not UI.main.focused:
		await get_tree().process_frame
	return (Time.get_ticks_msec() - start) / 1000.0


# ---------------- реклама ----------------
func ads_left() -> int:
	return AD_LIMIT - int(G.s.ads_today)


func offer_ad(reason: String, on_reward: Callable) -> void:
	if ads_left() <= 0:
		UI.message(L.t("ЛИМИТ РЕКЛАМЫ"), L.t("На сегодня реклама кончилась (%d/%d). Мы же не звери.\nНо можно просто так посмотреть видосы на канале NEKOREZKA ;)") % [AD_LIMIT, AD_LIMIT])
		return
	var v := UI.vbox(14)
	v.add_child(UI.wrap_label(L.t("Посмотри рекламу 30 секунд и получи:"), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(reason, 26, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(L.t("Осталось реклам сегодня: %d/%d") % [ads_left(), AD_LIMIT], 18, Color(1, 1, 1, 0.6), false, HORIZONTAL_ALIGNMENT_CENTER))
	UI.popup(L.t("РЕКЛАМА"), v, [[L.t("Не надо"), UI.BG3, null], [L.t("СМОТРЕТЬ"), UI.YT_RED, func(): show_ad(on_reward)]])


func show_ad(on_reward: Callable) -> void:
	var p: Control = AdPlayer.new()
	p.ads = self
	p.video = random_video()
	p.on_reward = func():
		G.s.ads_today = int(G.s.ads_today) + 1
		G.s.ads_total = int(G.s.ads_total) + 1
		if int(G.s.ads_total) >= 5:
			G.medal("ads5")
		G.quest_add("ad")
		G.add_vip(60)
		on_reward.call()
	UI.overlay.add_child(p)


# ---------------- лайк ----------------
func like_cooldown_left() -> int:
	return maxi(0, LIKE_COOLDOWN - (G.now_sec() - int(G.s.like_ts)))


func like_flow() -> void:
	if like_cooldown_left() > 0:
		UI.toast(L.t("Следующий лайк через %d сек. Посмотри пока видос целиком :)") % like_cooldown_left(), UI.GOLD)
		return
	var vid := random_video()
	var v := UI.vbox(14)
	v.add_child(UI.wrap_label(L.t("Сейчас откроется видео:"), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.wrap_label("\"%s\"" % vid[1], 24, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.wrap_label(L.t("Поставь лайк и возвращайся в игру. Наша система проверки всё увидит."), 20, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.res_row({"gems": 300}, 30, 40))
	UI.popup(L.t("ЛАЙК = ГЕМЫ"), v, [[L.t("Отмена"), UI.BG3, null], [L.t("ОТКРЫТЬ"), UI.YT_RED, func(): _do_like(vid)]])


func _do_like(vid: Array) -> void:
	open_video(vid[0])
	var away := await measure_away()
	if away < 0:
		_fail(L.t("Ты даже не вышел из игры! Как ты поставил лайк, телепатией?"))
		return
	if away < 6.0:
		_fail(L.t("Ты вернулся через %.1f сек. Так быстро лайк не ставят. Мы проверяли. На себе.") % away)
		return
	await _fake_check([L.t("Подключение к YouTube..."), L.t("Поиск твоего лайка среди миллионов..."), L.t("Сверяем отпечаток пальца..."), L.t("Лайк найден (наверное)!")])
	G.s.likes = int(G.s.likes) + 1
	G.s.like_ts = G.now_sec()
	G.quest_add("like")
	G.add_vip(150)
	G.add({"gems": 300})
	UI.reward_popup({"gems": 300}, L.t("СПАСИБО ЗА ЛАЙК!"))


# ---------------- подписка ----------------
func subscribe_flow() -> void:
	if G.s.subscribed:
		UI.message(L.t("ТЫ УЖЕ ПОДПИСАН"), L.t("Спасибо! VIP уже твой.\nМожешь ещё раз зайти на канал - там есть что посмотреть."), L.t("НА КАНАЛ"), func(): OS.shell_open(Videos.CHANNEL_URL))
		return
	var v := UI.vbox(14)
	v.add_child(UI.wrap_label(L.t("1. Жми \"ПОДПИСАТЬСЯ\" - откроется канал NEKOREZKA\n2. Подпишись (и колокольчик, раз уж там)\n3. Возвращайся в игру - пройдёт автоматическая проверка"), 22, Color.WHITE))
	var rv := UI.vbox(4)
	rv.add_child(UI.label(L.t("НАГРАДА:"), 22, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	rv.add_child(UI.label(L.t("VIP 5 навсегда"), 26, Color("ffd84a"), true, HORIZONTAL_ALIGNMENT_CENTER))
	rv.add_child(UI.res_row({"gems": 7270, "t727": 1}, 30, 40))
	rv.add_child(UI.label(L.t("727-билет = гарантированный 727-герой!"), 18, UI.PINK, false, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(rv)
	UI.popup(L.t("ПОДПИСКА = VIP"), v, [[L.t("Потом"), UI.BG3, null], [L.t("ПОДПИСАТЬСЯ"), UI.YT_RED, _do_subscribe]])


func _do_subscribe() -> void:
	OS.shell_open(Videos.CHANNEL_URL + "?sub_confirmation=1")
	var away := await measure_away()
	if away < 0:
		_fail(L.t("Ты даже не открыл YouTube! Мы видим всё 👀\nПопробуй ещё раз."))
		return
	if away < 4.0:
		_fail(L.t("Ты вернулся через %.1f сек.\nНикто так быстро не подписывается. Даже mrekk.\nПроверка не пройдена.") % away)
		return
	await _fake_check([
		L.t("Подключение к серверам YouTube..."),
		L.t("Авторизация через bancho..."),
		L.t("Поиск тебя среди подписчиков NEKOREZKA..."),
		L.t("Сравниваем аватарку с камерой..."),
		L.t("Спрашиваем у peppy..."),
		L.t("peppy сказал \"ок\""),
		L.t("ПОДПИСКА ПОДТВЕРЖДЕНА!"),
	])
	G.s.subscribed = true
	G.medal("subscribed")
	var need: int = G.VIP_XP[5] - int(G.s.vip_xp)
	if need > 0:
		G.add_vip(need)
	G.add({"gems": 7270, "t727": 1})
	Sfx.play("legend")
	var v := UI.vbox(12)
	v.add_child(UI.label(L.t("ТЫ ТЕПЕРЬ VIP 5"), 36, Color("ffd84a"), true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.res_row({"gems": 7270, "t727": 1}, 34, 44))
	v.add_child(UI.wrap_label(L.t("Иди в \"Призыв\" и используй 727-билет!"), 22, UI.PINK, HORIZONTAL_ALIGNMENT_CENTER))
	UI.popup(L.t("СПАСИБО ЗА ПОДПИСКУ!"), v, [[L.t("В ПРИЗЫВ"), UI.GREEN, func(): UI.main.show_screen("summon")]])
	UI.main.refresh_screen()


func _fail(text: String) -> void:
	Sfx.play("error")
	UI.message(L.t("ПРОВЕРКА НЕ ПРОЙДЕНА"), text, L.t("Попробую снова"))


func _fake_check(steps: Array) -> void:
	var v := UI.vbox(14)
	var st := UI.label(steps[0], 22, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(st)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(520, 30)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.sb(Color(0, 0, 0, 0.6), 15))
	bar.add_theme_stylebox_override("fill", UI.sb(UI.YT_RED, 15))
	v.add_child(bar)
	var root := UI.popup(L.t("ПРОВЕРКА..."), v, [], false)
	for i in steps.size():
		st.text = steps[i]
		var tw := bar.create_tween()
		tw.tween_property(bar, "value", 100.0 * (i + 1) / steps.size(), 0.55)
		Sfx.play("click", 1.0 + i * 0.1)
		await get_tree().create_timer(0.65).timeout
	Sfx.play("coin")
	await get_tree().create_timer(0.4).timeout
	UI.close_popup(root)


# ---------------- "донат"-офферы ----------------
func special_offer_popup() -> Control:
	var v := UI.vbox(12)
	var hot := UI.label(L.t("ТОЛЬКО СЕГОДНЯ!!!"), 34, UI.RED, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(hot)
	var cards := UI.hbox(8)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in ["cookiezi", "mrekk", "peppy"]:
		var c: Control = UI.hero_card(id, 1, 1, Vector2(150, 190))
		c.show_level = false
		cards.add_child(c)
	v.add_child(cards)
	v.add_child(UI.label(L.t("МЕГА-НАБОР \"ПУТЬ К 727\""), 26, UI.GOLD, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.res_row({"gems": 7270, "t727": 1}, 28, 38))
	var price := UI.hbox(14)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	var old := UI.label("99 999 ₽", 28, Color(1, 1, 1, 0.5), true)
	old.draw.connect(func(): old.draw_line(Vector2(0, old.size.y / 2), Vector2(old.size.x, old.size.y / 2), UI.RED, 4.0))
	price.add_child(old)
	price.add_child(UI.label("0 ₽", 40, UI.GREEN, true))
	v.add_child(price)
	v.add_child(UI.label(L.t("Цена: 1 подписка на NEKOREZKA"), 22, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	var timer := UI.label("", 20, UI.RED, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(timer)
	var left := [447]
	var tm := Timer.new()
	tm.wait_time = 1.0
	tm.autostart = true
	tm.timeout.connect(func():
		left[0] = maxi(0, left[0] - 1)
		timer.text = L.t("Исчезнет через ") + G.fmt_time(left[0]))
	v.add_child(tm)
	timer.text = L.t("Исчезнет через ") + G.fmt_time(left[0])
	UI.pulse(hot, 1.1, 0.6)
	return UI.popup(L.t("СУПЕР-ПРЕДЛОЖЕНИЕ"), v, [[L.t("Нет, я нищий"), UI.BG3, null], [L.t("ЗАБРАТЬ"), UI.YT_RED, subscribe_flow]])
