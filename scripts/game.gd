extends Node
## Состояние игрока, экономика, сейвы.

signal changed
signal heroes_changed
signal medal_unlocked(m: Dictionary)

## Сцены из tests/ пишут в свой файл и никогда не трогают настоящий сейв игрока.
var SAVE_PATH := _save_path()
const ENERGY_MAX := 60
const ENERGY_REGEN_SEC := 30
const STAGE_COST := 6
const AFK_MAX_SEC := 12 * 3600
const SUMMON_COST := 300
const SUMMON10_COST := 2700
const PITY := 50
const MAX_STARS := 6
const VIP_XP := [0, 100, 300, 600, 1000, 1500, 2200, 3000, 4000, 5500, 7270]
const VIP_PERKS := [
	"Ничего. Ты просто человек.",
	"Скорость боя x3",
	"+20% AFK-награды, золотая рамка в чате",
	"Кнопка \"Пропустить бой\"",
	"+2 попытки на арене в день",
	"Ежедневно +300 гемов в почте от NEKOREZKA",
	"+50% AFK-награды",
	"peppy лично пишет тебе письма",
	"Энергия восстанавливается в 2 раза быстрее",
	"Ник переливается радугой в чате",
	"Ты сам стал 727. WYSI.",
]
const DAILY_QUESTS := [
	{"k": "login", "name": "Зайти в игру", "goal": 1, "gems": 50},
	{"k": "battle", "name": "Провести 3 боя", "goal": 3, "gems": 100},
	{"k": "summon", "name": "Призвать героев 5 раз", "goal": 5, "gems": 150},
	{"k": "ad", "name": "Посмотреть 2 рекламы", "goal": 2, "gems": 200},
	{"k": "levelup", "name": "Прокачать героев 5 раз", "goal": 5, "gems": 100},
	{"k": "afk", "name": "Собрать AFK-сундук", "goal": 1, "gems": 50},
	{"k": "arena", "name": "Сразиться на арене 2 раза", "goal": 2, "gems": 100},
	{"k": "like", "name": "Лайкнуть видос NEKOREZKA", "goal": 1, "gems": 300},
	{"k": "osu", "name": "Сыграть в osu! (тренировка)", "goal": 1, "gems": 100},
]
const LOGIN_REWARDS := [
	{"gems": 100}, {"gems": 200}, {"tickets": 1}, {"gems": 300}, {"tickets": 3}, {"gems": 727}, {"t727": 1},
]

## osu!-медали. tier: 0 бронза, 1 серебро, 2 золото, 3 - 727.
const MEDAL_GEMS := [50, 100, 200, 727]
const MEDALS := [
	{"id": "first_pull", "name": "Первая доза", "desc": "Сделать первый призыв. Дальше будет только хуже.", "icon": "dice", "tier": 0},
	{"id": "pull_100", "name": "Гача-зависимость", "desc": "Сделать 100 призывов.", "icon": "shuffle", "tier": 1},
	{"id": "got_727", "name": "WYSI", "desc": "Выбить героя редкости 727.", "icon": "eye", "tier": 3},
	{"id": "got_mrekk", "name": "Бог аима", "desc": "Выбить mrekk.", "icon": "crosshair", "tier": 2},
	{"id": "got_shallah", "name": "Сверхсайянская форма", "desc": "Выбить OsuShallah.", "icon": "fire", "tier": 2},
	{"id": "star6", "name": "Шесть звёзд", "desc": "Поднять любого героя до 6★.", "icon": "star", "tier": 2},
	{"id": "first_win", "name": "Пасс", "desc": "Выиграть первый бой.", "icon": "check", "tier": 0},
	{"id": "first_loss", "name": "Skill issue", "desc": "Проиграть бой. Бывает.", "icon": "skull", "tier": 0},
	{"id": "ss", "name": "Фулл комбо", "desc": "Получить ранг SS в бою.", "icon": "award", "tier": 1},
	{"id": "chapter1", "name": "Слайдербрейк повержен", "desc": "Пройти первую главу кампании.", "icon": "map", "tier": 1},
	{"id": "arena1", "name": "1v1 me bro", "desc": "Победить на арене.", "icon": "trophy", "tier": 0},
	{"id": "osu_ss", "name": "Это не мобилка", "desc": "Получить SS в osu!-тренировке.", "icon": "music", "tier": 2},
	{"id": "tower10", "name": "Выше пиков", "desc": "Пройти 10 этажей Башни 727.", "icon": "rocket", "tier": 1},
	{"id": "tower27", "name": "Этаж 727", "desc": "Пройти 27 этажей Башни 727. Ну почти 727.", "icon": "rocket", "tier": 3},
	{"id": "tos3", "name": "Душа не продаётся", "desc": "Трижды отказаться от соглашения. Её всё равно забрали.", "icon": "ghost", "tier": 1},
	{"id": "scam", "name": "Айфон 27", "desc": "Поверить письму про бесплатный айфон.", "icon": "mail", "tier": 0},
	{"id": "rate1", "name": "Честный отзыв", "desc": "Поставить игре 1★ (засчитали как 5★).", "icon": "star", "tier": 0},
	{"id": "ads5", "name": "Рекламный зомби", "desc": "Посмотреть 5 реклам.", "icon": "tv", "tier": 1},
	{"id": "subscribed", "name": "Настоящий фанат", "desc": "Подписаться на NEKOREZKA.", "icon": "youtube", "tier": 3},
	{"id": "banned", "name": "Рестрикт", "desc": "Получить бан от колеса peppy.", "icon": "lock", "tier": 1},
	{"id": "jackpot", "name": "Везунчик", "desc": "Выбить джекпот на колесе peppy.", "icon": "sack", "tier": 2},
	{"id": "afk_full", "name": "Тронул траву", "desc": "Собрать полный AFK-сундук (12 часов без игры).", "icon": "hourglass", "tier": 1},
	{"id": "vip10", "name": "Кит", "desc": "Достигнуть VIP 10. Сколько выдержала мамина карта?", "icon": "crown", "tier": 3},
	{"id": "wysi_time", "name": "7:27", "desc": "Зайти в игру в 7:27. WYSI.", "icon": "clock", "tier": 3},
	{"id": "dev", "name": "Читер", "desc": "Найти режим разработчика.", "icon": "bug", "tier": 0},
	{"id": "trolled", "name": "Затролленный", "desc": "Купить ЗАПРЕТНЫЙ скин Pippi. Ну ты и...", "icon": "eye", "tier": 1},
	{"id": "story_skip", "name": "Сюжет для слабых", "desc": "Пропустить катсцену. Там же talala старался!", "icon": "ffwd", "tier": 0},
	{"id": "rot_ipal", "name": "Слушай", "desc": "Ответить на звонок chahmed228.", "icon": "phone", "tier": 1},
	{"id": "chahmed5", "name": "Бессмертный", "desc": "Напасть на chahmed228 5 раз. Он уже выехал.", "icon": "skull", "tier": 2},
	{"id": "gear_legend", "name": "Блатной", "desc": "Получить легендарный девайс.", "icon": "keyboard", "tier": 2},
	{"id": "full_setup", "name": "Сетап как у mrekk", "desc": "Собрать на одном герое полный блатной сетап.", "icon": "crown", "tier": 3},
]

## ---- Снаряжение (сетап): 4 слота, 3 редкости ----
const GEAR_SLOTS := [
	{"id": "kb", "name": "КЛАВА", "icon": "keyboard"},
	{"id": "tab", "name": "ПЛАНШЕТ", "icon": "pen"},
	{"id": "mon", "name": "МОНИК", "icon": "desktop"},
	{"id": "skin", "name": "СКИН", "icon": "palette"},
]
const GEAR_TIERS := ["БИЧ", "НОРМ", "БЛАТНОЙ"]
const GEAR_TIER_COLORS := [Color("9a9aa6"), Color("4fc0ff"), Color("ffb020")]
## bonus: hp/atk/def - проценты (0.1 = +10%), spd - плюс к скорости
const GEAR := [
	{"id": "kb_ardor", "slot": "kb", "t": 0, "name": "Ardor Gaming Blade", "desc": "С маркетплейса за 1990 ₽. Половина клавиш двоит, зато RGB.", "bonus": {"spd": 2, "atk": 0.04}},
	{"id": "kb_razer", "slot": "kb", "t": 1, "name": "Razer Huntsman Mini", "desc": "Оптические свитчи. Стримы идут ровнее (на 3%).", "bonus": {"spd": 5, "atk": 0.08}},
	{"id": "kb_wooting", "slot": "kb", "t": 2, "name": "Wooting 60HE", "desc": "Rapid Trigger. Ты стримишь 300 BPM, пока остальные 180.", "bonus": {"spd": 10, "atk": 0.15}},
	{"id": "tab_parblo", "slot": "tab", "t": 0, "name": "Parblo A610 Pro", "desc": "Дефолтный планшет. Аим кривой, но это не планшет виноват (планшет).", "bonus": {"atk": 0.06}},
	{"id": "tab_xppen", "slot": "tab", "t": 1, "name": "XP-Pen Deco 01 V2", "desc": "Нормальный планшет. Драйвер слетает раз в неделю.", "bonus": {"atk": 0.12, "def": 0.04}},
	{"id": "tab_wacom", "slot": "tab", "t": 2, "name": "Wacom CTL-472 · 1000 Гц", "desc": "Тот самый. Прошит на 1000 Гц. Аим как у mrekk (почти).", "bonus": {"atk": 0.25, "spd": 3}},
	{"id": "mon_60", "slot": "mon", "t": 0, "name": "Монитор 60 Гц", "desc": "Бабушкин ЭЛТ на табуретке. Кружки видно через раз.", "bonus": {"def": 0.05}},
	{"id": "mon_144", "slot": "mon", "t": 1, "name": "AOC 24G2 · 144 Гц", "desc": "Народный 144 Гц. Ридинг сразу +1★.", "bonus": {"def": 0.10, "spd": 3}},
	{"id": "mon_360", "slot": "mon", "t": 2, "name": "ASUS ROG · 360 Гц", "desc": "Для блатных. Видишь кружки раньше, чем маппер их поставил.", "bonus": {"def": 0.20, "spd": 6, "hp": 0.10}},
	{"id": "skin_default", "slot": "skin", "t": 0, "name": "Дефолт скин", "desc": "Скин по умолчанию. Играют на нём либо нубы, либо боги.", "bonus": {"hp": 0.06}},
	{"id": "skin_mrekk", "slot": "skin", "t": 1, "name": "Скин mrekk", "desc": "Скин как у mrekk. Скилл в комплект не входит.", "bonus": {"hp": 0.12, "atk": 0.05}},
	{"id": "skin_fakin", "slot": "skin", "t": 2, "name": "Скин Fakin Krakin", "desc": "Легендарный скин. Кружки сами просятся под курсор.", "bonus": {"hp": 0.22, "atk": 0.10, "def": 0.10}},
]
## ---- Гардероб Pippi: скины меняют её аватарку везде ----
const PIPPI_SKINS := [
	{"id": "classic", "name": "Классика", "desc": "Официальная Pippi. Наушники, улыбка, ноль скандалов.", "price": {}},
	{"id": "mascot2007", "name": "Best Mascot 2007", "desc": "Лучший маскот 2007 года. Подмигивает. Тебе. Лично.", "price": {"gems": 727}},
	{"id": "bunny", "name": "Банни-Pippi", "desc": "Ушки, колготки, хвостик. Тапок спрятан, но он рядом.", "price": {"gems": 1272}, "hot": true},
	{"id": "x18", "name": "ЗАПРЕТНЫЙ 18+", "desc": "Скин, который модерация osu! удалила через 7 минут после релиза. Купи - и сам поймёшь почему.", "price": {"gems": 2727}, "adult": true},
]

## полный блатной сетап на одном герое
const GEAR_SET_BONUS := {"hp": 0.10, "atk": 0.10, "def": 0.10, "spd": 5}
## лутбоксы: [id, название, цена, веса редкостей]
const GEAR_BOXES := [
	{"id": "avito", "name": "Коробка с Авито", "desc": "Б/У девайсы. Продавец написал \"работает, отвечаю\".", "gems": 250, "w": [75, 22, 3]},
	{"id": "dns", "name": "Коробка из DNS", "desc": "Новое, с гарантией. Бичевского не бывает.", "gems": 900, "w": [0, 80, 20]},
]

var s := {}
var dev_mode := false
var _save_queued := false


static func _save_path() -> String:
	for a in OS.get_cmdline_args():
		if a.replace("\\", "/").contains("tests/"):
			return "user://save727_test.json"
	return "user://save727.json"


func _ready() -> void:
	load_game()
	_daily_reset()


func _new_state() -> Dictionary:
	var now := now_sec()
	return {
		"name": L.t("Игрок") + str(randi_range(1000, 9999)),
		"pp": 8000, "gems": 2700, "hc": 1500, "tickets": 2, "t727": 0,
		"energy": ENERGY_MAX, "energy_ts": now,
		"heroes": {
			"hikkaska": {"lvl": 5, "stars": 1, "copies": 0},
			"somov": {"lvl": 5, "stars": 1, "copies": 0},
			"bunny": {"lvl": 5, "stars": 1, "copies": 0},
			"catgirl66": {"lvl": 5, "stars": 1, "copies": 0},
			"pippi": {"lvl": 5, "stars": 1, "copies": 0},
		},
		"team": ["hikkaska", "somov", "bunny", "catgirl66", "pippi"],
		"grades": {},
		"stage": 0, "afk_ts": now - 1800,
		"vip_xp": 0, "subscribed": false, "likes": 0, "like_ts": 0,
		"ads_today": 0, "ads_total": 0, "day": "",
		"pity": 0, "pulls": 0, "first10": true,
		"arena_rating": 1000, "arena_tickets": 5, "arena_wins": 0,
		"quests": {}, "quests_claimed": {},
		"login_idx": 0, "login_claimed_day": "",
		"mail": [
			{"id": "welcome", "from": "peppy", "title": L.t("Добро пожаловать в osu! LEGENDS"), "text": L.t("Привет! lazer уже вышел. Лагает? Мне похуй - вместо фикса теперь официальный клиент osu! LEGENDS. Держи гемы на первый призыв."), "gems": 1000, "claimed": false},
			{"id": "sub", "from": "NEKOREZKA", "title": L.t("VIP бесплатно?!"), "text": L.t("Мама карту не даёт? Есть способ: подпишись на мой канал в разделе VIP и получи VIP 5 + 727-билет. Проверка подписки работает (честно)."), "claimed": false},
			{"id": "comp", "from": L.t("Администрация"), "title": L.t("Компенсация за лаги"), "text": L.t("Приносим извинения за лаги на сервере RU-727. Лагов не было, но компенсация есть."), "gems": 500, "tickets": 3, "claimed": false},
			{"id": "scam", "from": "osu!support", "title": L.t("ВЫ ВЫИГРАЛИ iPHONE 27 PRO!!!"), "text": L.t("Поздравляем! Вы 1 000 000-й игрок! Нажмите \"Забрать\", чтобы получить iPhone 27 Pro Max Ultra."), "pp": 1, "claimed": false, "scam": true},
		],
		"boss_tries": 1, "boss_best": 0,
		"sound": true, "osu_best": 0,
		"seen_intro": false,
		"medals": {}, "tower": 0, "wheel_day": "",
		"story": {},
		"pippi_skin": "classic", "pippi_skins": ["classic"],
		"ev": {},
		"lang": "",
		"dms": [], "dm_unread": 0, "dm_last": "", "chahmed": 0,
		"gear": {"kb_ardor": 1, "tab_parblo": 1, "mon_60": 1, "skin_default": 2},
	}


# ---------------- время / сейвы ----------------
func now_sec() -> int:
	return int(Time.get_unix_time_from_system())


func today() -> String:
	return Time.get_date_string_from_system()


func load_game() -> void:
	s = _new_state()
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text())
		if data is Dictionary:
			for k in data:
				s[k] = data[k]
	# выкидываем героев, которых больше нет в игре (старые сейвы)
	for id in s.heroes.keys():
		if DB.hero(id).is_empty():
			s.heroes.erase(id)
	s.team = s.team.filter(func(x): return s.heroes.has(x))
	if s.heroes.is_empty():
		var fresh := _new_state()
		s.heroes = fresh.heroes
		s.team = fresh.team
	for m in s.get("mail", []):
		if m.get("id", "") == "sub":
			m.text = L.t("Мама карту не даёт? Есть способ: подпишись на мой канал в разделе VIP и получи VIP 5 + 727-билет. Проверка подписки работает (честно).")
		if m.get("id", "") == "welcome":
			m.text = L.t("Привет! lazer уже вышел. Лагает? Мне похуй - вместо фикса теперь официальный клиент osu! LEGENDS. Держи гемы на первый призыв.")
	if not s.pippi_skins is Array:
		s.pippi_skins = ["classic"]
	if not s.pippi_skin in s.pippi_skins:
		s.pippi_skin = "classic"
	L.set_lang(String(s.get("lang", "")))
	if not s.story is Dictionary:
		s.story = {}
	if not s.has("grades"):
		s.grades = {}
	if not s.gear is Dictionary:
		s.gear = {}
	for gid in s.gear.keys():
		if gear_info(gid).is_empty():
			s.gear.erase(gid)
		else:
			s.gear[gid] = int(s.gear[gid])
	# JSON возвращает float - приводим числа в героях
	for id in s.heroes:
		var h: Dictionary = s.heroes[id]
		h.lvl = int(h.lvl)
		h.stars = int(h.stars)
		h.copies = int(h.copies)


func save() -> void:
	if _save_queued:
		return
	_save_queued = true
	_do_save.call_deferred()


func _do_save() -> void:
	_save_queued = false
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(s))


## Полный сброс: удаляем сейв и начинаем как при первом запуске (язык, ник, соглашение, обучение).
func reset_save() -> void:
	dev_mode = false
	L.set_lang("")
	var sp := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(sp):
		DirAccess.remove_absolute(sp)
	s = _new_state()
	for k in get_meta_list():
		remove_meta(k)
	UI.forget_all_portraits()
	UI.overlay = null
	preload("res://scripts/dm.gd").reset()
	get_tree().reload_current_scene()


func _daily_reset() -> void:
	var d := today()
	if s.day != d:
		s.day = d
		s.ads_today = 0
		s.quests = {}
		s.quests_claimed = {}
		s.arena_tickets = 5 + (2 if vip_level() >= 4 else 0)
		s.boss_tries = 1
		if vip_level() >= 5:
			s.mail.push_front({"id": "vip" + d, "from": "NEKOREZKA", "title": L.t("VIP-бонус дня"), "text": L.t("Спасибо за подписку! Держи гемы."), "gems": 300, "claimed": false})
		if vip_level() >= 7:
			s.mail.push_front({"id": "peppy" + d, "from": "peppy", "title": L.t("привет"), "text": L.t("lazer лагает? не мои проблемы. играй в LEGENDS. держи pp."), "pp": 7270, "claimed": false})
		quest_add("login")
		save()


# ---------------- медали ----------------
func medal_info(id: String) -> Dictionary:
	for m in MEDALS:
		if m.id == id:
			return L.cached("medal:" + id, m, ["name", "desc"])
	return {}


func has_medal(id: String) -> bool:
	return s.medals.has(id)


## Выдать медаль (один раз). Анимацию показывает main, когда на экране нет боя/призыва.
func medal(id: String) -> void:
	if s.medals.has(id):
		return
	var m := medal_info(id)
	if m.is_empty():
		return
	s.medals[id] = now_sec()
	add({"gems": MEDAL_GEMS[m.tier]})
	medal_unlocked.emit(m)


# ---------------- валюты ----------------
func add(res: Dictionary) -> void:
	for k in res:
		if k in ["pp", "gems", "hc", "tickets", "t727", "energy"]:
			s[k] = int(s[k]) + int(res[k])
	save()
	changed.emit()


func can_pay(cost: Dictionary) -> bool:
	if dev_mode:
		return true
	for k in cost:
		if int(s[k]) < int(cost[k]):
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	if not dev_mode:
		for k in cost:
			s[k] = int(s[k]) - int(cost[k])
	save()
	changed.emit()
	return true


func update_energy() -> void:
	var now := now_sec()
	var regen := ENERGY_REGEN_SEC / (2 if vip_level() >= 8 else 1)
	if int(s.energy) >= ENERGY_MAX:
		s.energy_ts = now
		return
	var gained := (now - int(s.energy_ts)) / regen
	if gained > 0:
		s.energy = mini(ENERGY_MAX, int(s.energy) + gained)
		s.energy_ts = int(s.energy_ts) + gained * regen
		changed.emit()


func energy_next_sec() -> int:
	var regen := ENERGY_REGEN_SEC / (2 if vip_level() >= 8 else 1)
	return regen - (now_sec() - int(s.energy_ts)) % regen


# ---------------- VIP ----------------
func vip_level() -> int:
	var lv := 0
	for i in VIP_XP.size():
		if int(s.get("vip_xp", 0)) >= VIP_XP[i]:
			lv = i
	return lv


func add_vip(xp: int) -> void:
	var before := vip_level()
	s.vip_xp = int(s.vip_xp) + xp
	save()
	changed.emit()
	if vip_level() > before:
		UI.toast(L.t("VIP %d! Новые привилегии открыты") % vip_level(), Color("ffd84a"))
	if vip_level() >= 10:
		medal("vip10")


# ---------------- герои ----------------
func stats(id: String, lvl: int, stars: int, boss := false) -> Dictionary:
	var h := DB.hero(id)
	var role: Dictionary = DB.ROLES[h.role]
	var rm: float = DB.RARITY_MULT[h.r]
	var g := (1.0 + 0.12 * (lvl - 1)) * (1.0 + 0.25 * (stars - 1)) * rm
	var st := {
		"hp": int(role.hp * g), "atk": int(role.atk * g), "def": int(role.def * g),
		"spd": int(role.spd + h.get("spd", 0) + (stars - 1) * 2 + lvl * 0.15),
	}
	if boss:
		st.hp = int(st.hp * 2.6)
		st.atk = int(st.atk * 1.15)
	st["power"] = int(st.hp * 0.3 + st.atk * 3.0 + st.def * 2.0 + st.spd * 4.0)
	return st


func hero_stats(id: String) -> Dictionary:
	var o: Dictionary = s.heroes[id]
	var st := stats(id, o.lvl, o.stars)
	var b := gear_bonus(id)
	if not b.is_empty():
		st.hp = int(st.hp * (1.0 + b.get("hp", 0.0)))
		st.atk = int(st.atk * (1.0 + b.get("atk", 0.0)))
		st.def = int(st.def * (1.0 + b.get("def", 0.0)))
		st.spd = int(st.spd + b.get("spd", 0))
		st["power"] = int(st.hp * 0.3 + st.atk * 3.0 + st.def * 2.0 + st.spd * 4.0)
	return st


# ---------------- скины Pippi ----------------
func pippi_skin_info(id: String) -> Dictionary:
	for k in PIPPI_SKINS:
		if k.id == id:
			return L.cached("skin:" + id, k, ["name", "desc"])
	return {}


func has_pippi_skin(id: String) -> bool:
	return id in s.pippi_skins


func set_pippi_skin(id: String) -> void:
	if not has_pippi_skin(id):
		return
	s.pippi_skin = id
	UI.forget_portrait("pippi")
	save()
	heroes_changed.emit()
	changed.emit()


## Покупка: списывает цену, выдаёт Pippi (если её нет) и сразу надевает скин.
func buy_pippi_skin(id: String) -> bool:
	var info := pippi_skin_info(id)
	if info.is_empty() or has_pippi_skin(id):
		return false
	if not pay(info.price):
		return false
	s.pippi_skins.append(id)
	if not s.heroes.has("pippi"):
		give_hero("pippi")
	if info.get("adult", false):
		medal("trolled")
	set_pippi_skin(id)
	return true


# ---------------- снаряжение ----------------
func gear_info(gid: String) -> Dictionary:
	for g in GEAR:
		if g.id == gid:
			return L.cached("gear:" + gid, g, ["name", "desc"])
	return {}


func gear_of(hero_id: String) -> Dictionary:
	if not s.heroes.has(hero_id):
		return {}
	var o: Dictionary = s.heroes[hero_id]
	if not o.has("gear"):
		o["gear"] = {}
	return o.gear


func gear_count(gid: String) -> int:
	return int(s.gear.get(gid, 0))


func give_gear(gid: String, n := 1) -> void:
	s.gear[gid] = gear_count(gid) + n
	if int(gear_info(gid).get("t", 0)) == 2:
		medal("gear_legend")
	save()
	changed.emit()


## true, если на герое полный блатной сетап
func has_full_set(hero_id: String) -> bool:
	var g := gear_of(hero_id)
	for sl in GEAR_SLOTS:
		var gid: String = g.get(sl.id, "")
		if gid == "" or int(gear_info(gid).get("t", 0)) < 2:
			return false
	return true


func gear_bonus(hero_id: String) -> Dictionary:
	var g := gear_of(hero_id)
	if g.is_empty():
		return {}
	var b := {"hp": 0.0, "atk": 0.0, "def": 0.0, "spd": 0}
	for sl in g:
		var info := gear_info(g[sl])
		for k in info.get("bonus", {}):
			b[k] += info.bonus[k]
	if has_full_set(hero_id):
		for k in GEAR_SET_BONUS:
			b[k] += GEAR_SET_BONUS[k]
	return b


func equip(hero_id: String, gid: String) -> bool:
	var info := gear_info(gid)
	if info.is_empty() or gear_count(gid) <= 0:
		return false
	var g := gear_of(hero_id)
	var old: String = g.get(info.slot, "")
	if old != "":
		s.gear[old] = gear_count(old) + 1
	s.gear[gid] = gear_count(gid) - 1
	g[info.slot] = gid
	if has_full_set(hero_id):
		medal("full_setup")
	save()
	heroes_changed.emit()
	changed.emit()
	return true


func unequip(hero_id: String, slot: String) -> void:
	var g := gear_of(hero_id)
	var old: String = g.get(slot, "")
	if old == "":
		return
	s.gear[old] = gear_count(old) + 1
	g.erase(slot)
	save()
	heroes_changed.emit()
	changed.emit()


## Надевает лучшее из инвентаря, если оно лучше текущего. Возвращает, сколько слотов поменялось.
func auto_equip(hero_id: String) -> int:
	var n := 0
	for sl in GEAR_SLOTS:
		var cur: String = gear_of(hero_id).get(sl.id, "")
		var cur_t := int(gear_info(cur).get("t", -1)) if cur != "" else -1
		var best := ""
		var best_t := cur_t
		for g in GEAR:
			if g.slot == sl.id and gear_count(g.id) > 0 and int(g.t) > best_t:
				best = g.id
				best_t = int(g.t)
		if best != "":
			equip(hero_id, best)
			n += 1
	return n


## 3 одинаковых → 1 следующей редкости того же слота
func gear_merge(gid: String) -> String:
	var info := gear_info(gid)
	if info.is_empty() or int(info.t) >= 2 or gear_count(gid) < 3:
		return ""
	var up := ""
	for g in GEAR:
		if g.slot == info.slot and int(g.t) == int(info.t) + 1:
			up = g.id
	s.gear[gid] = gear_count(gid) - 3
	give_gear(up)
	return up


func roll_gear(weights: Array) -> String:
	var total := 0
	for w in weights:
		total += int(w)
	var x := randi() % maxi(1, total)
	var t := 0
	for i in weights.size():
		x -= int(weights[i])
		if x < 0:
			t = i
			break
	var pool := GEAR.filter(func(g): return int(g.t) == t)
	return pool[randi() % pool.size()].id


## Дроп с боя: шанс и редкость растут с прогрессом
func gear_drop(progress: int, guaranteed := false) -> String:
	if not guaranteed and randf() > 0.35:
		return ""
	var gid := roll_gear([maxi(20, 80 - progress), 18 + progress / 2, 2 + progress / 8])
	give_gear(gid)
	return gid


func power_of(id: String) -> int:
	return hero_stats(id).power


func team_power(team: Array = []) -> int:
	if team.is_empty():
		team = s.team
	var p := 0
	for id in team:
		if s.heroes.has(id):
			p += power_of(id)
	return p


func level_cap(stars: int) -> int:
	return 40 * stars


func levelup_cost(lvl: int) -> Dictionary:
	return {"pp": int(30 * pow(lvl, 1.55)), "hc": 8 * lvl}


func level_up(id: String) -> bool:
	var o: Dictionary = s.heroes[id]
	if o.lvl >= level_cap(o.stars):
		UI.toast(L.t("Достигнут кап уровня! Нужны звёзды (дубликаты)"), Color("ff5a5a"))
		return false
	if not pay(levelup_cost(o.lvl)):
		UI.toast(L.t("Не хватает PP или хиткружков! Посмотри рекламу :)"), Color("ff5a5a"))
		return false
	o.lvl += 1
	quest_add("levelup")
	save()
	heroes_changed.emit()
	return true


func star_up(id: String) -> bool:
	var o: Dictionary = s.heroes[id]
	if o.stars >= MAX_STARS:
		return false
	if o.copies < o.stars and not dev_mode:
		return false
	if not dev_mode:
		o.copies -= o.stars
	o.stars += 1
	save()
	heroes_changed.emit()
	if o.stars >= MAX_STARS:
		medal("star6")
	return true


func give_hero(id: String) -> bool:
	## true если новый
	if s.heroes.has(id):
		s.heroes[id].copies = int(s.heroes[id].copies) + 1
		return false
	s.heroes[id] = {"lvl": 1, "stars": 1, "copies": 0}
	return true


func sorted_heroes() -> Array:
	var ids: Array = s.heroes.keys()
	ids.sort_custom(func(a, b): return power_of(a) > power_of(b))
	return ids


# ---------------- призыв ----------------
func _roll_rarity(force_min := 0) -> int:
	if int(s.pity) >= PITY - 1:
		return 5 if randf() < 0.15 else 4
	var x := randf() * 100.0
	var acc := 0.0
	var r := 0
	for i in DB.RARITY_RATES.size():
		acc += DB.RARITY_RATES[i]
		if x < acc:
			r = i
			break
	return maxi(r, force_min)


## banner: "std" | "mrekk" | "peppy"
func summon(n: int, banner: String, use_t727 := false) -> Array:
	var res := []
	var guarantee := bool(s.first10) and n >= 10
	for i in n:
		var r: int
		if use_t727:
			r = 5
		else:
			var force := 3 if (guarantee and i == n - 1) else 0
			r = _roll_rarity(force)
		if r >= 4:
			s.pity = 0
		else:
			s.pity = int(s.pity) + 1
		var id: String
		var featured: String = {"mrekk": "mrekk", "peppy": "peppy"}.get(banner, "")
		if featured != "" and r >= 4 and randf() < 0.5:
			id = featured
		else:
			var p: Array = DB.pool(r)
			id = p[randi() % p.size()]
		var is_new := give_hero(id)
		res.append({"id": id, "r": r, "new": is_new})
		if r == 5:
			medal("got_727")
		if id == "mrekk":
			medal("got_mrekk")
		elif id == "osushallah":
			medal("got_shallah")
		s.pulls = int(s.pulls) + 1
		quest_add("summon")
	if n >= 10:
		s.first10 = false
	medal("first_pull")
	if int(s.pulls) >= 100:
		medal("pull_100")
	save()
	heroes_changed.emit()
	changed.emit()
	return res


# ---------------- AFK ----------------
func afk_rates() -> Dictionary:
	var st := int(s.stage)
	var mult := 1.0 + (0.2 if vip_level() >= 2 else 0.0) + (0.5 if vip_level() >= 6 else 0.0)
	return {"pp": (40.0 + 14.0 * st) * mult, "hc": (8.0 + 2.5 * st) * mult, "gems": 0.15 * mult}


func afk_pending() -> Dictionary:
	var sec := mini(now_sec() - int(s.afk_ts), AFK_MAX_SEC)
	var r := afk_rates()
	var m := sec / 60.0
	return {"pp": int(r.pp * m), "hc": int(r.hc * m), "gems": int(r.gems * m), "sec": sec}


func afk_collect() -> Dictionary:
	var p := afk_pending()
	if p.sec >= AFK_MAX_SEC:
		medal("afk_full")
	s.afk_ts = now_sec()
	add({"pp": p.pp, "hc": p.hc, "gems": p.gems})
	quest_add("afk")
	return p


func afk_fast() -> Dictionary:
	var r := afk_rates()
	var res := {"pp": int(r.pp * 120), "hc": int(r.hc * 120), "gems": int(r.gems * 120)}
	add(res)
	return res


# ---------------- задания ----------------
func quest_add(k: String, v := 1) -> void:
	s.quests[k] = int(s.quests.get(k, 0)) + v
	save()


func quest_ready_count() -> int:
	var c := 0
	for q in DAILY_QUESTS:
		if int(s.quests.get(q.k, 0)) >= q.goal and not s.quests_claimed.get(q.k, false):
			c += 1
	return c


# ---------------- Башня 727 ----------------
const TOWER_NAMES := [
	"Разминка на 2★", "Стримы 220 BPM", "Джампы через весь экран", "Тех-карта от твоего друга", "HDHR пасс",
	"Марафон на 10 минут", "Фермерская карта", "Карта, которую лавят", "Слайдеры-змеи", "Босс этажа",
	"Blue Zenith", "Freedom Dive", "Bad Apple на HD", "Карта с 1 нотой", "Анти-мод EZ",
	"Аспирин-карта", "Спиннер на 30 секунд", "DT на 300 BPM", "Лагает сервер", "Ещё один босс",
]


func tower_enemies(floor_n: int) -> Array:
	# только чётные этапы кампании: на них нет боссов глав (босс башни свой, каждые 10 этажей)
	var st := clampi(floor_n * 2 - 2, 0, DB.max_stage() - 2)
	var team: Array = DB.stage_enemies(st).duplicate(true)
	var extra := maxi(0, floor_n * 2 - DB.max_stage()) * 2
	for e in team:
		e.lvl = int(e.lvl) + extra
	if floor_n % 10 == 0:
		var bosses: Array = DB.CHAPTER_BOSSES
		team[2] = {"id": bosses[(floor_n / 10 - 1) % bosses.size()], "lvl": int(team[2].lvl) + 4, "stars": int(team[2].stars), "boss": true}
	return team


func tower_name(floor_n: int) -> String:
	return L.t(TOWER_NAMES[(floor_n - 1) % TOWER_NAMES.size()])


func tower_reward(floor_n: int) -> Dictionary:
	var r := {"gems": 30 + floor_n * 6, "pp": 300 + floor_n * 120}
	if floor_n % 5 == 0:
		r["tickets"] = 1
	if floor_n % 10 == 0:
		r.gems = int(r.gems) + 727
	if floor_n == 27:
		r["t727"] = 1
	return r


# ---------------- кампания ----------------
func stage_reward(stage: int) -> Dictionary:
	return {"pp": 400 + stage * 160, "hc": 80 + stage * 22, "gems": 60 + (240 if stage % 10 == 9 else 0)}


func fmt_time(sec: int) -> String:
	sec = maxi(sec, 0)
	return "%02d:%02d:%02d" % [sec / 3600, (sec / 60) % 60, sec % 60]
