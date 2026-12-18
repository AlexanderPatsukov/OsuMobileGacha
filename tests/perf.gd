extends Node
## Замер производительности: по каждому экрану средний/худший кадр (vsync выключен) и время построения экрана.

const P = preload("res://scripts/popups.gd")

var main: Control
var report: Array = []


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	G.s = G._new_state()
	G.s.seen_intro = true
	for h in DB.HEROES:
		if h.get("summon", true):
			G.give_hero(h.id)
	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _wait(0.6)
	for c in UI.overlay.get_children():
		c.queue_free()
	# в игре это делает экран загрузки (4+ секунды), тут - сразу
	for f in UI.warm_fonts_steps():
		f.call()
	await _wait(0.5)
	await _measure("home", 2.0)
	for s in ["heroes", "summon", "campaign", "shop", "home", "heroes", "home"]:
		var t0 := Time.get_ticks_usec()
		main.show_screen(s)
		var build := (Time.get_ticks_usec() - t0) / 1000.0
		await _measure(s, 2.0, build)
	await _popup("hero_detail", func(): P.hero_detail("mrekk"))
	await _popup("arena", func(): P.arena())
	await _popup("chat", func(): P.chat())
	await _popup("leaderboard", func(): P.leaderboard())
	await _popup("clan", func(): P.clan())
	await _popup("formation", func(): P.formation(func(): pass, 5000))
	main.show_screen("heroes")
	await _wait(0.3)
	await _popup("hero_detail_over_heroes", func(): P.hero_detail("osushallah"))
	main.show_screen("home")
	# призыв x10
	G.s.gems = 99999
	var a: Control = load("res://scripts/summon_anim.gd").new()
	a.results = G.summon(10, "mrekk")
	UI.overlay.add_child(a)
	await _measure("summon_anim", 3.0)
	_close_all()
	P.osu_training()
	await _measure("osu_training", 3.0)
	_close_all()
	G.s.auto = true
	G.s.speed = 1
	main.start_battle({"mode": "campaign", "title": "PERF", "enemies": DB.stage_enemies(25), "on_end": func(_w, _i): return {}})
	await _measure("battle", 6.0)
	print("\n===== PERF =====")
	print("%-26s %7s %7s %7s %6s %6s %7s" % ["scene", "avg_ms", "p99_ms", "max_ms", "fps", "draws", "build"])
	for r in report:
		print("%-26s %7.2f %7.2f %7.2f %6d %6d %7.1f" % r)
	print("nodes: ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if G.SAVE_PATH.ends_with("_test.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE_PATH))
	get_tree().quit()


func _popup(name: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	var build := (Time.get_ticks_usec() - t0) / 1000.0
	await _measure(name, 1.5, build)
	_close_all()
	await _wait(0.2)


func _measure(name: String, dur: float, build := 0.0) -> void:
	var times: Array = []
	var last := Time.get_ticks_usec()
	var start := last
	var draws := 0
	while (Time.get_ticks_usec() - start) < dur * 1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var first: float = times[0] if not times.is_empty() else 0.0
	times.remove_at(0)
	times.sort()
	var sum := 0.0
	for t in times:
		sum += t
	var avg := sum / maxf(1, times.size())
	var p99: float = times[int(times.size() * 0.99)] if not times.is_empty() else 0.0
	var mx: float = maxf(times.back() if not times.is_empty() else 0.0, first)
	report.append([name, avg, p99, mx, int(1000.0 / maxf(avg, 0.01)), draws, build])


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _close_all() -> void:
	for c in UI.overlay.get_children():
		c.queue_free()
