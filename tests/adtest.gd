extends Node
## Ручная проверка встроенного YouTube-плеера (godot-wry): открывает рекламу, жмёт ▶ и печатает, сколько засчитано.

var main: Control


func _ready() -> void:
	G.s = G._new_state()
	G.s.seen_intro = true
	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(0.6).timeout
	for c in UI.overlay.get_children():
		c.queue_free()
	await get_tree().create_timer(0.3).timeout
	print("AD webview_available=", preload("res://scripts/ad_player.gd").webview_available())
	main.ads.show_ad(func(): print("AD reward"))
	await get_tree().create_timer(0.8).timeout
	var p: Control = UI.overlay.get_child(UI.overlay.get_child_count() - 1)
	print("AD video=", p.video, " embedded=", p.embedded, " win=", DisplayServer.window_get_position(), " ", DisplayServer.window_get_size())
	p.play_btn.pressed.emit()
	var mode := OS.get_environment("ADTEST_MODE")
	for i in 12:
		await get_tree().create_timer(1.0).timeout
		if mode == "close":
			if i == 3:
				for k in 4:
					p._on_close()
			if i == 7 and is_instance_valid(p):
				_close_all()
		elif i == 4:
			p.web.call("eval", "pauseVideo()")
		elif i == 8:
			p.web.call("eval", "playVideo()")
		if is_instance_valid(p):
			print("AD t=%d state=%d ready=%s watched=%.1f embedded=%s status=%s" % [i, p._yt_state, p._yt_ready, p.watched, p.embedded, p.status.text.replace("
", " | ")])
		else:
			print("AD t=%d closed" % i)
	if G.SAVE_PATH.ends_with("_test.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE_PATH))
	get_tree().quit()


func _close_all() -> void:
	for c in UI.overlay.get_children():
		c.queue_free()
