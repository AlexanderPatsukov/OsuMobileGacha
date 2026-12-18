extends RefCounted
## Личка: угрозы и оскорбления после арены, пуш-уведомления как на телефоне и входящий звонок от chahmed228.

const CHAHMED := "chahmed228"
const AVATAR := "res://assets/arena/chahmed228.jpg"
## квадратный кроп лица для круглой аватарки
const AVATAR_SQ := "res://assets/arena/chahmed228_ava.png"
const CALL_AUDIO := "res://assets/sfx/chahmed_call.mp3"
## субтитры звонка: [секунда, текст]
const CALL_SUBS := [[0.8, "Слушай."], [3.0, "Я твой рот ебал."]]
## шанс, что обычный соперник с арены напишет гадость в личку
const TOXIC_CHANCE := 0.4

## угрозы chahmed228 по номеру нападения (дальше по кругу берём последние)
const THREATS := [
	["я знаю твой адрес", "я скоро приеду", "рот ипал"],
	["ты опять?", "я уже выехал", "жди"],
	["я в твоём городе", "какой подъезд?", "рот ипал"],
	["я у подъезда", "домофон не работает. спустись", "я знаю твой адрес"],
	["я на твоём этаже", "открывай", "рот ипал"],
	["братья тоже едут", "мы знаем твой IP", "рот ипал"],
]
const CHAHMED_WIN := ["ты победил? ладно. я запомнил твой ник", "ты читер. я еду проверять твой планшет", "это была разминка. скоро приеду"]
const CHAHMED_LOSE := ["вот и всё. живи пока", "ещё раз нападёшь - приеду лично", "рот ипал. ez"]
const CHAHMED_REPLY := ["ты чё сказал?", "повтори это мне в лицо", "я записал", "я знаю твой адрес", "рот ипал", "жди гостей"]
const CHAHMED_HANGUP := "ты мне трубку бросил? я запомнил"

## обычные соперники: ты их победил, они злые
const TOXIC_LOST := [
	"ты читер, репорт уже кинул", "повезло. на мейне я бы тебя разнёс", "мой брат-хакер вычислит тебя по IP",
	"я знаю твой IP: 127.0.0.1. жди", "удаляй игру, лузер", "мама разрешает тебе так поздно играть?",
	"ещё раз зайдёшь в моё лобби - нажалуюсь peppy", "я на тачпаде играл, не считается", "с таким аимом только в тайко",
	"я записал реплей и отправил в osu!support. жди бана", "задонатил мамиными и радуешься? позорище", "я тебя запомнил. встретимся в башне",
	"чел ты просто проспамил ульту. ноль скилла", "найду тебя в #russian и опозорю", "у тебя рейтинг накручен, я всем расскажу",
]
## обычные соперники: они тебя победили и глумятся
const TOXIC_WON := [
	"ez", "gg ez noob", "иди учись у talala", "ты вообще мышкой играешь или ногой?", "удали osu! legends, не позорься",
	"я тебя на 60 гц разнёс", "в следующий раз приходи с отрядом посильнее, бомж", "скринил и кинул в #russian",
	"ты играешь хуже чем BanchoBot", "даже Pippi в бикини играет лучше", "сколько мама задонатила на этот отряд? зря",
	"ахахахах. 1 мисс и ты уже плачешь", "тебе в обучение к Pippi обратно", "твой отряд я фармлю на завтрак",
	"не заходи больше в моё лобби. кринж", "держи 1 pp на бедность",
]
const TOXIC_FOLLOW := ["и не отвечай мне", "кстати я подписан на некорезку а ты нет", "ещё увидимся", "блок", "))))"]
const TOXIC_REPLY := ["чё ты там пишешь, слабак", "не читаю", "плак-плак", "ок бумер", "блок", "мама тебе ответит"]

static var _push_queue: Array = []
static var _push_busy := false
## растёт при полном сбросе: отложенные сообщения из старой игры не доходят
static var _epoch := 0


## Полный сброс игры: забываем очередь пушей и отложенные сообщения.
static func reset() -> void:
	_push_queue.clear()
	_push_busy = false
	_epoch += 1


static func avatar_tex(square := false) -> Texture2D:
	var path := AVATAR_SQ if square else AVATAR
	if ResourceLoader.exists(path):
		return load(path)
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	return ImageTexture.create_from_image(img) if img else null


static func call_stream() -> AudioStream:
	if ResourceLoader.exists(CALL_AUDIO):
		return load(CALL_AUDIO)
	return AudioStreamMP3.load_from_file(ProjectSettings.globalize_path(CALL_AUDIO))


# ================= ЛИЧКА =================
static func dms() -> Array:
	if not G.s.get("dms") is Array:
		G.s.dms = []
	return G.s.dms


static func unread() -> int:
	return int(G.s.get("dm_unread", 0))


static func mark_read() -> void:
	if unread() > 0:
		G.s.dm_unread = 0
		G.save()


## Сообщение в личку от кого-то: сохраняем, показываем пуш и строчку в чате.
static func send(nick: String, text: String, delay := 0.0) -> void:
	if delay > 0.0:
		var ep := _epoch
		UI.get_tree().create_timer(delay).timeout.connect(func():
			if ep == _epoch:
				send(nick, text))
		return
	var tx := L.t(text)
	var list := dms()
	list.append([nick, tx, false, G.now_sec()])
	while list.size() > 80:
		list.pop_front()
	G.s.dm_unread = unread() + 1
	G.s.dm_last = nick
	G.save()
	if UI.main:
		UI.main._push_chat([nick, tx, 10 if nick == CHAHMED else randi_range(0, 7), false, "@dm"])
	push(nick, tx)


## Ответ игрока в личке: отвечаем тому, кто писал последним.
static func reply(text: String) -> void:
	var to := String(G.s.get("dm_last", ""))
	if to == "":
		UI.toast(L.t("Тебе пока никто не писал. Сходи на арену"), UI.RED, UI.IC.chat)
		return
	dms().append([G.s.name, "@%s %s" % [to, text], true, G.now_sec()])
	G.save()
	if UI.main:
		UI.main._push_chat([G.s.name, "@%s %s" % [to, text], G.vip_level(), true, "@dm"])
	var pool: Array = CHAHMED_REPLY if to == CHAHMED else TOXIC_REPLY
	send(to, String(pool.pick_random()), randf_range(1.2, 2.5))


# ================= АРЕНА =================
## Нападение на chahmed228: с первого раза просто бой, с повторных он засыпает угрозами прямо во время боя.
static func chahmed_attack(start_battle: Callable) -> void:
	var n := int(G.s.get("chahmed", 0)) + 1
	G.s.chahmed = n
	G.save()
	if n >= 5:
		G.medal("chahmed5")
	start_battle.call()
	if n > 1:
		_threats(n, 1.5)


static func _threats(n: int, start: float) -> void:
	var set_: Array = THREATS[mini(n - 1, THREATS.size() - 1)]
	for i in set_.size():
		send(CHAHMED, set_[i], start + i * 2.6)


## Итог боя с chahmed228: проиграл - звонит поверх экрана результатов, выиграл - глумится в личке.
static func chahmed_result(win: bool) -> void:
	if not win:
		send(CHAHMED, String(CHAHMED_LOSE.pick_random()), 2.0)
		return
	var ep := _epoch
	UI.get_tree().create_timer(1.8).timeout.connect(func():
		if ep != _epoch or not UI.overlay:
			return
		incoming_call(func(answered: bool):
			send(CHAHMED, CHAHMED_HANGUP if not answered else String(CHAHMED_WIN.pick_random()), 1.5)))


## Обычный соперник после боя: с шансом пишет гадости (решено заранее в _gen_opponent).
static func toxic_result(nick: String, you_won: bool) -> void:
	send(nick, String((TOXIC_LOST if you_won else TOXIC_WON).pick_random()), randf_range(1.5, 3.0))
	if randf() < 0.45:
		send(nick, String(TOXIC_FOLLOW.pick_random()), 4.5)


# ================= ПУШ-УВЕДОМЛЕНИЕ =================
static func push(nick: String, text: String) -> void:
	_push_queue.append([nick, text])
	if not _push_busy:
		_next_push()


static func _next_push() -> void:
	if _push_queue.is_empty() or not UI.overlay:
		_push_busy = false
		return
	_push_busy = true
	var it: Array = _push_queue.pop_front()
	var nick: String = it[0]
	var danger := nick == CHAHMED
	var p := PanelContainer.new()
	var st := UI.sb(Color(0.09, 0.08, 0.1, 0.97), 22, Color("ff3355") if danger else Color(1, 1, 1, 0.12), 2, 14)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 16
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size.x = 680
	var h := UI.hbox(14)
	p.add_child(h)
	h.add_child(_avatar(nick, 64))
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UI.hbox(8)
	top.add_child(UI.label(UI.IC.dm + "  " + L.t("ЛИЧНОЕ СООБЩЕНИЕ"), 13, Color("ff6680") if danger else UI.DIM, true))
	top.add_child(UI.spacer())
	top.add_child(UI.label(L.t("сейчас"), 13, UI.DIM))
	v.add_child(top)
	v.add_child(UI.label(nick, 20, Color("ff4466") if danger else Color.WHITE, true))
	var tl := UI.wrap_label(it[1], 19, UI.CONTENT)
	tl.custom_minimum_size.x = 540
	v.add_child(tl)
	h.add_child(v)
	UI.overlay.add_child(p)
	p.position = Vector2(20, -160)
	Sfx.play("pop", 0.8 if danger else 1.5, -2.0)
	if danger:
		Sfx.play("error", 1.0, -8.0)
	UI.on_tap(p, func():
		if is_instance_valid(p):
			p.queue_free()
		if not UI.overlay.get_children().any(func(c): return c.has_meta("dm_chat")):
			load("res://scripts/popups.gd").chat("@dm"))
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", 24.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if danger:
		tw.tween_callback(func(): UI.shake(p, 10.0, 0.3))
	tw.tween_interval(2.2)
	tw.tween_property(p, "position:y", -200.0, 0.3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(p):
			p.queue_free())
	p.tree_exited.connect(func(): _next_push(), CONNECT_ONE_SHOT)


## Круглая аватарка: фото chahmed228 или буква ника на цветном кружке.
static func _avatar(nick: String, sz: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz, sz)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := avatar_tex(true) if nick == CHAHMED else null
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.material = _circle_mat()
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(tr)
	else:
		var bg := PanelContainer.new()
		bg.add_theme_stylebox_override("panel", UI.sb([UI.BLUE, Color("88da20"), UI.ORANGE, UI.PURPLE][absi(hash(nick)) % 4], int(sz / 2)))
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(UI.label(nick.left(1).to_upper(), int(sz * 0.45), Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
		c.add_child(bg)
	return c


static func _circle_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat d = distance(UV, vec2(0.5));\n\tc.a *= 1.0 - smoothstep(0.48, 0.5, d);\n\tCOLOR = c;\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


# ================= ВХОДЯЩИЙ ЗВОНОК =================
## Сцена звонка поверх всего. done(answered) вызывается после завершения.
static func incoming_call(done: Callable) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("opaque", true)
	root.set_meta("hold_medals", true)
	UI.overlay.add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("0c0a10")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var tex := avatar_tex()
	if tex:
		var back := TextureRect.new()
		back.texture = tex
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back.modulate = Color(0.32, 0.3, 0.34)
		root.add_child(back)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.06, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)

	var v := UI.vbox(10)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 120
	v.offset_bottom = -90
	root.add_child(v)
	var status := UI.label(L.t("входящий вызов"), 24, Color(1, 1, 1, 0.75), false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(status)
	v.add_child(UI.label(CHAHMED, 54, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER))
	var sub := UI.label(L.t("мобильный  ·  VIP 727  ·  знает твой адрес"), 18, Color("ff8899"), false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(sub)
	v.add_child(UI.gap(40))
	# аватарка с кольцами
	var ac := CenterContainer.new()
	ac.custom_minimum_size.y = 330
	v.add_child(ac)
	var ah := Control.new()
	ah.custom_minimum_size = Vector2(300, 300)
	ac.add_child(ah)
	var rings: Array[Control] = []
	for i in 3:
		var r := Panel.new()
		r.add_theme_stylebox_override("panel", UI.sb(Color(0, 0, 0, 0), 150, Color(0.3, 1, 0.5, 0.6), 3))
		r.size = Vector2(300, 300)
		r.pivot_offset = Vector2(150, 150)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ah.add_child(r)
		rings.append(r)
	var av := _avatar(CHAHMED, 260)
	av.position = Vector2(20, 20)
	av.size = Vector2(260, 260)
	ah.add_child(av)
	var ring_tw := root.create_tween().set_loops()
	for i in 3:
		var r: Control = rings[i]
		ring_tw.parallel().tween_property(r, "scale", Vector2(1.35, 1.35), 1.2).from(Vector2(1, 1)).set_delay(i * 0.3)
		ring_tw.parallel().tween_property(r, "modulate:a", 0.0, 1.2).from(1.0).set_delay(i * 0.3)
	# субтитры и волна голоса
	var subs := UI.wrap_label("", 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	subs.add_theme_font_override("font", UI.font_italic)
	subs.custom_minimum_size.y = 100
	v.add_child(subs)
	var wave := UI.hbox(6)
	wave.alignment = BoxContainer.ALIGNMENT_CENTER
	wave.custom_minimum_size.y = 70
	wave.modulate.a = 0
	var bars: Array[ColorRect] = []
	for i in 21:
		var b := ColorRect.new()
		b.color = Color("33dd66")
		b.custom_minimum_size = Vector2(8, 8)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		wave.add_child(b)
		bars.append(b)
	v.add_child(wave)
	v.add_child(UI.spacer(false))
	# кнопки
	var btns := UI.hbox(150)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(btns)
	var decline := _round_btn(UI.IC.phone_off, Color("ee3344"), L.t("Сбросить"))
	var accept := _round_btn(UI.IC.phone, Color("22bb55"), L.t("Ответить"))
	btns.add_child(decline)
	btns.add_child(accept)
	UI.pulse(accept.get_child(0), 1.1, 0.6)

	# рингтон: два гудка, пауза
	var player := AudioStreamPlayer.new()
	root.add_child(player)
	var ring := AudioStreamWAV.new()
	var n := int(2.4 * 22050)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / 22050.0
		var on := fmod(t, 0.4) < 0.3 and t < 1.2
		var val := (sin(TAU * 440.0 * t) + sin(TAU * 480.0 * t)) * 0.22 if on else 0.0
		data.encode_s16(i * 2, int(val * 32000.0))
	ring.format = AudioStreamWAV.FORMAT_16_BITS
	ring.mix_rate = 22050
	ring.data = data
	ring.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ring.loop_end = n
	player.stream = ring
	var sound_on: bool = G.s.get("sound", true)
	if sound_on:
		player.play()

	var state := {"phase": "ring", "declines": 0, "t": 0.0, "answered": false, "sub_i": 0}
	var finish := func(answered: bool):
		if state.phase == "done":
			return
		state.phase = "done"
		player.stop()
		status.text = L.t("вызов завершён")
		status.add_theme_color_override("font_color", Color("ff5566"))
		Sfx.play("error", 0.7, -4.0)
		var tw := root.create_tween()
		tw.tween_interval(0.9)
		tw.tween_property(root, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func():
			root.queue_free()
			done.call(answered))
	var talk := func():
		state.phase = "talk"
		state.answered = true
		G.medal("rot_ipal")
		ring_tw.kill()
		for r in rings:
			r.modulate.a = 0
		decline.get_child(1).text = L.t("Положить")
		accept.visible = false
		btns.add_theme_constant_override("separation", 0)
		wave.modulate.a = 1
		player.stop()
		var call_st := call_stream()
		if call_st and sound_on:
			player.stream = call_st
			player.play()
			player.finished.connect(func():
				var tw := root.create_tween()
				tw.tween_interval(0.5)
				tw.tween_callback(func(): finish.call(true)), CONNECT_ONE_SHOT)
		else:
			root.create_tween().tween_interval(5.0).finished.connect(func(): finish.call(true))
		UI.shake(av, 18.0, 0.5)
	accept.get_child(0).pressed.connect(func():
		if state.phase == "ring":
			Sfx.play("click")
			talk.call())
	decline.get_child(0).pressed.connect(func():
		Sfx.play("click")
		if state.phase == "talk":
			finish.call(false)
			return
		if state.phase != "ring":
			return
		# сбросить нельзя: перезванивает, на третий раз сам берёт трубку
		state.declines += 1
		UI.shake(root, 16.0, 0.4)
		if state.declines >= 3:
			status.text = L.t("вызов принят автоматически (функция VIP 727)")
			talk.call()
		else:
			status.text = L.t("перезванивает (%d)") % (state.declines + 1)
			sub.text = [L.t("сбросить не получится"), L.t("он настаивает")][state.declines - 1])

	# таймер разговора, субтитры, волна
	var ticker := Timer.new()
	ticker.wait_time = 0.05
	ticker.autostart = true
	root.add_child(ticker)
	ticker.timeout.connect(func():
		if state.phase != "talk":
			return
		state.t += 0.05
		status.text = "%02d:%02d" % [int(state.t) / 60, int(state.t) % 60]
		while state.sub_i < CALL_SUBS.size() and state.t >= CALL_SUBS[state.sub_i][0]:
			subs.text = L.t(CALL_SUBS[state.sub_i][1])
			state.sub_i += 1
			UI.shake(subs, 10.0, 0.25)
		var loud := 1.0 if state.t > 0.8 and state.t < 9.2 else 0.15
		for b in bars:
			b.custom_minimum_size.y = 8.0 + randf() * 60.0 * loud)
	root.modulate.a = 0
	root.create_tween().tween_property(root, "modulate:a", 1.0, 0.25)
	return root


static func _round_btn(icon_ch: String, col: Color, caption: String) -> VBoxContainer:
	var v := UI.vbox(8)
	var b := Button.new()
	b.text = icon_ch
	b.custom_minimum_size = Vector2(124, 124)
	b.pivot_offset = Vector2(62, 62)
	b.add_theme_font_override("font", UI.font_icon)
	b.add_theme_font_size_override("font_size", 46)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, UI.sb(col.lightened(0.15) if s == "hover" else col, 62))
	v.add_child(b)
	v.add_child(UI.label(caption, 20, Color.WHITE, false, HORIZONTAL_ALIGNMENT_CENTER))
	return v
