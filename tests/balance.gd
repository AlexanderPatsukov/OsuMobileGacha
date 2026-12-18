extends Node
## Баланс: реальные бои кампании на x20.
var main: Control

func _ready() -> void:
	G.s = G._new_state()
	G.s.seen_intro = true
	G.s.auto = true
	main = load("res://scenes/Main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().create_timer(0.3).timeout
	for c in UI.overlay.get_children():
		c.queue_free()
	# сценарий A: стартовый отряд Ур.5
	for st in [0, 1, 2, 3, 4, 6, 9]:
		await _fight(st, "starter L5")
	# сценарий B: прокачка до lvl = 2 + stage*1.5 + SSR из первого x10
	G.give_hero("rafis")
	G.s.team = ["hikkaska", "rafis", "somov", "bunny", "pippi"]
	for st in [4, 9, 14, 19, 29, 39]:
		for id in G.s.heroes:
			G.s.heroes[id].lvl = 3 + int(st * 1.5)
			G.s.heroes[id].stars = 1 + st / 15
		await _fight(st, "leveled")
	if G.SAVE_PATH.ends_with("_test.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE_PATH))
	get_tree().quit()

func _fight(st: int, tag: String) -> void:
	var res := [null]
	var ep := 0
	for e in DB.stage_enemies(st):
		ep += G.stats(e.id, e.lvl, e.stars, e.get("boss", false)).power
	main.start_battle({"mode": "campaign", "title": "t", "enemies": DB.stage_enemies(st), "on_end": func(win, info):
		res[0] = [win, info]
		return {}})
	await get_tree().process_frame
	var b = main.battle_layer.get_child(main.battle_layer.get_child_count() - 1)
	b.speed = 25
	Engine.time_scale = 25.0
	var t := 0.0
	while res[0] == null and t < 20.0:
		await get_tree().create_timer(0.2, true, false, true).timeout
		t += 0.2
	print("%s stage %s: my=%d enemy=%d -> %s" % [tag, DB.stage_name(st), G.team_power(), ep, str(res[0])])
	b.queue_free()
	Engine.time_scale = 1.0
	await get_tree().process_frame
