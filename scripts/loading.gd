extends Control
## Фейковая загрузка в стиле интро osu!lazer: "welcome" → печенька → полоска "7.27 GB".

signal finished

const Cookie = preload("res://scripts/cookie.gd")
const STEPS := [
	"Подключение к серверу RU-727...",
	"Проверка обновлений...",
	"Загрузка обновления 7.27 GB (обязательно)...",
	"Распаковка хиткружков...",
	"Синхронизация pp с peppy...",
	"Калибровка планшета...",
	"Загрузка 120 героев...",
	"Проверка на релакс-читы... чисто",
	"Почти готово (врём)...",
]

var bar: ProgressBar
var status: Label
var tip: Label
var pct: Label
var tap_lbl: Label
var welcome: Label
var content: Control
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("opaque", true)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# фон и слои не должны забирать клик себе, иначе "нажми, чтобы начать" ловит только колесо
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	content = Control.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.modulate.a = 0
	add_child(content)
	var tri: Control = UI.triangles(UI.BG6, 1.0)
	tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(tri)
	var v := UI.vbox(14)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(v)
	var cw := Control.new()
	cw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cw.custom_minimum_size.y = 520
	var cookie: Control = Cookie.new()
	cookie.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cookie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cw.add_child(cookie)
	v.add_child(cw)
	v.add_child(UI.title("osu! LEGENDS", 58, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.title("RAID OF 727", 34, UI.PINK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label(L.t("мобильная дрочильня  ·  донат обязателен"), 17, UI.LIGHT, true, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.spacer(false))
	var bv := UI.vbox(8)
	status = UI.label("", 18, UI.CONTENT, true, HORIZONTAL_ALIGNMENT_CENTER)
	bv.add_child(status)
	bar = UI.progress(0, 100, UI.PINK, 6, Color(1, 1, 1, 0.1))
	bv.add_child(bar)
	pct = UI.label("0%", 16, UI.PINK, true, HORIZONTAL_ALIGNMENT_CENTER)
	bv.add_child(pct)
	tip = UI.wrap_label(DB.TIPS[randi() % DB.TIPS.size()], 17, UI.LIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	bv.add_child(tip)
	tap_lbl = UI.title(L.t("нажми, чтобы начать"), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tap_lbl.modulate.a = 0
	bv.add_child(tap_lbl)
	v.add_child(UI.margin(bv, 60, 0))
	v.add_child(UI.label(L.t("v7.27.0  ·  © NEKOREZKA Games  ·  не является настоящим osu!"), 14, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.gap(26))
	welcome = UI.title("welcome", 72, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	welcome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	welcome.resized.connect(func(): welcome.pivot_offset = welcome.size / 2)
	welcome.modulate.a = 0
	add_child(welcome)
	# клик ловит только сам экран загрузки: всё внутри прозрачно для мыши
	var stack: Array = get_children()
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control:
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.append_array(n.get_children())
	_run()


func _run() -> void:
	# интро "welcome"
	var tw := welcome.create_tween()
	tw.tween_property(welcome, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(welcome, "scale", Vector2(1.15, 1.15), 1.0)
	tw.tween_property(welcome, "modulate:a", 0.0, 0.2)
	Sfx.play("whoosh", 0.7)
	await tw.finished
	Sfx.play("legend", 0.8, -6.0)
	var tw2 := content.create_tween()
	tw2.tween_property(content, "modulate:a", 1.0, 0.4)
	var total := 4.0
	var t := 0.0
	var step := -1
	var warm: Array = UI.warm_fonts_steps()
	while t < total:
		await get_tree().process_frame
		if not warm.is_empty():
			warm.pop_front().call()
		var dt := get_process_delta_time()
		var speed := 1.0
		var p := t / total
		if p > 0.55 and p < 0.68:
			speed = 0.25
		if p > 0.9:
			speed = 0.35
		t += dt * speed
		p = minf(t / total, 0.99)
		bar.value = p * 100.0
		pct.text = "%d%%  ·  %.2f / 7.27 GB" % [int(p * 100), p * 7.27]
		var s := int(p * STEPS.size())
		if s != step:
			step = s
			status.text = L.t(STEPS[mini(s, STEPS.size() - 1)])
			if s % 3 == 0:
				tip.text = L.t(DB.TIPS[randi() % DB.TIPS.size()])
	bar.value = 100
	pct.text = "100%  ·  7.27 / 7.27 GB"
	status.text = L.t("Готово! WYSI")
	_done = true
	focus_mode = Control.FOCUS_ALL
	grab_focus()
	var tw3 := tap_lbl.create_tween().set_loops()
	tw3.tween_property(tap_lbl, "modulate:a", 1.0, 0.5)
	tw3.tween_property(tap_lbl, "modulate:a", 0.3, 0.5)


func _gui_input(event: InputEvent) -> void:
	# любая кнопка мыши (кроме колеса), тап или Enter/пробел
	var tap := false
	if event is InputEventMouseButton:
		tap = event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	elif event is InputEventScreenTouch:
		tap = event.pressed
	elif event is InputEventKey:
		tap = event.pressed and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if _done and tap:
		_done = false
		Sfx.play("hit")
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		tw.tween_callback(func():
			finished.emit()
			queue_free())
