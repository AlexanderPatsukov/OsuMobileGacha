extends Control
## Фейковый рекламный "YouTube-плеер".
## Если подключён godot-wry (класс WebView) - видео играет прямо в игре, и таймер идёт,
## только пока YouTube-плеер реально проигрывает видео (IFrame API шлёт состояние).
## Без WebView - старый режим: видео открывается в браузере, таймер идёт, пока игра не в фокусе.

const NEED := 30.0
const PAGE := "res://web/yt_ad.html"
const YT_PLAYING := 1
const YT_BUFFERING := 3
## godot-wry v1.0.2 ставит нативное окно по координатам канваса как есть и не учитывает растяжение
## (у нас вьюпорт 720x1280 в окне 540x960). В main-ветке плагина это уже поправлено -
## если обновишь плагин и плеер уедет, поставь true.
const WRY_SCALES_ITSELF := false

var ads: Node
var video: Array = ["", ""]
var on_reward: Callable

var watched := 0.0
var opened := false
var fallback := false
var embedded := false  # видео в WebView внутри игры
var _open_t := 0.0
var _left_once := false
var _close_runs := 0
var _done := false

var web: Control  # WebView из godot-wry
var _web_rect := Rect2()
var _yt_state := -1
var _yt_tick := 0.0  # сколько назад пришёл последний тик от плеера
var _yt_ready := false
var _paused_warned := false

var thumb: TextureRect
var bar: ProgressBar
var status: Label
var timer_lbl: Label
var play_btn: Button
var claim_btn: Button
var close_btn: Button
var player_box: Control


## dll плеера, упакованная внутрь exe (см. export_presets.cfg): при запуске распаковываем рядом с сейвом
const WRY_DLL := "res://addons/godot_wry/bin/x86_64-pc-windows-msvc/godot_wry.dll"
const WRY_DIR := "user://wry"


static func webview_available() -> bool:
	if not ClassDB.class_exists("WebView"):
		load_bundled_wry()
	return ClassDB.class_exists("WebView") and OS.get_name() in ["Windows", "macOS", "Linux"] and DisplayServer.get_name() != "headless"


## Сборка одним exe: dll лежит внутри pck. Windows не умеет грузить dll из памяти,
## поэтому копируем её в user://wry и подключаем расширение на лету.
static func load_bundled_wry() -> void:
	if ClassDB.class_exists("WebView") or OS.get_name() != "Windows" or not FileAccess.file_exists(WRY_DLL):
		return
	DirAccess.make_dir_recursive_absolute(WRY_DIR)
	var dst := WRY_DIR + "/godot_wry.dll"
	var data := FileAccess.get_file_as_bytes(WRY_DLL)
	# если игра запущена второй раз, dll занята - тогда старая копия уже подходит
	if not FileAccess.file_exists(dst) or FileAccess.get_file_as_bytes(dst).size() != data.size():
		var f := FileAccess.open(dst, FileAccess.WRITE)
		if not f:
			return
		f.store_buffer(data)
		f.close()
	var cfg := WRY_DIR + "/wry.gdextension"
	var c := FileAccess.open(cfg, FileAccess.WRITE)
	if not c:
		return
	c.store_string("[configuration]
entry_symbol = \"gdext_rust_init\"
compatibility_minimum = 4.1

[libraries]
windows.debug.x86_64 = \"godot_wry.dll\"
windows.release.x86_64 = \"godot_wry.dll\"
")
	c.close()
	var st := GDExtensionManager.load_extension(cfg)
	if st == GDExtensionManager.LOAD_STATUS_OK or st == GDExtensionManager.LOAD_STATUS_ALREADY_LOADED:
		print("godot-wry: подключён из exe")
	else:
		push_warning("godot-wry не подключился (%d), реклама откроется в браузере" % st)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.03, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var v := UI.vbox(16)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 24
	v.offset_right = -24
	v.offset_top = 40
	v.offset_bottom = -40
	add_child(v)

	var head := UI.hbox(10)
	var ad_tag := UI.panel(Color("ffcc00"), 6, Color.TRANSPARENT, 0, 6)
	ad_tag.add_child(UI.label(L.t("РЕКЛАМА"), 20, Color.BLACK, true))
	head.add_child(ad_tag)
	timer_lbl = UI.label(L.t("Награда через 30"), 22, Color.WHITE, true)
	head.add_child(timer_lbl)
	v.add_child(head)

	# сверху - текст (туда же вылезают уведомления), ниже - плеер:
	# WebView - нативное окно поверх игры, его ничем не перекрыть
	var title := UI.wrap_label(video[1], 26, Color.WHITE)
	v.add_child(title)
	var ch := UI.hbox(12)
	var ava := Control.new()
	ava.custom_minimum_size = Vector2(56, 56)
	ava.draw.connect(func():
		ava.draw_circle(Vector2(28, 28), 28, UI.PINK)
		var f: Font = UI.font_heavy
		ava.draw_string(f, Vector2(15, 39), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE))
	ch.add_child(ava)
	var chv := UI.vbox(0)
	chv.add_child(UI.label("nekorezka", 24, Color.WHITE, true))
	chv.add_child(UI.label(L.t("727 млн подписчиков (скоро)"), 16, Color(1, 1, 1, 0.6)))
	chv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(chv)
	var sub := UI.button(L.t("ПОДПИСАТЬСЯ"), Color("f1f1f1"), Vector2(220, 56), 20)
	sub.add_theme_color_override("font_color", Color.BLACK)
	sub.add_theme_color_override("font_hover_color", Color.BLACK)
	sub.add_theme_constant_override("outline_size", 0)
	sub.pressed.connect(func():
		queue_free()
		ads.subscribe_flow())
	ch.add_child(sub)
	v.add_child(ch)

	embedded = webview_available() and video[0] != ""
	var hint := L.t("Нажми ▶ - видео запустится прямо здесь.\nТаймер идёт ТОЛЬКО пока видео играет. Поставишь на паузу - мы заметим.") if embedded \
		else L.t("Нажми ▶ - видео откроется на YouTube.\nТаймер идёт ТОЛЬКО пока ты смотришь видео. Вернёшься раньше - мы заметим.")
	status = UI.wrap_label(hint, 21, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	status.custom_minimum_size.y = 64
	v.add_child(status)

	# "плеер"
	player_box = Control.new()
	player_box.custom_minimum_size = Vector2(672, 378)
	player_box.clip_contents = true
	v.add_child(player_box)
	var pbg := ColorRect.new()
	pbg.color = Color.BLACK
	pbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player_box.add_child(pbg)
	thumb = TextureRect.new()
	thumb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	player_box.add_child(thumb)
	ads.load_thumb(video[0], thumb)
	var play_c := CenterContainer.new()
	play_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player_box.add_child(play_c)
	play_btn = Button.new()
	play_btn.custom_minimum_size = Vector2(150, 104)
	play_btn.add_theme_stylebox_override("normal", UI.sb(UI.YT_RED, 28))
	play_btn.add_theme_stylebox_override("hover", UI.sb(UI.YT_RED.lightened(0.15), 28))
	play_btn.add_theme_stylebox_override("pressed", UI.sb(UI.YT_RED.darkened(0.2), 28))
	play_btn.draw.connect(func():
		var c := play_btn.size / 2
		play_btn.draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -28), c + Vector2(32, 0), c + Vector2(-20, 28)]), Color.WHITE))
	play_btn.pressed.connect(_open)
	play_c.add_child(play_btn)
	UI.pulse(play_btn, 1.08, 0.9)

	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 10
	bar.show_percentage = false
	bar.max_value = NEED
	bar.add_theme_stylebox_override("background", UI.sb(Color(1, 1, 1, 0.2), 0, Color.TRANSPARENT, 0, 0))
	bar.add_theme_stylebox_override("fill", UI.sb(UI.YT_RED, 0, Color.TRANSPARENT, 0, 0))
	v.add_child(bar)

	v.add_child(UI.spacer(false))
	claim_btn = UI.button(L.t("ЗАБРАТЬ НАГРАДУ"), UI.GREEN, Vector2(0, 90), 32)
	claim_btn.visible = false
	claim_btn.pressed.connect(_claim)
	v.add_child(claim_btn)

	close_btn = UI.button("x", Color(0.2, 0.2, 0.2, 0.9), Vector2(40, 40), 18)
	close_btn.position = Vector2(660, 30)
	close_btn.pressed.connect(_on_close)
	add_child(close_btn)

	UI.main.app_focus.connect(_on_focus)


func _open() -> void:
	opened = true
	_open_t = 0.0
	if embedded:
		_open_embedded()
		return
	ads.open_video(video[0])
	status.text = L.t("Смотрим... (таймер идёт, пока ты на YouTube)")


# ---------------- встроенный плеер (godot-wry) ----------------
func _open_embedded() -> void:
	play_btn.get_parent().visible = false
	status.text = L.t("Загружаем YouTube...")
	web = ClassDB.instantiate("WebView")
	web.set("full_window_size", false)
	web.set("autoplay", true)
	web.set("transparent", false)
	web.set("forward_input_events", false)
	web.set("data_directory", "user://webview")
	web.set("url", PAGE)
	web.mouse_filter = Control.MOUSE_FILTER_IGNORE
	web.connect("page_load_finished", _on_page_loaded)
	web.connect("ipc_message", _on_ipc)
	add_child(web)
	_place_web()


## Ставим нативное окно ровно поверх player_box (в пикселях окна, а не вьюпорта).
func _place_web() -> void:
	if not is_instance_valid(web):
		return
	var r := player_box.get_global_rect()
	if not WRY_SCALES_ITSELF:
		r = get_viewport().get_final_transform() * r
	if r.is_equal_approx(_web_rect):
		return
	_web_rect = r
	web.position = r.position
	web.size = r.size
	if web.is_inside_tree():
		web.call("resize")


func _on_page_loaded(_url: String) -> void:
	if is_instance_valid(web):
		web.call("eval", "start('%s')" % video[0].replace("'", ""))


func _on_ipc(msg: String) -> void:
	var d = JSON.parse_string(msg)
	if not d is Dictionary:
		return
	match str(d.get("type", "")):
		"ready":
			_yt_ready = true
		"state", "tick":
			_yt_state = int(d.get("state", -1))
			_yt_tick = 0.0
			_yt_ready = true
		"error":
			_embed_failed(str(d.get("code", "")))


## YouTube не дал встроить видео (ошибки 101/150/153, нет сети и т.п.) - откатываемся на браузер.
func _embed_failed(code: String) -> void:
	if not embedded or _done:
		return
	embedded = false
	if is_instance_valid(web):
		web.queue_free()
	web = null
	print(L.t("[ad] встроенный плеер не смог ("), code, L.t("), открываем в браузере"))
	play_btn.get_parent().visible = true
	opened = false
	status.text = L.t("YouTube не дал встроить это видео (ошибка %s).\nЖми ▶ - откроем в браузере, таймер идёт, пока ты там.") % code
	status.add_theme_color_override("font_color", UI.GOLD)


func _webview_visible(on: bool) -> void:
	if is_instance_valid(web):
		web.visible = on
		web.call("update_visibility")
		if not on:
			web.call("eval", "pauseVideo()")


func _on_focus(f: bool) -> void:
	if _done or not opened or embedded:
		return
	if not f:
		_left_once = true
	elif watched < NEED:
		Sfx.play("error")
		status.text = L.t("Ты посмотрел только %d сек из %d!\nВернись к видео - мы всё видим 👀") % [int(watched), int(NEED)]
		status.add_theme_color_override("font_color", UI.RED)
		UI.shake(player_box, 10)


func _process(delta: float) -> void:
	if _done:
		return
	if opened and embedded:
		_place_web()
		_open_t += delta
		_yt_tick += delta
		var playing := (_yt_state == YT_PLAYING) and _yt_tick < 1.0
		if playing:
			watched += delta
			_paused_warned = false
			status.text = L.t("Смотрим рекламу... не отводи глаз! 👀")
			status.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		elif _yt_ready and _yt_state != YT_BUFFERING and _yt_state != -1 and watched > 0.5 and not _paused_warned:
			_paused_warned = true
			Sfx.play("error")
			status.text = L.t("Видео на паузе - таймер стоит.\nНажми play, мы всё видим 👀")
			status.add_theme_color_override("font_color", UI.RED)
		elif _yt_ready and _yt_state == 5:
			status.text = L.t("Жми ▶ в плеере (браузер не дал автоплей)")
		# плеер так и не ожил - значит, не судьба
		if not _yt_ready and _open_t > 12.0:
			_embed_failed("timeout")
	elif opened:
		_open_t += delta
		# если браузер так и не забрал фокус (второй монитор и т.п.) - считаем внутри игры
		if not _left_once and _open_t > 3.0 and UI.main.focused:
			fallback = true
		if not UI.main.focused or fallback:
			watched += delta
			if fallback:
				status.text = L.t("Смотрим рекламу... не отводи глаз!")
	bar.value = watched
	var left := ceili(NEED - watched)
	timer_lbl.text = L.t("Награда через %d") % left if left > 0 else L.t("Награда готова!")
	if watched >= NEED:
		_done = true
		Sfx.play("coin")
		claim_btn.visible = true
		UI.pulse(claim_btn, 1.05, 0.7)
		status.text = L.t("Спасибо за просмотр! Можешь досмотреть и лайкнуть :)")
		status.add_theme_color_override("font_color", UI.GREEN)
		close_btn.visible = false


func _claim() -> void:
	queue_free()
	if on_reward.is_valid():
		on_reward.call()


func _on_close() -> void:
	if _done:
		_claim()
		return
	_close_runs += 1
	if _close_runs <= 3:
		# крестик убегает, классика (но не под плеер - его нативное окно всё перекроет)
		Sfx.play("whoosh")
		var pr := player_box.get_global_rect().grow(30)
		var to := Vector2(randf_range(20, 640), randf_range(20, 1200))
		for i in 10:
			if not pr.has_point(to):
				break
			to = Vector2(randf_range(20, 640), randf_range(20, 1200))
		var tw := close_btn.create_tween()
		tw.tween_property(close_btn, "position", to, 0.15)
		UI.toast([L.t("Не так быстро!"), L.t("Куда собрался?"), L.t("Реклама сама себя не посмотрит")][_close_runs - 1], UI.GOLD)
		return
	# диалог посреди экрана - плеер прячем, иначе он его закроет
	_webview_visible(false)
	UI.popup(L.t("ЗАКРЫТЬ РЕКЛАМУ?"), UI.wrap_label(L.t("Награда сгорит. Совсем. Навсегда. Как твой комбо на последней ноте."), 22, UI.CONTENT, HORIZONTAL_ALIGNMENT_CENTER), [
		[L.t("Закрыть"), UI.RED, func(): queue_free()],
		[L.t("Досмотреть"), UI.BG2, func():
			_webview_visible(true)
			if is_instance_valid(web):
				web.call("eval", "playVideo()")],
	], false, 620, UI.IC.question)
