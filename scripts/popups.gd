extends RefCounted
## Оверлеи в стиле osu!lazer: профиль героя, отряд, задания, уведомления, VIP, чат, мультиплеер, рейтинги, команда.

const OsuGame = preload("res://scripts/osu_game.gd")
const Gear = preload("res://scripts/gear.gd")
const Pippi = preload("res://scripts/pippi.gd")
const Story = preload("res://scripts/story.gd")
const DM = preload("res://scripts/dm.gd")


# ================= ГЕРОЙ = страница профиля osu! =================
static func hero_detail(id: String) -> void:
	var h := DB.hero(id)
	var ov := UI.screen_overlay(h.name, h.title, UI.IC.user, DB.rarity_color(h.r) if h.r < 5 else UI.PINK)
	var box: VBoxContainer = ov.body
	var build := [null]
	build[0] = func():
		for c in box.get_children():
			c.queue_free()
		var o: Dictionary = G.s.heroes[id]
		var st := G.hero_stats(id)
		# шапка профиля
		var top := UI.hbox(18)
		var card: Control = UI.hero_card(id, o.lvl, o.stars, Vector2(230, 296))
		top.add_child(card)
		var info := UI.vbox(8)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var chips := UI.hbox(6)
		chips.add_child(UI.chip(DB.RARITY_NAMES[h.r], DB.rarity_color(h.r), 15, Color("ffd966") if h.r >= 4 else null))
		chips.add_child(UI.star_chip(DB.star_rating(id), 15))
		info.add_child(chips)
		var fac: Dictionary = DB.FACTIONS[h.f]
		var role: Dictionary = DB.ROLES[h.role]
		var fr := UI.hbox(8)
		fr.add_child(UI.chip(fac.letter, fac.color, 15))
		fr.add_child(UI.label(L.t(fac.name) + "  ·  " + role.icon + " " + L.t(role.name), 17, UI.LIGHT, true))
		info.add_child(fr)
		# "pp" и ранг
		var rank := G.sorted_heroes().find(id) + 1
		var pr := UI.hbox(24)
		pr.add_child(UI.stat(L.t("Мощь"), UI.fmt_sep(st.power) + "pp", UI.PINK))
		pr.add_child(UI.stat(L.t("Ранг в отряде"), "#%d" % rank))
		info.add_child(pr)
		# уровень как level-бейдж профиля
		var lv := UI.hbox(10)
		var badge := UI.panel(UI.BG3, 8, UI.YELLOW, 2, 10)
		badge.add_child(UI.label(str(o.lvl), 22, UI.YELLOW, true, HORIZONTAL_ALIGNMENT_CENTER))
		lv.add_child(badge)
		var lbv := UI.vbox(2)
		lbv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbv.add_child(UI.progress(o.lvl, G.level_cap(o.stars), UI.YELLOW, 8))
		lbv.add_child(UI.label(L.t("кап уровня %d  ·  %d★") % [G.level_cap(o.stars), o.stars], 14, UI.LIGHT))
		lv.add_child(lbv)
		info.add_child(lv)
		top.add_child(info)
		box.add_child(top)
		# статы как "Ranked score / Accuracy / Play count"
		var sp := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
		var sg := GridContainer.new()
		sg.columns = 4
		sg.add_theme_constant_override("h_separation", 26)
		for pair in [["HP", st.hp], [L.t("АТАКА"), st.atk], [L.t("ЗАЩИТА"), st.def], [L.t("СКОРОСТЬ"), st.spd]]:
			sg.add_child(UI.stat(pair[0], UI.fmt_sep(pair[1])))
		sp.add_child(sg)
		box.add_child(sp)
		# сетап: клава, планшет, моник, скин
		box.add_child(Gear.setup_section(id, build[0]))
		if id == "pippi":
			var wb := UI.button(UI.IC.palette + L.t("  ГАРДЕРОБ PIPPI"), Color("ff66aa"), Vector2(0, 64), 22)
			wb.pressed.connect(func(): Pippi.wardrobe())
			box.add_child(wb)
		# ульта
		box.add_child(UI.section(L.t("Ульта"), UI.IC.bolt, UI.YELLOW))
		var up := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
		var uv := UI.vbox(4)
		uv.add_child(UI.title(h.ult.name, 26, UI.YELLOW))
		uv.add_child(UI.wrap_label(h.ult.desc, 18, UI.CONTENT))
		up.add_child(uv)
		box.add_child(up)
		box.add_child(UI.section(L.t("Обо мне"), UI.IC.chat, UI.BLUE))
		box.add_child(UI.wrap_label("\"%s\"" % h.quote, 20, UI.PINK))
		# прокачка
		box.add_child(UI.section(L.t("Прокачка"), UI.IC.up, Color("88da20")))
		var cost := G.levelup_cost(o.lvl)
		var cr := UI.hbox(10)
		cr.add_child(UI.label(L.t("Стоимость:"), 17, UI.LIGHT))
		var rr := UI.res_row(cost, 18, 24)
		cr.add_child(rr)
		box.add_child(cr)
		var row := UI.hbox(10)
		var b1 := UI.button(UI.IC.up + L.t("  +1 УРОВЕНЬ"), UI.PINK, Vector2(0, 68), 20)
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b1.pressed.connect(func():
			if G.level_up(id):
				Sfx.play("coin", 1.2)
				build[0].call())
		row.add_child(b1)
		var b10 := UI.button("+10", UI.BG2, Vector2(110, 68), 20)
		b10.pressed.connect(func():
			var n := 0
			for i in 10:
				if not G.level_up(id):
					break
				n += 1
			if n > 0:
				Sfx.play("coin", 1.3)
				UI.toast(L.t("+%d уровней!") % n, Color("88da20"), UI.IC.up)
			build[0].call())
		row.add_child(b10)
		var need: int = o.stars
		var sb := UI.button(UI.IC.star + " %d/%d" % [o.copies, need] if o.stars < G.MAX_STARS else UI.IC.star + " MAX", UI.YELLOW, Vector2(150, 68), 20)
		sb.disabled = (o.copies < need and not G.dev_mode) or o.stars >= G.MAX_STARS
		sb.pressed.connect(func():
			if G.star_up(id):
				Sfx.play("legend")
				UI.toast(L.t("%s теперь %d★! Кап уровня повышен.") % [h.name, G.s.heroes[id].stars], UI.YELLOW, UI.IC.star)
				build[0].call())
		row.add_child(sb)
		box.add_child(row)
		box.add_child(UI.label(L.t("Дубликаты из призыва дают звёзды. Звёзды поднимают кап уровня."), 14, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
	build[0].call()
	var in_team: bool = G.s.team.has(id)
	var tb := UI.button((UI.IC.x + L.t("  ИЗ ОТРЯДА")) if in_team else (UI.IC.plus + L.t("  В ОТРЯД")), UI.BG2 if in_team else Color("88b300"), Vector2(230, 64), 19)
	tb.pressed.connect(func():
		if G.s.team.has(id):
			G.s.team.erase(id)
			tb.text = UI.IC.plus + L.t("  В ОТРЯД")
		elif G.s.team.size() >= 5:
			UI.toast(L.t("В отряде уже 5 героев. Сначала убери кого-нибудь."), UI.RED, UI.IC.users)
			return
		else:
			G.s.team.append(id)
			tb.text = UI.IC.x + L.t("  ИЗ ОТРЯДА")
		G.save()
		G.heroes_changed.emit())
	ov.footer.add_child(tb)
	(ov.root as Control).tree_exited.connect(func():
		if is_instance_valid(UI.main) and UI.main.current in ["heroes", "home"]:
			UI.main.refresh_screen())


# ================= ОТРЯД =================
static func formation(on_go: Callable = Callable(), enemy_power := 0) -> void:
	var team: Array = G.s.team.duplicate()
	var ov := UI.screen_overlay(L.t("Отряд"), L.t("выбери до 5 героев  ·  танки встают вперёд"), UI.IC.users, UI.BLUE, false)
	var box: VBoxContainer = ov.body
	var slots := UI.hbox(8)
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	var pw := UI.hbox(24)
	pw.alignment = BoxContainer.ALIGNMENT_CENTER
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var redraw := [null]
	redraw[0] = func():
		for c in slots.get_children():
			c.queue_free()
		for i in 5:
			if i < team.size():
				var o: Dictionary = G.s.heroes[team[i]]
				var c: Control = UI.hero_card(team[i], o.lvl, o.stars, Vector2(116, 148))
				var tid: String = team[i]
				UI.on_tap(c, func():
					team.erase(tid)
					redraw[0].call())
				slots.add_child(c)
			else:
				var e := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 0)
				e.custom_minimum_size = Vector2(116, 148)
				e.add_child(UI.icon_label(UI.IC.plus, 28, UI.BG1))
				slots.add_child(e)
		for c in pw.get_children():
			c.queue_free()
		var p := G.team_power(team)
		pw.add_child(UI.stat(L.t("МОЩЬ ОТРЯДА"), UI.fmt_sep(p), Color("88da20") if enemy_power == 0 or p >= enemy_power else UI.ORANGE))
		if enemy_power > 0:
			pw.add_child(UI.stat(L.t("ВРАГИ"), UI.fmt_sep(enemy_power), UI.RED))
		for c in grid.get_children():
			c.selected = team.has(c.hero_id)
			c.queue_redraw()
	var make := func(id: String) -> Control:
		var o: Dictionary = G.s.heroes[id]
		var c: Control = UI.hero_card(id, o.lvl, o.stars, Vector2(160, 206))
		c.selected = team.has(id)
		UI.on_tap(c, func():
			if team.has(id):
				team.erase(id)
			elif team.size() < 5:
				team.append(id)
			else:
				UI.toast(L.t("Максимум 5 героев"), UI.RED, UI.IC.users)
			redraw[0].call())
		return c
	add_chunked(grid, G.sorted_heroes(), make)
	box.add_child(slots)
	box.add_child(pw)
	box.add_child(UI.scroll(grid))
	redraw[0].call()
	var auto := UI.button(UI.IC.wand + L.t("  АВТО"), UI.BG2, Vector2(150, 64), 19)
	auto.pressed.connect(func():
		team.clear()
		for id in G.sorted_heroes().slice(0, 5):
			team.append(id)
		redraw[0].call())
	ov.footer.add_child(auto)
	var save := func():
		G.s.team = team.duplicate()
		G.save()
		G.heroes_changed.emit()
	var root: Control = ov.root
	if on_go.is_valid():
		var go := UI.button(UI.IC.play + L.t("  В БОЙ"), UI.PINK, Vector2(190, 64), 21)
		go.pressed.connect(func():
			if team.is_empty():
				UI.toast(L.t("Отряд пуст!"), UI.RED, UI.IC.users)
				return
			save.call()
			UI.close_popup(root)
			on_go.call())
		ov.footer.add_child(go)
	else:
		var sv := UI.button(UI.IC.check + L.t("  ОК"), Color("88b300"), Vector2(150, 64), 21)
		sv.pressed.connect(func():
			save.call()
			UI.close_popup(root))
		ov.footer.add_child(sv)


# ================= ЗАДАНИЯ =================
static func quests() -> void:
	var ov := UI.screen_overlay(L.t("Задания"), L.t("обновляются каждый день"), UI.IC.list, Color("a5cc00"))
	var box: VBoxContainer = ov.body
	var build := [null]
	build[0] = func():
		for c in box.get_children():
			c.queue_free()
		for q in G.DAILY_QUESTS:
			var prog := mini(int(G.s.quests.get(q.k, 0)), q.goal)
			var done: bool = prog >= q.goal
			var claimed: bool = G.s.quests_claimed.get(q.k, false)
			var p := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
			var h := UI.hbox(14)
			h.add_child(UI.icon_label(UI.IC.check if claimed else (UI.IC.gift if done else UI.IC.dot), 26, Color("88da20") if done else UI.DIM))
			var v := UI.vbox(4)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(UI.label(q.name, 19, Color.WHITE if not claimed else UI.DIM, true))
			v.add_child(UI.progress(prog, q.goal, Color("88da20") if done else UI.PINK, 6))
			v.add_child(UI.label("%d / %d" % [prog, q.goal], 14, UI.LIGHT))
			h.add_child(v)
			h.add_child(UI.res_row({"gems": q.gems}, 18, 24))
			var b := UI.button(UI.IC.check if claimed else L.t("ЗАБРАТЬ"), Color("88b300") if done and not claimed else UI.BG2, Vector2(130, 54), 17)
			b.disabled = claimed or not done
			var qk: String = q.k
			var qg: int = q.gems
			b.pressed.connect(func():
				G.s.quests_claimed[qk] = true
				G.add({"gems": qg})
				Sfx.play("coin")
				UI.toast(L.t("+%d гемов") % qg, UI.BLUE, UI.IC.gem)
				build[0].call())
			h.add_child(b)
			p.add_child(h)
			box.add_child(p)
	build[0].call()


# ================= ПОЧТА = уведомления =================
static func mail() -> void:
	var ov := UI.screen_overlay(L.t("Уведомления"), L.t("письма от peppy, NEKOREZKA и \"поддержки\""), UI.IC.bell, UI.BLUE)
	var box: VBoxContainer = ov.body
	var build := [null]
	build[0] = func():
		for c in box.get_children():
			c.queue_free()
		if G.s.mail.is_empty():
			box.add_child(UI.label(L.t("Уведомлений нет. Даже peppy не пишет."), 20, UI.DIM, false, HORIZONTAL_ALIGNMENT_CENTER))
		for m in G.s.mail:
			var p := UI.panel(UI.BG4 if not m.claimed else UI.BG5, 10, Color.TRANSPARENT, 0, 0)
			var hh := UI.hbox(0)
			p.add_child(hh)
			var side := ColorRect.new()
			side.color = UI.PINK if not m.claimed else UI.BG3
			side.custom_minimum_size.x = 6
			hh.add_child(side)
			var v := UI.vbox(6)
			var mc := UI.margin(v, 14, 12)
			mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hh.add_child(mc)
			var th := UI.hbox(8)
			th.add_child(UI.icon_label(UI.IC.mail, 16, UI.PINK))
			th.add_child(UI.label(m.from, 16, UI.PINK, true))
			th.add_child(UI.spacer())
			if not m.claimed:
				th.add_child(UI.chip(L.t("НОВОЕ"), UI.PINK, 13))
			v.add_child(th)
			v.add_child(UI.label(m.title, 20, Color.WHITE, true))
			v.add_child(UI.wrap_label(m.text, 16, UI.LIGHT))
			var att := {}
			for k in ["gems", "pp", "tickets", "t727", "hc"]:
				if m.has(k):
					att[k] = m[k]
			var row := UI.hbox(10)
			if not att.is_empty() and not m.get("scam", false):
				var rr := UI.res_row(att, 18, 24)
				rr.alignment = BoxContainer.ALIGNMENT_BEGIN
				row.add_child(rr)
			row.add_child(UI.spacer())
			if not m.claimed:
				var b := UI.button(L.t("ЗАБРАТЬ") if not att.is_empty() else L.t("ПРОЧИТАНО"), UI.PINK, Vector2(160, 50), 16)
				var mm: Dictionary = m
				b.pressed.connect(func():
					mm.claimed = true
					if mm.get("scam", false):
						Sfx.play("error")
						G.medal("scam")
						UI.message(L.t("ЭТО БЫЛ СКАМ"), L.t("Никакого айфона нет. Ты получил 1 pp.\nНе переходи по ссылкам из почты. Даже в мемной игре."), L.t("ОК"), null, UI.IC.skull)
						G.add({"pp": 1})
					elif not att.is_empty():
						G.add(att)
						UI.reward_popup(att)
					else:
						G.save()
					if mm.id == "sub" and not G.s.subscribed:
						UI.main.ads.subscribe_flow()
					build[0].call())
				row.add_child(b)
			v.add_child(row)
			box.add_child(p)
	build[0].call()


static func mail_unread() -> int:
	var n := 0
	for m in G.s.mail:
		if not m.claimed:
			n += 1
	return n


# ================= VIP =================
static func vip() -> void:
	var ov := UI.screen_overlay("VIP", L.t("привилегии за донат, подписку, лайки и рекламу."), UI.IC.crown, UI.YELLOW)
	var box: VBoxContainer = ov.body
	var lv := G.vip_level()
	var top := UI.hbox(18)
	var big := UI.title("VIP %d" % lv, 64, UI.YELLOW)
	top.add_child(big)
	var pv := UI.vbox(6)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nxt := mini(lv + 1, G.VIP_XP.size() - 1)
	var bar := UI.progress(int(G.s.vip_xp) - G.VIP_XP[lv], maxi(1, G.VIP_XP[nxt] - G.VIP_XP[lv]), UI.YELLOW, 10)
	pv.add_child(UI.gap(10))
	pv.add_child(bar)
	pv.add_child(UI.label(L.t("%d / %d VIP-опыта") % [int(G.s.vip_xp), G.VIP_XP[nxt]] if lv < 10 else L.t("МАКСИМУМ. ТЫ - 727."), 16, UI.LIGHT, true))
	top.add_child(pv)
	box.add_child(top)
	for i in range(1, G.VIP_PERKS.size()):
		var unlocked := i <= lv
		var p := UI.panel(UI.BG4 if unlocked else UI.BG5, 10, UI.YELLOW if unlocked else Color.TRANSPARENT, 2 if unlocked else 0, 12)
		var h := UI.hbox(12)
		h.add_child(UI.chip("VIP %d" % i, UI.YELLOW if unlocked else UI.BG3, 15))
		var l := UI.wrap_label(G.VIP_PERKS[i], 17, Color.WHITE if unlocked else UI.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(UI.icon_label(UI.IC.check if unlocked else UI.IC.lock, 18, Color("88da20") if unlocked else UI.DIM))
		p.add_child(h)
		box.add_child(p)
	var root: Control = ov.root
	var b1 := UI.button(UI.IC.youtube if not G.s.subscribed else UI.IC.check, UI.YT_RED, Vector2(90, 64), 24)
	b1.pressed.connect(func():
		UI.close_popup(root)
		UI.main.ads.subscribe_flow())
	var b2 := UI.button(UI.IC.like + " +150", UI.PINK, Vector2(120, 64), 19)
	b2.pressed.connect(func():
		UI.close_popup(root)
		UI.main.ads.like_flow())
	var b3 := UI.button(UI.IC.tv + " +60", UI.BG2, Vector2(110, 64), 19)
	b3.pressed.connect(func():
		UI.close_popup(root)
		UI.main.ads.offer_ad(L.t("+60 VIP-опыта и +50 гемов"), func():
			G.add({"gems": 50})
			UI.reward_popup({"gems": 50})))
	for b in [b1, b2, b3]:
		ov.footer.add_child(b)


# ================= ЧАТ (как в lazer) =================
static func chat(start := "#russian") -> void:
	var ov := UI.screen_overlay(L.t("Чат"), L.t("%d пользователей в сети") % randi_range(7000, 7270), UI.IC.chat, UI.PINK, false)
	(ov.root as Control).set_meta("dm_chat", true)
	var box: VBoxContainer = ov.body
	var cur := [start]
	var chans := UI.hbox(6)
	box.add_child(chans)
	var list := UI.vbox(2)
	var sc := UI.scroll(list)
	box.add_child(sc)
	var add_msg := func(m: Array):
		var mc: String = m[4] if m.size() > 4 else "#russian"
		if mc != cur[0]:
			return
		if mc == "@dm":
			DM.mark_read()
		var h := UI.hbox(10)
		var t := Time.get_datetime_dict_from_unix_time(int(m[5]) + int(Time.get_time_zone_from_system().bias) * 60) if m.size() > 5 else Time.get_time_dict_from_system()
		h.add_child(UI.label("%02d:%02d" % [t.hour, t.minute], 14, UI.DIM))
		var vip_n := int(m[2])
		var bot: bool = m[0] == "BanchoBot" or m[0] == DM.CHAHMED
		var nick_col: Color = UI.PINK if m[3] else (Color("ff5a5a") if bot else (UI.YELLOW if vip_n >= 5 else ([UI.BLUE, Color("88da20"), UI.ORANGE, UI.PURPLE][absi(hash(m[0])) % 4])))
		var nl := UI.label(m[0], 17, nick_col, true, HORIZONTAL_ALIGNMENT_RIGHT)
		nl.custom_minimum_size.x = 170
		nl.clip_text = true
		h.add_child(nl)
		var tl := UI.wrap_label(m[1], 17, UI.YELLOW if bot else UI.CONTENT)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tl)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.sb(Color(1, 0.4, 0.67, 0.12) if m[3] else (Color(1, 0.35, 0.35, 0.08) if bot else Color(0, 0, 0, 0)), 6, Color.TRANSPARENT, 0, 6))
		row.add_child(h)
		list.add_child(row)
		if list.get_child_count() > 80:
			list.get_child(0).queue_free()
		sc.set_deferred("scroll_vertical", 999999)
	var le := LineEdit.new()
	var fill := [null]
	fill[0] = func():
		for c in chans.get_children():
			c.queue_free()
		if cur[0] == "@dm":
			DM.mark_read()
		for t in ["#russian", "#osu", "#lobby", "#nekorezka", "@dm"]:
			var cap: String = t
			if t == "@dm":
				cap = UI.IC.dm + " " + L.t("ЛС") + (" %d" % DM.unread() if DM.unread() > 0 else "")
			var b := UI.button(cap, (UI.RED if t == "@dm" else UI.PINK) if t == cur[0] else (Color("7a1f2b") if t == "@dm" and DM.unread() > 0 else UI.BG3), Vector2(0, 44), 15)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func():
				Sfx.play("click")
				cur[0] = t
				fill[0].call())
			chans.add_child(b)
		for c in list.get_children():
			c.queue_free()
		if cur[0] == "@dm":
			var dl := DM.dms()
			if dl.is_empty():
				list.add_child(UI.wrap_label(L.t("Тут пишут те, кого ты обидел на арене. Пока тихо."), 17, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER))
			for d in dl:
				add_msg.call([d[0], d[1], 10 if d[0] == DM.CHAHMED else 0, d[2], "@dm", d[3]])
			var last := String(G.s.get("dm_last", ""))
			le.placeholder_text = L.t("ответить %s...") % last if last != "" else L.t("тебе пока никто не писал")
			return
		for m in UI.main.chat_log:
			add_msg.call(m)
		le.placeholder_text = L.t("напиши что-нибудь в %s...") % cur[0]
	var input := UI.hbox(8)
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size.y = 56
	le.add_theme_font_size_override("font_size", 19)
	input.add_child(le)
	var send := UI.button(UI.IC.send, UI.PINK, Vector2(70, 56), 22)
	input.add_child(send)
	box.add_child(input)
	fill[0].call()
	var do_send := func(_t = ""):
		var tx := le.text.strip_edges()
		if tx == "":
			return
		le.text = ""
		if cur[0] == "@dm":
			DM.reply(tx)
		else:
			UI.main.post_chat(tx, cur[0])
	send.pressed.connect(do_send)
	le.text_submitted.connect(do_send)
	UI.main.chat_added.connect(add_msg)
	(ov.root as Control).tree_exiting.connect(func(): UI.main.chat_added.disconnect(add_msg))


# ================= АРЕНА = мультиплеер-лобби =================
static func arena_rank(r: int) -> String:
	var ranks := [[0, L.t("Бронза")], [1100, L.t("Серебро")], [1250, L.t("Золото")], [1400, L.t("Платина")], [1600, L.t("Алмаз")], [1800, L.t("Мастер")], [2100, L.t("Грандмастер")], [2727, L.t("727 ЛЕГЕНДА")]]
	var out := L.t("Бронза")
	for x in ranks:
		if r >= x[0]:
			out = x[1]
	return out


static func _gen_opponent(rng: RandomNumberGenerator) -> Dictionary:
	var my := G.team_power()
	var lvl := 1
	var cnt := 0
	for id in G.s.team:
		if G.s.heroes.has(id):
			lvl += int(G.s.heroes[id].lvl)
			cnt += 1
	lvl = maxi(1, lvl / maxi(1, cnt))
	var all := DB.all_summonable()
	var team := []
	var diff := rng.randf_range(0.75, 1.25)
	for i in 5:
		team.append({"id": all[rng.randi() % all.size()], "lvl": maxi(1, int(lvl * diff) + rng.randi_range(-2, 2)), "stars": rng.randi_range(1, 2)})
	var p := 0
	for e in team:
		p += G.stats(e.id, e.lvl, e.stars).power
	return {"name": DB.random_nick(rng), "team": team, "power": p, "rating": int(G.s.arena_rating) + rng.randi_range(-120, 150), "vip": rng.randi_range(0, 10), "diff": float(p) / maxi(1, my), "toxic": rng.randf() < DM.TOXIC_CHANCE}


## chahmed228: слабый отряд из обычных героев (его победит даже новичок), звонит, когда проиграет.
static func _chahmed_opponent(rng: RandomNumberGenerator) -> Dictionary:
	var o := _gen_opponent(rng)
	var lvl := 0
	var cnt := 0
	for id in G.s.team:
		if G.s.heroes.has(id):
			lvl += int(G.s.heroes[id].lvl)
			cnt += 1
	lvl = maxi(1, lvl / maxi(1, cnt) / 2)
	var commons: Array = DB._pools[0]
	var team := []
	for i in 5:
		team.append({"id": commons[rng.randi() % commons.size()], "lvl": lvl, "stars": 1})
	o.team = team
	var p := 0
	for e in team:
		p += G.stats(e.id, e.lvl, e.stars).power
	o.name = DM.CHAHMED
	o.power = p
	o.diff = float(p) / maxi(1, G.team_power())
	o.rating = int(G.s.arena_rating) + 227
	o.vip = 10
	o.chahmed = true
	return o


static func arena() -> void:
	var r := int(G.s.arena_rating)
	var ov := UI.screen_overlay(L.t("Мультиплеер"), L.t("арена 1v1  ·  рейтинг %d (%s)  ·  попыток %d") % [r, arena_rank(r), int(G.s.arena_tickets)], UI.IC.trophy, Color("ee3399"))
	var box: VBoxContainer = ov.body
	var root: Control = ov.root
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var maps := ["Blue Zenith", "Freedom Dive", "Big Black", "Sidetracked Day", "Team Magma & Aqua Leader Battle", "Galaxy Collapse", "The Big Black", "Image Material", "Harumachi Clover", "Centipede"]
	var ch_slot := rng.randi() % 5
	for i in 5:
		var o := _chahmed_opponent(rng) if i == ch_slot else _gen_opponent(rng)
		var danger: bool = o.get("chahmed", false)
		var sr := clampf(3.0 + o.diff * 3.0, 1.0, 9.5)
		var p := UI.panel(Color("2a1418") if danger else UI.BG4, 10, Color("ff3355") if danger else Color.TRANSPARENT, 2 if danger else 0, 0)
		var hh := UI.hbox(0)
		p.add_child(hh)
		var side := ColorRect.new()
		side.color = Color("ff3355") if danger else Color("88da20")
		side.custom_minimum_size.x = 6
		hh.add_child(side)
		var h := UI.hbox(12)
		var mc := UI.margin(h, 12, 10)
		mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hh.add_child(mc)
		var e0: Dictionary = o.team[0]
		if danger and DM.avatar_tex():
			var ap := UI.panel(Color.BLACK, 8, Color("ff3355"), 2, 0)
			ap.clip_contents = true
			ap.custom_minimum_size = Vector2(84, 104)
			var at := TextureRect.new()
			at.texture = DM.avatar_tex()
			at.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			at.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			ap.add_child(at)
			h.add_child(ap)
		else:
			var c: Control = UI.hero_card(e0.id, e0.lvl, e0.stars, Vector2(84, 104))
			c.show_name = false
			h.add_child(c)
		var v := UI.vbox(3)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t1 := UI.hbox(6)
		t1.add_child(UI.chip(L.t("ОПАСНО") if danger else L.t("ОТКРЫТО"), Color("ff3355") if danger else Color("88da20"), 12))
		t1.add_child(UI.label("%s's game" % o.name, 18, Color("ff6680") if danger else Color.WHITE, true))
		v.add_child(t1)
		if danger:
			var hits := int(G.s.get("chahmed", 0))
			v.add_child(UI.label(L.t("VIP 727  ·  не побеждай его. он позвонит") if hits == 0 else L.t("ты нападал %d раз. он знает твой адрес") % hits, 14, Color("ff8899"), true))
		var t2 := UI.hbox(6)
		t2.add_child(UI.star_chip(sr, 13))
		var mp: String = maps[rng.randi() % maps.size()]
		t2.add_child(UI.label(mp, 15, UI.LIGHT))
		v.add_child(t2)
		v.add_child(UI.label(L.t("%s %s  ·  рейтинг %d  ·  1/2 игроков") % [UI.IC.fist, UI.fmt(o.power), o.rating], 15, UI.RED if o.diff > 1.0 else Color("88da20"), true))
		h.add_child(v)
		var b := UI.button(L.t("НАПАСТЬ") if danger else L.t("ВОЙТИ"), UI.RED if danger else UI.PINK, Vector2(110, 60), 17)
		b.pressed.connect(func():
			if int(G.s.arena_tickets) <= 0 and not G.dev_mode:
				UI.main.ads.offer_ad(L.t("+1 попытка арены"), func(): G.s.arena_tickets = int(G.s.arena_tickets) + 1; G.save(); UI.toast(L.t("+1 попытка"), Color("88da20"), UI.IC.ticket))
				return
			UI.close_popup(root)
			G.s.arena_tickets = int(G.s.arena_tickets) - 1
			G.quest_add("arena")
			var on_end := func(win: bool, _info: Dictionary):
				var delta := (randi_range(18, 32) + (40 if danger else 0)) if win else -randi_range(8, 16)
				if danger:
					DM.chahmed_result(win)
				elif o.toxic:
					DM.toxic_result(o.name, win)
				G.s.arena_rating = maxi(0, int(G.s.arena_rating) + delta)
				if win:
					G.s.arena_wins = int(G.s.arena_wins) + 1
					G.medal("arena1")
				UI.toast(L.t("Рейтинг арены %+d") % delta, Color("88da20") if win else UI.RED, UI.IC.trophy)
				var rew := {"gems": 60, "pp": 1500} if win else {"pp": 300}
				G.add(rew)
				return rew
			var go := func(): UI.main.start_battle({"mode": "arena", "title": "%s vs %s  ·  %s" % [G.s.name, o.name, mp], "sr": sr, "enemies": o.team, "on_end": on_end})
			if danger:
				DM.chahmed_attack(go)
			else:
				go.call())
		h.add_child(b)
		box.add_child(p)
	var lb := UI.button(UI.IC.ranking + L.t("  РЕЙТИНГИ"), UI.BG2, Vector2(200, 64), 19)
	lb.pressed.connect(func(): leaderboard())
	ov.footer.add_child(lb)
	Story.once("tut_arena")


# ================= РЕЙТИНГИ =================
static func leaderboard() -> void:
	var ov := UI.screen_overlay(L.t("Рейтинги"), L.t("арена  ·  сервер RU-727  ·  сезон 727"), UI.IC.ranking, UI.YELLOW)
	var box: VBoxContainer = ov.body
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(G.today())
	var my := int(G.s.arena_rating)
	var rows := []
	var top_names := ["mrekk_fan_2009", "WYSI_727", "NEKOREZKA_TOP", "Shige_Enjoyer", "chocomint_lover", "TalalaArmy", "pippi_slipper", "BlueZenith1xMiss", "OsuShallahReal", "ChiconyFan"]
	for i in 30:
		var nm: String = top_names[i] if i < top_names.size() else DB.random_nick(rng)
		rows.append([nm, 3500 - i * 55 - rng.randi_range(0, 40), rng.randf_range(96.0, 99.9), rng.randi_range(500, 9000), false])
	rows.append([G.s.name, my, rng.randf_range(80, 95), int(G.s.arena_wins) + 1, true])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var head := UI.hbox(10)
	for hd in [["#", 54], [L.t("игрок"), 0], [L.t("точность"), 100], [L.t("игр"), 70], [L.t("рейтинг"), 90]]:
		var l := UI.label(hd[0], 14, UI.DIM, true)
		if hd[1] > 0:
			l.custom_minimum_size.x = hd[1]
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(l)
	box.add_child(UI.margin(head, 12, 0))
	for i in rows.size():
		var row: Array = rows[i]
		var place := i + 1
		var p := UI.panel(Color(1, 0.4, 0.67, 0.25) if row[4] else (UI.BG4 if i % 2 == 0 else UI.BG5), 8, Color.TRANSPARENT, 0, 10)
		var h := UI.hbox(10)
		var rl := UI.label("#%d" % place if not row[4] or place <= 31 else "#%d" % (place + 4000), 18, [UI.YELLOW, Color("dddddd"), Color("cd7f32")][place - 1] if place <= 3 else Color.WHITE, true)
		rl.custom_minimum_size.x = 54
		h.add_child(rl)
		var nl := UI.label(row[0], 18, Color.WHITE, true)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		h.add_child(nl)
		var al := UI.label("%.2f%%" % row[2], 16, UI.LIGHT)
		al.custom_minimum_size.x = 100
		h.add_child(al)
		var pl := UI.label(UI.fmt(row[3]), 16, UI.LIGHT)
		pl.custom_minimum_size.x = 70
		h.add_child(pl)
		var rt := UI.label(UI.fmt_sep(row[1]), 18, UI.PINK, true)
		rt.custom_minimum_size.x = 90
		h.add_child(rt)
		p.add_child(h)
		box.add_child(p)


# ================= КОМАНДА (клан) =================
static func clan() -> void:
	var ov := UI.screen_overlay(DB.CLAN_NAME, L.t("osu! teams  ·  уровень 27  ·  30/30 участников  ·  глава nekorezka"), UI.IC.users, Color("3f7fd1"))
	var box: VBoxContainer = ov.body
	var root: Control = ov.root
	box.add_child(UI.section(L.t("Клан-босс"), UI.IC.skull, UI.RED))
	var bp := UI.panel(UI.BG4, 10, Color.TRANSPARENT, 0, 14)
	var bh := UI.hbox(14)
	var bc: Control = UI.hero_card("relax", 99, 6, Vector2(140, 180))
	bc.badge = "BOSS"
	bh.add_child(bc)
	var bv := UI.vbox(6)
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_child(UI.title(L.t("Relax-Читер"), 30, UI.RED))
	bv.add_child(UI.wrap_label(L.t("Бессмертный аимбот. Бей сколько успеешь за 45 ходов."), 16, UI.LIGHT))
	var sh := UI.hbox(22)
	sh.add_child(UI.stat(L.t("РЕКОРД"), UI.fmt_sep(int(G.s.boss_best)), UI.YELLOW))
	sh.add_child(UI.stat(L.t("ПОПЫТОК"), str(int(G.s.boss_tries)), UI.BLUE))
	bv.add_child(sh)
	var fight := UI.button(UI.IC.fist + L.t("  АТАКОВАТЬ"), UI.RED, Vector2(0, 60), 20)
	fight.pressed.connect(func():
		var go := func():
			UI.close_popup(root)
			var lvl := 30 + int(G.s.stage) * 2
			var on_end := func(_win: bool, info: Dictionary):
				var dmg: int = info.boss_dmg
				G.s.boss_best = maxi(int(G.s.boss_best), dmg)
				var rew := {"gems": clampi(dmg / 400, 30, 1500), "pp": dmg / 20, "hc": dmg / 80}
				G.add(rew)
				return rew
			UI.main.start_battle({"mode": "boss", "title": L.t("КЛАН-БОСС: Relax-Читер"), "sr": 9.27, "enemies": [{"id": "relax", "lvl": lvl, "stars": 6, "boss": true}], "on_end": on_end})
		if int(G.s.boss_tries) > 0 or G.dev_mode:
			G.s.boss_tries = maxi(0, int(G.s.boss_tries) - 1)
			go.call()
		else:
			UI.main.ads.offer_ad(L.t("+1 попытка на клан-босса"), func(): go.call()))
	bv.add_child(fight)
	bh.add_child(bv)
	bp.add_child(bh)
	box.add_child(bp)
	box.add_child(UI.section(L.t("Участники"), UI.IC.users, UI.BLUE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 727
	var pool := DB.all_summonable()
	var members := [["nekorezka", L.t("Глава"), 10, "pippi"]]
	for i in 14:
		members.append([DB.random_nick(rng), L.t("Офицер") if i < 3 else L.t("Участник"), rng.randi_range(0, 10), pool[rng.randi() % pool.size()]])
	var ids := G.sorted_heroes()
	members.insert(5, [G.s.name, L.t("Новичок"), G.vip_level(), ids[0] if not ids.is_empty() else "pippi"])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for m in members:
		var me: bool = m[0] == G.s.name
		var p := UI.panel(Color(1, 0.4, 0.67, 0.2) if me else UI.BG4, 10, Color.TRANSPARENT, 0, 8)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := UI.hbox(10)
		var av: Control = UI.hero_card(m[3], 1, 1, Vector2(48, 48))
		av.show_name = false
		av.show_level = false
		h.add_child(av)
		var v := UI.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := UI.label(m[0], 16, Color.WHITE, true)
		nl.clip_text = true
		nl.custom_minimum_size.x = 150
		v.add_child(nl)
		var online := me or rng.randf() < 0.7
		v.add_child(UI.label(("%s  " % UI.IC.circle) + m[1], 13, Color("88da20") if online else UI.DIM))
		h.add_child(v)
		p.add_child(h)
		grid.add_child(p)
	box.add_child(grid)


# ================= OSU! =================
static func osu_training() -> void:
	var g: Control = OsuGame.new()
	g.theme = UI.theme
	UI.overlay.add_child(g)


## Добавляет карточки порциями по кадрам, чтобы большие сетки не фризили открытие.
static func add_chunked(grid: Control, ids: Array, make: Callable, first := 16, per_frame := 12) -> void:
	var i := 0
	var n := first
	while i < ids.size():
		if not is_instance_valid(grid) or grid.is_queued_for_deletion():
			return
		for k in n:
			if i >= ids.size():
				break
			grid.add_child(make.call(ids[i]))
			i += 1
		n = per_frame
		if i < ids.size():
			await UI.get_tree().process_frame
