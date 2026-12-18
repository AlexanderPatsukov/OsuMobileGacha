extends Node
## Все данные игры: герои, редкости, фракции, мемы, фейковые игроки.

# Редкость = сложность карты в osu! (цвета как у star rating в lazer)
const RARITY_NAMES := ["EASY", "NORMAL", "HARD", "INSANE", "EXPERT", "727"]
const RARITY_SHORT := ["N", "R", "SR", "SSR", "UR", "727"]
const RARITY_COLORS := [
	Color("4fc0ff"), Color("7cff4f"), Color("f6f05c"), Color("ff4e6f"), Color("c645b8"), Color("18158e")]
const RARITY_STARS := [[1.2, 2.0], [2.0, 2.7], [2.7, 4.0], [4.0, 5.3], [5.3, 6.5], [7.27, 7.27]]
# шансы призыва в процентах (сумма = 100)
const RARITY_RATES := [40.0, 30.0, 18.0, 9.0, 2.73, 0.27]
const RARITY_MULT := [1.0, 1.25, 1.55, 1.95, 2.4, 3.0]

# фракции рисуются как иконки модов
const FACTIONS := {
	"aim": {"name": "Аим", "letter": "AIM", "color": Color("ff6666"), "icon": ""},
	"spd": {"name": "Стрим", "letter": "SPD", "color": Color("ffcc22"), "icon": ""},
	"tec": {"name": "Тех", "letter": "TEC", "color": Color("b3d944"), "icon": ""},
	"leg": {"name": "Легенда", "letter": "LEG", "color": Color("aa88ff"), "icon": ""},
	"cht": {"name": "Читер", "letter": "RX", "color": Color("66ccff"), "icon": ""},
}
# кто кого бьёт сильнее
const ADVANTAGE := {"aim": "tec", "tec": "spd", "spd": "aim", "leg": "cht", "cht": "leg"}

const ROLES := {
	"dps": {"name": "Керри", "hp": 900, "atk": 120, "def": 40, "spd": 100, "icon": ""},
	"tank": {"name": "Танк", "hp": 1550, "atk": 70, "def": 85, "spd": 92, "icon": ""},
	"sup": {"name": "Сапорт", "hp": 1050, "atk": 85, "def": 50, "spd": 112, "icon": ""},
	"ctrl": {"name": "Контроль", "hp": 1150, "atk": 95, "def": 58, "spd": 106, "icon": ""},
}

# fx: nuke(m), aoe(m), multi(n,m), execute(m), heal(m), shield(m), buff_atk(v,turns), debuff_def(v,turns),
#     debuff_atk(v,turns), stun(n,turns), taunt(turns), energy(v), drain_energy(v), revive(pct), reset_on_kill, crit
var HEROES := [
	{"id": "cookiezi", "name": "Cookiezi", "title": "Отец Blue Zenith", "r": 5, "f": "leg", "role": "dps", "quote": "nathan on osu", "ult": {"name": "BLUE ZENITH 727", "shout": "727pp HD 1xMISS", "desc": "Бьёт всех на 300% и режет защиту на 30%. WYSI.", "fx": [{"t": "aoe", "m": 3.0}, {"t": "debuff_def", "v": 0.3, "turns": 2}]}},
	{"id": "mrekk", "name": "mrekk", "title": "Пожиратель PP", "r": 5, "f": "aim", "role": "dps", "spd": 12, "quote": "щас фкну, смотрите", "ult": {"name": "ГРАНИЦА 1000PP", "shout": "+1000pp", "desc": "Добивает самого слабого на 520%. Убил - ульта сразу снова заряжена.", "fx": [{"t": "execute", "m": 5.2}, {"t": "reset_on_kill"}]}},
	{"id": "peppy", "name": "peppy", "title": "Создатель Всего", "r": 5, "f": "leg", "role": "sup", "quote": "lazer выйдет скоро", "ult": {"name": "РЕЛИЗ LAZER", "shout": "OSU!LAZER RELEASED", "desc": "Хилит всех на 250%, воскрешает павших с 30% HP, +30% атаки.", "fx": [{"t": "heal", "m": 2.5}, {"t": "revive", "pct": 0.3}, {"t": "buff_atk", "v": 0.3, "turns": 2}]}},
	{"id": "osushallah", "name": "OsuShallah", "title": "Величайший Игрок Всех Времён", "r": 5, "f": "leg", "role": "dps", "spd": 6, "quote": "OSUSHALLAH DOESNT JOIN COLLAB, COLLAB JOINS OSUSHALLAH", "ult": {"name": "HDDTDTHR 6987pp", "shout": "DT ДВАЖДЫ", "desc": "Бьёт всех на 400%, потом ещё раз на 200%. Моды не складываются? У него складываются.", "fx": [{"t": "aoe", "m": 4.0}, {"t": "aoe", "m": 2.0}]}},
	{"id": "tom94", "name": "Tom94", "title": "Отец PP-Системы", "r": 5, "f": "tec", "role": "ctrl", "quote": "pp - это просто формула", "ult": {"name": "PP-РЕВОРК", "shout": "ALL PP RECALCULATED", "desc": "Бьёт всех на 150%, режет врагам атаку и защиту на 40%.", "fx": [{"t": "aoe", "m": 1.5}, {"t": "debuff_def", "v": 0.4, "turns": 2}, {"t": "debuff_atk", "v": 0.4, "turns": 2}]}},
	{"id": "whitecat", "name": "WhiteCat", "title": "Машина HDDT", "r": 4, "f": "spd", "role": "dps", "spd": 8, "quote": "DT? а что, без DT играют?", "ult": {"name": "БЕСКОНЕЧНЫЙ DT", "shout": "HDDT 99.8%", "desc": "8 ударов по случайным врагам по 75%.", "fx": [{"t": "multi", "n": 8, "m": 0.75}]}},
	{"id": "vaxei", "name": "Vaxei", "title": "Король Стримов", "r": 4, "f": "spd", "role": "dps", "spd": 6, "quote": "это не стрим, это разминка", "ult": {"name": "ДЕФСТРИМ 300BPM", "shout": "1/4 x 2000", "desc": "12 ударов по случайным врагам по 52%.", "fx": [{"t": "multi", "n": 12, "m": 0.52}]}},
	{"id": "talala", "name": "talala", "title": "Гордость RU-Сервера", "r": 4, "f": "tec", "role": "ctrl", "quote": "за родной сервер!", "ult": {"name": "ЗА РОДНОЙ СЕРВЕР", "shout": "RU > ALL", "desc": "Бьёт всех на 190%, станит двоих и вешает щит на команду.", "fx": [{"t": "aoe", "m": 1.9}, {"t": "stun", "n": 2, "turns": 1}, {"t": "shield", "m": 1.2}]}},
	{"id": "chicony", "name": "Chicony", "title": "Царь RU-Сервера", "r": 4, "f": "aim", "role": "dps", "spd": 5, "quote": "Leva_Russian был только началом", "ult": {"name": "RU #1", "shout": "ТОП-1 СТРАНЫ", "desc": "Гарантированный крит на 450% по задней линии.", "fx": [{"t": "nuke", "m": 4.5, "back": true, "crit": true}]}},
	{"id": "cryshina", "name": "cryshina", "title": "Номер Два Мира", "r": 4, "f": "aim", "role": "dps", "spd": 6, "quote": "второе место - тоже место", "ult": {"name": "GLOBAL #2", "shout": "#2", "desc": "6 ударов по 90%.", "fx": [{"t": "multi", "n": 6, "m": 0.9}]}},
	{"id": "lifeline", "name": "Lifeline", "title": "Аим Как у Бога", "r": 4, "f": "aim", "role": "dps", "spd": 5, "quote": "прыжки? какие прыжки?", "ult": {"name": "ПРЫЖОК ВЕРЫ", "shout": "1000x JUMP", "desc": "Гарантированный крит на 420% по задней линии.", "fx": [{"t": "nuke", "m": 4.2, "back": true, "crit": true}]}},
	{"id": "akolibed", "name": "Akolibed", "title": "Повелитель Альтов", "r": 4, "f": "tec", "role": "dps", "quote": "альт? я в нём живу", "ult": {"name": "АЛЬТ-МАСТЕР", "shout": "ZXZXZXZX", "desc": "Бьёт всех на 220% и высасывает 30 энергии.", "fx": [{"t": "aoe", "m": 2.2}, {"t": "drain_energy", "v": 30}]}},
	{"id": "ivaxa", "name": "Ivaxa", "title": "Восходящая Звезда", "r": 4, "f": "spd", "role": "dps", "spd": 7, "quote": "вчера топ-100, сегодня топ-3", "ult": {"name": "ЛЕСТНИЦА В ТОП", "shout": "RANK UP", "desc": "10 ударов по 55%.", "fx": [{"t": "multi", "n": 10, "m": 0.55}]}},
	{"id": "ninerik", "name": "NINERIK", "title": "Алгоритм Аима", "r": 4, "f": "aim", "role": "dps", "quote": "считаю углы прыжков", "ult": {"name": "ВЫЧИСЛЕНО", "shout": "CALCULATED", "desc": "Добивание на 450%.", "fx": [{"t": "execute", "m": 4.5}]}},
	{"id": "milosz", "name": "milosz", "title": "Польская Машина", "r": 4, "f": "tec", "role": "ctrl", "quote": "kurwa, FC", "ult": {"name": "ПОЛЬСКИЙ ХАРДРОК", "shout": "+HR +HD", "desc": "Бьёт всех на 170% и станит двоих.", "fx": [{"t": "aoe", "m": 1.7}, {"t": "stun", "n": 2, "turns": 1}]}},
	{"id": "roaz", "name": "roaz", "title": "Тот Самый \"its ok\"", "r": 4, "f": "tec", "role": "sup", "quote": "its ok", "ult": {"name": "ITS OK", "shout": "its ok", "desc": "Лечит всех на 250% и снимает дебаффы. Всё нормально.", "fx": [{"t": "heal", "m": 2.5}, {"t": "cleanse"}]}},
	{"id": "rafis", "name": "Rafis", "title": "Польский HR-Император", "r": 3, "f": "tec", "role": "ctrl", "quote": "HR - это стиль жизни", "ult": {"name": "HARD ROCK", "shout": "+HR", "desc": "Бьёт всех на 120% и режет защиту на 40%.", "fx": [{"t": "aoe", "m": 1.2}, {"t": "debuff_def", "v": 0.4, "turns": 2}]}},
	{"id": "btmc", "name": "BTMC", "title": "Громкий Стример", "r": 3, "f": "spd", "role": "tank", "quote": "ЧАТ, ВЫ ЭТО ВИДЕЛИ?!", "ult": {"name": "ОР В МИКРОФОН", "shout": "AAAAAAAAA", "desc": "Таунт на 2 хода, щит себе и +25% атаки команде.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 2.5}, {"t": "buff_atk", "v": 0.25, "turns": 2}]}},
	{"id": "aetrna", "name": "aetrna", "title": "Тихий Убийца", "r": 3, "f": "aim", "role": "dps", "quote": "...", "ult": {"name": "ТОЧНОСТЬ 99.9%", "shout": "SS", "desc": "Один удар на 350%.", "fx": [{"t": "nuke", "m": 3.5}]}},
	{"id": "angelsim", "name": "Angelsim", "title": "Ветеран Клика", "r": 3, "f": "aim", "role": "ctrl", "quote": "я кликал, когда ты не родился", "ult": {"name": "СТАРАЯ ШКОЛА", "shout": "2013 MOMENT", "desc": "200% по цели + стан на 2 хода.", "fx": [{"t": "nuke", "m": 2.0}, {"t": "stun_target", "turns": 2}]}},
	{"id": "rrtyui", "name": "Rrtyui", "title": "Олдскул Легенда", "r": 3, "f": "leg", "role": "sup", "quote": "раньше карты были сложнее", "ult": {"name": "НОСТАЛЬГИЯ", "shout": "OLD SKIN", "desc": "Лечит всех на 200% и снимает дебаффы.", "fx": [{"t": "heal", "m": 2.0}, {"t": "cleanse"}]}},
	{"id": "utami", "name": "Utami", "title": "Фарм-Тайфун", "r": 3, "f": "aim", "role": "dps", "quote": "ещё одна фарм-карта", "ult": {"name": "ФАРМ-ПАК", "shout": "+pp +pp +pp", "desc": "4 удара по 120%.", "fx": [{"t": "multi", "n": 4, "m": 1.2}]}},
	{"id": "mathi", "name": "Mathi", "title": "Мастер Ридинга", "r": 3, "f": "tec", "role": "sup", "quote": "читаю карту как книгу", "ult": {"name": "ИДЕАЛЬНЫЙ РИДИНГ", "shout": "AR11", "desc": "+40% атаки команде и +30 энергии всем.", "fx": [{"t": "buff_atk", "v": 0.4, "turns": 2}, {"t": "energy", "v": 30}]}},
	{"id": "gn", "name": "-GN", "title": "Древний Стример", "r": 3, "f": "spd", "role": "tank", "quote": "стамина бесконечная", "ult": {"name": "СТЕНА СТАМИНЫ", "shout": "220BPM x 10min", "desc": "Щит всей команде на 200% и таунт.", "fx": [{"t": "shield", "m": 2.0}, {"t": "taunt", "turns": 1}]}},
	{"id": "hvick", "name": "hvick225", "title": "Легенда Таймингов", "r": 3, "f": "leg", "role": "ctrl", "quote": "тайминг - это всё", "ult": {"name": "ИДЕАЛЬНЫЙ ТАЙМИНГ", "shout": "300 300 300", "desc": "Бьёт всех на 100% и станит всех на 1 ход.", "fx": [{"t": "aoe", "m": 1.0}, {"t": "stun", "n": 5, "turns": 1}]}},
	{"id": "freddie", "name": "Freddie Benson", "title": "Рекордсмен Скора", "r": 3, "f": "aim", "role": "dps", "quote": "скор решает", "ult": {"name": "СКОР-ВИНТ", "shout": "1B SCORE", "desc": "Добивание на 330%.", "fx": [{"t": "execute", "m": 3.3}]}},
	{"id": "aireu", "name": "Aireu", "title": "Ютубер-Стример", "r": 3, "f": "spd", "role": "tank", "quote": "не забудьте лайк", "ult": {"name": "СТРИМ-СНАЙПИНГ", "shout": "LIVE", "desc": "Таунт и щит всей команде на 150%.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield", "m": 1.5}]}},
	{"id": "zylice", "name": "Zylice", "title": "Тихий Стример", "r": 3, "f": "spd", "role": "dps", "quote": "тап-тап-тап", "ult": {"name": "ЗИЛАЙС-СТРИМ", "shout": "1/4 FOREVER", "desc": "5 ударов по 90%.", "fx": [{"t": "multi", "n": 5, "m": 0.9}]}},
	{"id": "sytho", "name": "sytho", "title": "Ветеран Топа", "r": 3, "f": "aim", "role": "dps", "quote": "я здесь давно", "ult": {"name": "ВЕТЕРАНСКИЙ ФЛИК", "shout": "FLICK", "desc": "Удар на 360%.", "fx": [{"t": "nuke", "m": 3.6}]}},
	{"id": "nyanpotato", "name": "NyanPotato", "title": "Кошачья Картошка", "r": 3, "f": "tec", "role": "ctrl", "quote": "ня", "ult": {"name": "НЯ-СТАН", "shout": "NYA~", "desc": "220% по цели и стан на 2 хода.", "fx": [{"t": "nuke", "m": 2.2}, {"t": "stun_target", "turns": 2}]}},
	{"id": "gnahus", "name": "gnahus", "title": "Аим-Мутант", "r": 3, "f": "aim", "role": "dps", "quote": "джампы на завтрак", "ult": {"name": "МУТАЦИЯ АИМА", "shout": "AIM++", "desc": "Добивание на 360%.", "fx": [{"t": "execute", "m": 3.6}]}},
	{"id": "killer2007", "name": "killer2007", "title": "Убийца из 2007-го", "r": 3, "f": "aim", "role": "dps", "quote": "родился в 2007, убиваю с тех пор", "ult": {"name": "КИЛЛСТРИК", "shout": "KILLSTREAK", "desc": "Удар на 360%. Убил - ульта снова заряжена.", "fx": [{"t": "nuke", "m": 3.6}, {"t": "reset_on_kill"}]}},
	{"id": "ploxaru", "name": "PLOXARU", "title": "Стрим-Пулемёт", "r": 3, "f": "spd", "role": "dps", "quote": "плохо? нет, PLOXARU", "ult": {"name": "ПУЛЕМЁТ", "shout": "RATATATA", "desc": "7 ударов по 65%.", "fx": [{"t": "multi", "n": 7, "m": 0.65}]}},
	{"id": "femkitty", "name": "femkitty", "title": "Кошка-Сапорт", "r": 3, "f": "leg", "role": "sup", "quote": "мяу", "ult": {"name": "МУРЧАНИЕ", "shout": "purr~", "desc": "Лечит всех на 220% и даёт +20 энергии.", "fx": [{"t": "heal", "m": 2.2}, {"t": "energy", "v": 20}]}},
	{"id": "enri", "name": "enri", "title": "Тех-Шторм", "r": 3, "f": "tec", "role": "dps", "quote": "слайдеры гнутся под меня", "ult": {"name": "ТЕХ-ШТОРМ", "shout": "SLIDER STORM", "desc": "Бьёт всех на 160%.", "fx": [{"t": "aoe", "m": 1.6}]}},
	{"id": "maliszewski", "name": "MALISZEWSKI", "title": "Капслок-Аимер", "r": 3, "f": "tec", "role": "ctrl", "quote": "ПОЧЕМУ Я КАПСОМ", "ult": {"name": "КАПСЛОК", "shout": "CAPS LOCK ON", "desc": "Бьёт всех на 110% и режет защиту на 35%.", "fx": [{"t": "aoe", "m": 1.1}, {"t": "debuff_def", "v": 0.35, "turns": 2}]}},
	{"id": "xootynator", "name": "xootynator", "title": "Стрим-Ветеран", "r": 3, "f": "spd", "role": "tank", "quote": "стримы - моя крепость", "ult": {"name": "КРЕПОСТЬ", "shout": "DEATHSTREAM WALL", "desc": "Таунт и огромный щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 3.2}]}},
	{"id": "fgsky", "name": "FGSky", "title": "Олдскул Мастер", "r": 3, "f": "leg", "role": "sup", "quote": "помню osu! 2012", "ult": {"name": "ЭПОХА 2012", "shout": "OLD OSU", "desc": "Лечит всех на 180% и +25% атаки.", "fx": [{"t": "heal", "m": 1.8}, {"t": "buff_atk", "v": 0.25, "turns": 2}]}},
	{"id": "idke", "name": "idke", "title": "Гений Тайминга", "r": 3, "f": "aim", "role": "dps", "quote": "1 мисс? нормально", "ult": {"name": "ПОЧТИ ИДЕАЛ", "shout": "99.98%", "desc": "Удар на 340%.", "fx": [{"t": "nuke", "m": 3.4}]}},
	{"id": "azer", "name": "Azer", "title": "Турнирный Ветеран", "r": 3, "f": "leg", "role": "ctrl", "quote": "OWC видел всё", "ult": {"name": "ТУРНИРНЫЙ ОПЫТ", "shout": "OWC", "desc": "Бьёт всех на 110% и станит двоих.", "fx": [{"t": "aoe", "m": 1.1}, {"t": "stun", "n": 2, "turns": 1}]}},
	{"id": "dustice", "name": "Dustice", "title": "Первый Стример", "r": 3, "f": "spd", "role": "dps", "quote": "я стримил до того, как это стало модно", "ult": {"name": "ПЕРВЫЙ СТРИМ", "shout": "ORIGINAL", "desc": "6 ударов по 70%.", "fx": [{"t": "multi", "n": 6, "m": 0.7}]}},
	{"id": "emilia", "name": "Emilia", "title": "Королева Ридинга", "r": 3, "f": "tec", "role": "ctrl", "quote": "вижу ноты заранее", "ult": {"name": "ПРЕДВИДЕНИЕ", "shout": "AR10.3", "desc": "180% по цели и стан на 2 хода.", "fx": [{"t": "nuke", "m": 1.8}, {"t": "stun_target", "turns": 2}]}},
	{"id": "karthy", "name": "Karthy", "title": "Хардрок-Ветеран", "r": 3, "f": "aim", "role": "dps", "quote": "HR без проблем", "ult": {"name": "ХАРДРОК-ФЛИК", "shout": "+HR", "desc": "Удар на 340%.", "fx": [{"t": "nuke", "m": 3.4}]}},
	{"id": "rustbell", "name": "Rustbell", "title": "Японская Легенда", "r": 3, "f": "leg", "role": "dps", "quote": "...", "ult": {"name": "ЯПОНСКИЙ АИМ", "shout": "RUSTBELL", "desc": "Удар на 330% по задней линии.", "fx": [{"t": "nuke", "m": 3.3, "back": true}]}},
	{"id": "alisa", "name": "Alisa", "title": "Маскот: Дух Ритма", "r": 3, "f": "leg", "role": "sup", "quote": "слушай ритм", "ult": {"name": "ЛУННЫЙ ТАНЕЦ", "shout": "~♪", "desc": "Лечит всех на 200% и +30 энергии.", "fx": [{"t": "heal", "m": 2.0}, {"t": "energy", "v": 30}]}},
	{"id": "mocha", "name": "Mocha", "title": "Маскот osu!taiko", "r": 3, "f": "leg", "role": "dps", "quote": "дон-дон-кац!", "ult": {"name": "БАРАБАННЫЙ ШТОРМ", "shout": "DON DON KA", "desc": "8 ударов по 60%.", "fx": [{"t": "multi", "n": 8, "m": 0.6}]}},
	{"id": "agentj", "name": "Agent J", "title": "Elite Beat Agent", "r": 3, "f": "leg", "role": "tank", "quote": "ОСУ! ТАТАКАЭ!", "ult": {"name": "EBA!", "shout": "OSU!", "desc": "Таунт, щит команде и +30% атаки.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield", "m": 1.2}, {"t": "buff_atk", "v": 0.3, "turns": 2}]}},
	{"id": "toy", "name": "Toy", "title": "Удобный Тостер", "r": 2, "f": "aim", "role": "dps", "quote": "тостер? я тостер", "ult": {"name": "ТОСТ", "shout": "*дзынь*", "desc": "Удар на 280%.", "fx": [{"t": "nuke", "m": 2.8}]}},
	{"id": "ekoro", "name": "Ekoro", "title": "Стиль Ретро", "r": 2, "f": "tec", "role": "sup", "quote": "классика не стареет", "ult": {"name": "РЕТРО-ХИЛ", "shout": "2008", "desc": "Лечит всех на 160%.", "fx": [{"t": "heal", "m": 1.6}]}},
	{"id": "aricin", "name": "Aricin", "title": "Хладнокровный", "r": 2, "f": "aim", "role": "ctrl", "quote": "без паники", "ult": {"name": "ЛЕДЯНОЙ АИМ", "shout": "FREEZE", "desc": "160% и стан на 1 ход.", "fx": [{"t": "nuke", "m": 1.6}, {"t": "stun_target", "turns": 1}]}},
	{"id": "dereban", "name": "Dereban", "title": "Аим-Акробат", "r": 2, "f": "aim", "role": "dps", "quote": "прыгаем!", "ult": {"name": "ТРОЙНОЙ ДЖАМП", "shout": "JUMP x3", "desc": "3 удара по 110%.", "fx": [{"t": "multi", "n": 3, "m": 1.1}]}},
	{"id": "varvalian", "name": "Varvalian", "title": "Стримо-Монстр", "r": 2, "f": "spd", "role": "dps", "quote": "тапаю быстрее света", "ult": {"name": "БЕРСТ", "shout": "1/4 BURST", "desc": "6 ударов по 55%.", "fx": [{"t": "multi", "n": 6, "m": 0.55}]}},
	{"id": "flyingtuna", "name": "FlyingTuna", "title": "Летающий Тунец", "r": 2, "f": "spd", "role": "ctrl", "quote": "буль", "ult": {"name": "ТУНЕЦ С НЕБА", "shout": "FISH", "desc": "110% всем, стан одному.", "fx": [{"t": "aoe", "m": 1.1}, {"t": "stun", "n": 1, "turns": 1}]}},
	{"id": "rohulk", "name": "Rohulk", "title": "Танк Альтов", "r": 2, "f": "tec", "role": "tank", "quote": "держу!", "ult": {"name": "ЩИТ АЛЬТА", "shout": "BLOCK", "desc": "Таунт + большой щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 3.0}]}},
	{"id": "andros", "name": "Andros", "title": "Тех-Ниндзя", "r": 2, "f": "tec", "role": "dps", "quote": "слайдеры - моё", "ult": {"name": "СЛАЙДЕР-ВИХРЬ", "shout": "SLIDER TECH", "desc": "150% всем.", "fx": [{"t": "aoe", "m": 1.5}]}},
	{"id": "badeu", "name": "badeu", "title": "Хардрок-Монстр", "r": 2, "f": "tec", "role": "ctrl", "quote": "HR без проблем", "ult": {"name": "CS7", "shout": "HR CS7", "desc": "200% по цели и -30% защиты всем.", "fx": [{"t": "nuke", "m": 2.0}, {"t": "debuff_def", "v": 0.3, "turns": 2}]}},
	{"id": "bubbleman", "name": "Bubbleman", "title": "Пузырь-Защитник", "r": 2, "f": "spd", "role": "tank", "quote": "пузырь!", "ult": {"name": "ПУЗЫРЬ", "shout": "BUBBLE", "desc": "Щит всей команде на 150%.", "fx": [{"t": "shield", "m": 1.5}]}},
	{"id": "ryuk", "name": "Ryuk", "title": "Реактор", "r": 2, "f": "aim", "role": "dps", "quote": "реакция 100мс", "ult": {"name": "РЕАКТОР", "shout": "AR10.3", "desc": "Удар на 260%.", "fx": [{"t": "nuke", "m": 2.6}]}},
	{"id": "welter", "name": "Welter", "title": "RU-Снайпер", "r": 2, "f": "aim", "role": "dps", "quote": "прицелился", "ult": {"name": "СНАЙПЕР", "shout": "HEADSHOT", "desc": "Удар на 270% по задней линии.", "fx": [{"t": "nuke", "m": 2.7, "back": true}]}},
	{"id": "alumetri", "name": "Alumetri", "title": "Стрим-Метроном", "r": 2, "f": "spd", "role": "dps", "quote": "ровно 200bpm", "ult": {"name": "МЕТРОНОМ", "shout": "TICK TOCK", "desc": "5 ударов по 60%.", "fx": [{"t": "multi", "n": 5, "m": 0.6}]}},
	{"id": "sharpsight", "name": "Sharpsight", "title": "Острый Глаз", "r": 2, "f": "aim", "role": "ctrl", "quote": "вижу всё", "ult": {"name": "ОСТРЫЙ ВЗГЛЯД", "shout": "SHARP", "desc": "180% по цели и стан.", "fx": [{"t": "nuke", "m": 1.8}, {"t": "stun_target", "turns": 1}]}},
	{"id": "din", "name": "-Din-", "title": "Тихий Техник", "r": 2, "f": "tec", "role": "dps", "quote": "-_-", "ult": {"name": "ДИН-ДОН", "shout": "-DIN-", "desc": "Бьёт всех на 140%.", "fx": [{"t": "aoe", "m": 1.4}]}},
	{"id": "apostol", "name": "Apostol", "title": "Святой Танк", "r": 2, "f": "leg", "role": "tank", "quote": "благословляю на FC", "ult": {"name": "БЛАГОСЛОВЕНИЕ", "shout": "AMEN", "desc": "Таунт и щит команде на 120%.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield", "m": 1.2}]}},
	{"id": "voprossoff", "name": "VoProSSoFF", "title": "Вопросов Нет", "r": 2, "f": "tec", "role": "sup", "quote": "вопросы?", "ult": {"name": "ОТВЕТ НА ВСЁ", "shout": "???", "desc": "Лечит всех на 160% и снимает дебаффы.", "fx": [{"t": "heal", "m": 1.6}, {"t": "cleanse"}]}},
	{"id": "redpixel", "name": "Red_Pixel", "title": "Красный Пиксель", "r": 2, "f": "spd", "role": "dps", "quote": "1 пиксель - 1 нота", "ult": {"name": "ПИКСЕЛЬ-ШТОРМ", "shout": "8-BIT", "desc": "6 ударов по 55%.", "fx": [{"t": "multi", "n": 6, "m": 0.55}]}},
	{"id": "demax", "name": "Demax", "title": "Демакс-Стена", "r": 2, "f": "tec", "role": "tank", "quote": "не пройдёшь", "ult": {"name": "СТЕНА", "shout": "MAX DEF", "desc": "Таунт и большой щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 2.8}]}},
	{"id": "windowlife", "name": "WindowLife", "title": "Живёт в Окне", "r": 2, "f": "aim", "role": "dps", "quote": "alt+tab - враг", "ult": {"name": "ОКОННЫЙ ФЛИК", "shout": "ALT+F4", "desc": "Добивание на 300%.", "fx": [{"t": "execute", "m": 3.0}]}},
	{"id": "jahkon", "name": "jahkon", "title": "Стрим-Ураган", "r": 2, "f": "spd", "role": "dps", "quote": "ещё быстрее", "ult": {"name": "УРАГАН", "shout": "BURST x2", "desc": "4 удара по 85%.", "fx": [{"t": "multi", "n": 4, "m": 0.85}]}},
	{"id": "asecretbox", "name": "ASecretBox", "title": "Секретная Коробка", "r": 2, "f": "tec", "role": "ctrl", "quote": "что внутри? не скажу", "ult": {"name": "СЕКРЕТ", "shout": "???", "desc": "150% по цели и стан на 2 хода.", "fx": [{"t": "nuke", "m": 1.5}, {"t": "stun_target", "turns": 2}]}},
	{"id": "abyssal", "name": "Abyssal", "title": "Из Бездны", "r": 2, "f": "leg", "role": "ctrl", "quote": "я смотрю в бездну", "ult": {"name": "БЕЗДНА", "shout": "ABYSS", "desc": "Бьёт всех на 100% и режет атаку на 30%.", "fx": [{"t": "aoe", "m": 1.0}, {"t": "debuff_atk", "v": 0.3, "turns": 2}]}},
	{"id": "mysliwy", "name": "Mysliwy", "title": "Охотник", "r": 2, "f": "aim", "role": "dps", "quote": "охочусь на pp", "ult": {"name": "ОХОТА", "shout": "HUNT", "desc": "Добивание на 290%.", "fx": [{"t": "execute", "m": 2.9}]}},
	{"id": "axarious", "name": "Axarious", "title": "Аим-Художник", "r": 2, "f": "aim", "role": "dps", "quote": "джампы - это искусство", "ult": {"name": "ШТРИХ", "shout": "ART", "desc": "Удар на 270%.", "fx": [{"t": "nuke", "m": 2.7}]}},
	{"id": "paraqeet", "name": "Paraqeet", "title": "Попугай-Стример", "r": 2, "f": "spd", "role": "ctrl", "quote": "чирик", "ult": {"name": "ЧИРИК-СТАН", "shout": "TWEET", "desc": "120% всем, стан одному.", "fx": [{"t": "aoe", "m": 1.2}, {"t": "stun", "n": 1, "turns": 1}]}},
	{"id": "micca", "name": "Micca", "title": "Тех-Мастер", "r": 2, "f": "tec", "role": "dps", "quote": "техно", "ult": {"name": "ТЕХНО", "shout": "TECH", "desc": "Бьёт всех на 140%.", "fx": [{"t": "aoe", "m": 1.4}]}},
	{"id": "woey", "name": "Woey", "title": "Стрим-Бык", "r": 2, "f": "spd", "role": "tank", "quote": "бодаюсь стримами", "ult": {"name": "БЫЧИЙ СТРИМ", "shout": "MOO", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 2.6}]}},
	{"id": "exgon", "name": "Exgon", "title": "Древний Сапорт", "r": 2, "f": "leg", "role": "sup", "quote": "раньше было лучше", "ult": {"name": "ПАМЯТЬ", "shout": "2010", "desc": "Лечит всех на 170%.", "fx": [{"t": "heal", "m": 1.7}]}},
	{"id": "bikko", "name": "Bikko", "title": "Олдскул Аимер", "r": 2, "f": "leg", "role": "dps", "quote": "2011 - мой год", "ult": {"name": "ОЛДСКУЛ", "shout": "CLASSIC", "desc": "Удар на 270%.", "fx": [{"t": "nuke", "m": 2.7}]}},
	{"id": "cptnxn", "name": "Cptnxn", "title": "Капитан", "r": 2, "f": "aim", "role": "dps", "quote": "капитан на мостике", "ult": {"name": "КОМАНДА \"ОГОНЬ\"", "shout": "FIRE!", "desc": "3 удара по 105%.", "fx": [{"t": "multi", "n": 3, "m": 1.05}]}},
	{"id": "smoogipoo", "name": "smoogipoo", "title": "Разработчик Lazer", "r": 2, "f": "tec", "role": "sup", "quote": "это не баг, это фича", "ult": {"name": "ХОТФИКС", "shout": "HOTFIX", "desc": "Лечит всех на 170% и снимает дебаффы.", "fx": [{"t": "heal", "m": 1.7}, {"t": "cleanse"}]}},
	{"id": "thepoon", "name": "ThePooN", "title": "Админ Турниров", "r": 2, "f": "tec", "role": "ctrl", "quote": "турнир начинается", "ult": {"name": "ТЕХ. ПАУЗА", "shout": "TECH PAUSE", "desc": "Станит троих случайных врагов.", "fx": [{"t": "stun", "n": 3, "turns": 1}]}},
	{"id": "monstrata", "name": "Monstrata", "title": "Мапер-Монстр", "r": 2, "f": "tec", "role": "ctrl", "quote": "ранкнул ещё одну", "ult": {"name": "РАНКЕД", "shout": "RANKED", "desc": "Бьёт всех на 100% и режет защиту.", "fx": [{"t": "aoe", "m": 1.0}, {"t": "debuff_def", "v": 0.3, "turns": 2}]}},
	{"id": "doomsday", "name": "Doomsday", "title": "Древний Мапер", "r": 2, "f": "leg", "role": "dps", "quote": "мои карты старше тебя", "ult": {"name": "ГРАФИТОВЫЙ АПОКАЛИПСИС", "shout": "DOOM", "desc": "Бьёт всех на 140%.", "fx": [{"t": "aoe", "m": 1.4}]}},
	{"id": "yuzu", "name": "Yuzu", "title": "Маскот osu!catch", "r": 2, "f": "leg", "role": "sup", "quote": "лови фрукты!", "ult": {"name": "ФРУКТОПАД", "shout": "CATCH!", "desc": "Лечит всех на 170%.", "fx": [{"t": "heal", "m": 1.7}]}},
	{"id": "tama", "name": "Tama", "title": "Маскот-Кошка", "r": 2, "f": "leg", "role": "ctrl", "quote": "мяу?", "ult": {"name": "КОШАЧИЙ ГИПНОЗ", "shout": "MEOW", "desc": "Станит двоих.", "fx": [{"t": "stun", "n": 2, "turns": 1}]}},
	{"id": "aiko", "name": "Aiko", "title": "Маскот-Певица", "r": 2, "f": "leg", "role": "sup", "quote": "спою для тебя", "ult": {"name": "ПЕСНЯ", "shout": "♪♪♪", "desc": "+30% атаки и +25 энергии команде.", "fx": [{"t": "buff_atk", "v": 0.3, "turns": 2}, {"t": "energy", "v": 25}]}},
	{"id": "chirou", "name": "Chirou", "title": "Маскот в Капюшоне", "r": 2, "f": "leg", "role": "ctrl", "quote": "...", "ult": {"name": "ТИХИЙ ШАГ", "shout": "SHH", "desc": "150% по цели и стан.", "fx": [{"t": "nuke", "m": 1.5}, {"t": "stun_target", "turns": 1}]}},
	{"id": "sotarks", "name": "Sotarks", "title": "Фабрика Фарм-Карт", "r": 1, "f": "tec", "role": "sup", "quote": "ещё 5 карт к вечеру", "ult": {"name": "ФАРМ-КАРТА", "shout": "RANKED!", "desc": "Лечит всех на 140% и даёт +20 энергии.", "fx": [{"t": "heal", "m": 1.4}, {"t": "energy", "v": 20}]}},
	{"id": "kosmonautas", "name": "Kosmonautas", "title": "Космонавт", "r": 1, "f": "spd", "role": "dps", "quote": "в космос!", "ult": {"name": "ОРБИТА", "shout": "TO THE MOON", "desc": "3 удара по 100%.", "fx": [{"t": "multi", "n": 3, "m": 1.0}]}},
	{"id": "wubwoofwolf", "name": "WubWoofWolf", "title": "Пёс Древности", "r": 1, "f": "leg", "role": "tank", "quote": "гав", "ult": {"name": "ГАВ", "shout": "WOOF", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 2.0}]}},
	{"id": "pippi", "name": "Pippi", "title": "Маскот с Тапком", "r": 1, "f": "leg", "role": "sup", "quote": "не забудь про перерыв!", "ult": {"name": "ТАПОК ПИППИ", "shout": "*шлёп*", "desc": "Лечит всех на 150%.", "fx": [{"t": "heal", "m": 1.5}]}},
	{"id": "gamer228666", "name": "gamer228666", "title": "Геймер с Ником-Мемом", "r": 1, "f": "spd", "role": "dps", "quote": "228", "ult": {"name": "НИК-ПОДСТАВА", "shout": "228", "desc": "3 удара по 95%.", "fx": [{"t": "multi", "n": 3, "m": 0.95}]}},
	{"id": "willsmith", "name": "will smith", "title": "Тот Самый Уилл Смит", "r": 1, "f": "leg", "role": "ctrl", "quote": "держи мои pp при себе", "ult": {"name": "ПОЩЁЧИНА", "shout": "*ШЛЁП*", "desc": "170% по цели и стан.", "fx": [{"t": "nuke", "m": 1.7}, {"t": "stun_target", "turns": 1}]}},
	{"id": "jessepinkman", "name": "Jesse Pinkman", "title": "Варит PP", "r": 1, "f": "tec", "role": "dps", "quote": "варим pp, бро", "ult": {"name": "ХИМИЯ", "shout": "SCIENCE!", "desc": "Бьёт всех на 120%.", "fx": [{"t": "aoe", "m": 1.2}]}},
	{"id": "worsthr", "name": "worst hr player", "title": "Худший HR-Игрок (врёт)", "r": 1, "f": "tec", "role": "ctrl", "quote": "я плохо играю HR (неправда)", "ult": {"name": "СКРОМНОСТЬ", "shout": "+HR (плохо)", "desc": "Режет защиту всем на 35%.", "fx": [{"t": "nuke", "m": 1.2}, {"t": "debuff_def", "v": 0.35, "turns": 2}]}},
	{"id": "aimbotcone", "name": "aimbotcone", "title": "Просто Конус", "r": 1, "f": "aim", "role": "dps", "quote": "я конус", "ult": {"name": "КОНУС", "shout": "CONE", "desc": "Удар на 240%.", "fx": [{"t": "nuke", "m": 2.4}]}},
	{"id": "urcute", "name": "ur cute", "title": "Делает Комплименты", "r": 1, "f": "leg", "role": "sup", "quote": "ты милый", "ult": {"name": "КОМПЛИМЕНТ", "shout": "ur cute", "desc": "Лечит всех на 140%.", "fx": [{"t": "heal", "m": 1.4}]}},
	{"id": "boredyes", "name": "bored yes", "title": "Скучающий Гений", "r": 1, "f": "spd", "role": "ctrl", "quote": "скучно", "ult": {"name": "ЗЕВОК", "shout": "*зевает*", "desc": "Станит двоих.", "fx": [{"t": "stun", "n": 2, "turns": 1}]}},
	{"id": "pishifat", "name": "pishifat", "title": "Учитель Маппинга", "r": 1, "f": "tec", "role": "sup", "quote": "давайте разберём эту карту", "ult": {"name": "РАЗБОР КАРТЫ", "shout": "MAPPING 101", "desc": "+30% атаки команде.", "fx": [{"t": "buff_atk", "v": 0.3, "turns": 2}]}},
	{"id": "nevo", "name": "Nevo", "title": "Мапер-Художник", "r": 1, "f": "tec", "role": "dps", "quote": "рисую карты", "ult": {"name": "КРАСИВЫЙ ПАТТЕРН", "shout": "PATTERN", "desc": "Бьёт всех на 110%.", "fx": [{"t": "aoe", "m": 1.1}]}},
	{"id": "loctav", "name": "Loctav", "title": "Старый Модератор", "r": 1, "f": "leg", "role": "tank", "quote": "правила есть правила", "ult": {"name": "БАН-ХАММЕР", "shout": "BANNED", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 2.2}]}},
	{"id": "nekodex", "name": "nekodex", "title": "Композитор osu!", "r": 1, "f": "leg", "role": "sup", "quote": "circles!", "ult": {"name": "CIRCLES!", "shout": "♪ circles ♪", "desc": "Лечит всех на 130% и +20 энергии.", "fx": [{"t": "heal", "m": 1.3}, {"t": "energy", "v": 20}]}},
	{"id": "lliavka", "name": "LLIaBKa", "title": "Шавка", "r": 1, "f": "spd", "role": "tank", "quote": "тяф", "ult": {"name": "ТЯФ-ТЯФ", "shout": "ТЯФ", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 1.9}]}},
	{"id": "maria", "name": "Maria", "title": "Маскот-Ди-Джей", "r": 1, "f": "leg", "role": "sup", "quote": "держи бит", "ult": {"name": "БИТ-ДРОП", "shout": "DROP", "desc": "+25% атаки команде.", "fx": [{"t": "buff_atk", "v": 0.25, "turns": 2}]}},
	{"id": "ryuuta", "name": "Ryuuta", "title": "Маскот-Школьник", "r": 1, "f": "leg", "role": "dps", "quote": "ОСУ!", "ult": {"name": "ШКОЛЬНЫЙ УДАР", "shout": "OSU!", "desc": "Удар на 220%.", "fx": [{"t": "nuke", "m": 2.2}]}},
	{"id": "don", "name": "Don", "title": "Барабан osu!taiko", "r": 1, "f": "leg", "role": "tank", "quote": "дон!", "ult": {"name": "ДОН-ДОН", "shout": "DON!", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 2.0}]}},
	{"id": "somov", "name": "napadenie somov", "title": "Нападение Сомов", "r": 0, "f": "spd", "role": "dps", "quote": "сомы атакуют", "ult": {"name": "СТАЯ СОМОВ", "shout": "*буль-буль*", "desc": "3 удара по 70%.", "fx": [{"t": "multi", "n": 3, "m": 0.7}]}},
	{"id": "chicken10", "name": "chicken_10", "title": "Чокер 99.9%", "r": 0, "f": "aim", "role": "dps", "quote": "ну на последней ноте...", "ult": {"name": "ПОЧТИ FC", "shout": "COMBO BREAK", "desc": "Удар на 400%, но 50% шанс чокнуть.", "fx": [{"t": "nuke", "m": 4.0, "miss": 0.5}]}},
	{"id": "hikkaska", "name": "HikkaSka", "title": "Мамкин Стример", "r": 0, "f": "spd", "role": "tank", "quote": "подписывайтесь, ставьте лайки", "ult": {"name": "ДОНАТ-АЛЕРТ", "shout": "СПАСИБО ЗА 0₽", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 1.6}]}},
	{"id": "catgirl66", "name": "Catgirl66", "title": "Кошкодевочка-Хилер", "r": 0, "f": "leg", "role": "sup", "quote": "ня~", "ult": {"name": "КОШАЧЬЯ ЛАПКА", "shout": "nya", "desc": "Лечит всех на 120%.", "fx": [{"t": "heal", "m": 1.2}]}},
	{"id": "temka", "name": "temka na", "title": "Тёмка на...", "r": 0, "f": "aim", "role": "dps", "quote": "а что такое pp?", "ult": {"name": "СЛУЧАЙНЫЙ КЛИК", "shout": "x0.1 combo", "desc": "Удар на 160%.", "fx": [{"t": "nuke", "m": 1.6}]}},
	{"id": "pinkeye", "name": "PinkEyeFan2013", "title": "Тачпадер", "r": 0, "f": "tec", "role": "ctrl", "quote": "я на тачпаде, не судите", "ult": {"name": "ТАЧПАД-СТАН", "shout": "???", "desc": "Удар + стан на 1 ход.", "fx": [{"t": "nuke", "m": 1.0}, {"t": "stun_target", "turns": 1}]}},
	{"id": "minhoca", "name": "MINHOCA LOKA", "title": "Безумный Червь", "r": 0, "f": "tec", "role": "ctrl", "quote": "у меня интернет", "ult": {"name": "ЛАГ-СПАЙК", "shout": "999ms", "desc": "Станит двоих случайных.", "fx": [{"t": "stun", "n": 2, "turns": 1}]}},
	{"id": "bunny", "name": "bunnylikemoney", "title": "Кролик-Мажор", "r": 0, "f": "aim", "role": "dps", "quote": "люблю деньги (мамины)", "ult": {"name": "ФЛИК МЫШКОЙ", "shout": "*скрип коврика*", "desc": "Удар на 180%.", "fx": [{"t": "nuke", "m": 1.8}]}},
	{"id": "kita", "name": "My Angel Kita", "title": "Ангел-Хранитель", "r": 0, "f": "leg", "role": "sup", "quote": "я охраняю твой комбо", "ult": {"name": "НИМБ", "shout": "*halo*", "desc": "Щит всей команде на 100%.", "fx": [{"t": "shield", "m": 1.0}]}},
	{"id": "arnold", "name": "Arnold24x24", "title": "Терминатор 24x24", "r": 0, "f": "tec", "role": "tank", "quote": "I'll be back", "ult": {"name": "24x24", "shout": "BACK", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 1.5}]}},
	{"id": "ufo", "name": "TTv_UFO", "title": "НЛО-Стример", "r": 0, "f": "spd", "role": "dps", "quote": "нас похитили", "ult": {"name": "ПОХИЩЕНИЕ", "shout": "UFO", "desc": "2 удара по 110%.", "fx": [{"t": "multi", "n": 2, "m": 1.1}]}},
	{"id": "choofy", "name": "Choofy", "title": "Чуфи", "r": 0, "f": "aim", "role": "dps", "quote": "чуф-чуф", "ult": {"name": "ЧУФ", "shout": "CHOO", "desc": "Удар на 170%.", "fx": [{"t": "nuke", "m": 1.7}]}},
	{"id": "pipipupu", "name": "Pipipupu997", "title": "Пипипупу", "r": 0, "f": "spd", "role": "ctrl", "quote": "пипипупу", "ult": {"name": "ПУПУ", "shout": "pipipupu", "desc": "Стан одному.", "fx": [{"t": "stun", "n": 1, "turns": 1}]}},
	{"id": "zeroblue", "name": "Zero blue", "title": "Шрек Лёша", "r": 0, "f": "leg", "role": "tank", "quote": "это моё болото", "ult": {"name": "БОЛОТО", "shout": "LESHA", "desc": "Таунт и щит себе.", "fx": [{"t": "taunt", "turns": 2}, {"t": "shield_self", "m": 1.7}]}},
	{"id": "nbss", "name": "nbss", "title": "Тень в Темноте", "r": 0, "f": "tec", "role": "dps", "quote": "...", "ult": {"name": "ТЕНЬ", "shout": "*шорох*", "desc": "Бьёт всех на 80%.", "fx": [{"t": "aoe", "m": 0.8}]}},
	{"id": "relax", "name": "Relax-Читер", "title": "Аимбот 3000", "r": 4, "f": "cht", "role": "dps", "mob": true, "quote": "я просто хорошо играю", "ult": {"name": "АИМБОТ", "shout": "1000% ACC", "desc": "Бьёт всех на 200%.", "fx": [{"t": "aoe", "m": 2.0}]}, "icon": "\uf544"},
	{"id": "rework", "name": "PP-Реворк", "title": "Режет Твои PP", "r": 4, "f": "cht", "role": "ctrl", "mob": true, "quote": "твои pp теперь мои", "ult": {"name": "НЕРФ ВСЕГО", "shout": "-50% PP", "desc": "Режет атаку всем.", "fx": [{"t": "aoe", "m": 1.2}, {"t": "debuff_atk", "v": 0.35, "turns": 2}]}, "icon": "\uf201"},
	{"id": "sliderbreak", "name": "Слайдербрейк", "title": "Моб", "r": 1, "f": "cht", "role": "dps", "mob": true, "quote": "*крак*", "ult": {"name": "БРЕЙК", "shout": "SLIDERBREAK", "desc": "Удар.", "fx": [{"t": "nuke", "m": 2.0}]}, "icon": "\uf1e2"},
	{"id": "restrict", "name": "Призрак Рестрикта", "title": "Моб", "r": 2, "f": "cht", "role": "ctrl", "mob": true, "quote": "ты следующий", "ult": {"name": "РЕСТРИКТ", "shout": "RESTRICTED", "desc": "Стан.", "fx": [{"t": "nuke", "m": 1.4}, {"t": "stun_target", "turns": 1}]}, "icon": "\uf6e2"},
	{"id": "multiacc", "name": "Мультиаккаунт", "title": "Моб", "r": 1, "f": "cht", "role": "tank", "mob": true, "quote": "это мой брат играл", "ult": {"name": "ВТОРОЙ АКК", "shout": "ALT ACC", "desc": "Щит.", "fx": [{"t": "shield_self", "m": 2.0}, {"t": "taunt", "turns": 1}]}, "icon": "\uf0c0"},
	{"id": "lazerbug", "name": "Баг Lazer", "title": "Моб", "r": 2, "f": "cht", "role": "dps", "mob": true, "quote": "NullReferenceException", "ult": {"name": "КРАШ", "shout": "CRASH", "desc": "Удары.", "fx": [{"t": "multi", "n": 3, "m": 0.9}]}, "icon": "\uf188"},
	{"id": "disconnect", "name": "Дисконнект", "title": "Босс", "r": 3, "f": "cht", "role": "tank", "mob": true, "quote": "bancho не отвечает", "ult": {"name": "ОТВАЛ BANCHO", "shout": "CONNECTION LOST", "desc": "Станит всех.", "fx": [{"t": "aoe", "m": 0.8}, {"t": "stun", "n": 3, "turns": 1}]}, "icon": "\uf1eb"},
	{"id": "tablet_dead", "name": "Сломанный Планшет", "title": "Босс", "r": 3, "f": "cht", "role": "dps", "mob": true, "quote": "драйвер слетел", "ult": {"name": "ДРИФТ ПЕРА", "shout": "DRIVER ERROR", "desc": "Бьёт всех.", "fx": [{"t": "aoe", "m": 1.6}]}, "icon": "\uf304"},
	{"id": "taikonator", "name": "Taikonator", "title": "Босс osu!taiko", "r": 4, "f": "cht", "role": "tank", "mob": true, "quote": "DON. KAT. УНИЧТОЖИТЬ.", "ult": {"name": "БАРАБАННЫЙ ПРЕСС", "shout": "DON KAT DON KAT", "desc": "Бьёт всех и станит двоих.", "fx": [{"t": "aoe", "m": 1.4}, {"t": "stun", "n": 2, "turns": 1}]}},
]

const CHAPTERS := [
	"Глава 1. Скачал осу",
	"Глава 2. Фарм-карты Сотаркса",
	"Глава 3. Стримы на 220",
	"Глава 4. Рестрикт близко",
	"Глава 5. PP-Реворк",
	"Глава 6. Лазер наступает",
	"Глава 7. Турнир OWC",
	"Глава 8. Путь к 727",
]
const CHAPTER_BOSSES := ["sliderbreak", "multiacc", "tablet_dead", "restrict", "rework", "lazerbug", "taikonator", "relax"]
const STAGES_PER_CHAPTER := 10

const NICK_PARTS_A := ["xX_", "", "", "Dark", "Pro", "Sad", "Tilted", "Kawaii", "Mega", "Ultra", "Big", "lil", "Real", "Not", "The"]
const NICK_PARTS_B := ["Shige", "Clicker", "Choker", "Tapper", "Farmer", "Streamer", "Mrekk", "Cookie", "Zenith", "Hitcircle",
	"Slider", "Spinner", "Kiai", "Taiko", "Pippi", "Peppy", "Tablet", "Wacom", "Mouse", "Keyboard", "Noob", "Gopnik", "Babushka", "Kotik", "Vodka"]
const NICK_PARTS_C := ["727", "_Xx", "2009", "1337", "", "", "228", "_ru", "_osu", "UwU", "777", "_pro", "99", "_DT", "_HR", "WYSI"]

const CHAT_LINES := [
	"продам вутинг, торг. ардор не предлагать", "у кого 360 герц моник тот и папа", "выбил ваком 1000гц с авито коробки ееее", "скин fakin krakin + вутинг = 727pp гарантия",
	"кто фармит 3-7? дайте тиму", "727", "WYSI", "продам акк с mrekk 6★ недорого", "когда новый баннер??",
	"ребята как пройти 2-10 я уже 40 раз", "Cookiezi выбил с первого ролла лол", "донат помойка, мамина карта уже плачет",
	"подписался на некорезку, дали випку реально", "кто в клан? нужен актив", "rerolled 50 раз ни одного UR",
	"peppy верни мои pp", "у кого лагает арена?", "WhiteCat имба, нерфить срочно", "talala лучший танк в игре?",
	"сапорт pippi топ или нет", "реклама опять 30 сек ну ладно", "1000pp когда", "кто тоже на тачпаде играет",
	"а где лазер", "+rep за подписку, проверка реально работает", "гайд на чокера: не используйте",
	"ЛФГ клан босс", "я чокнул на 99.9%", "кто-нибудь видел 727 в цифрах урона?", "WYSI WYSI WYSI",
	"сколько дают за лайк?", "реклама некорезки норм кстати", "почему у меня 1 звезда на всех",
	"ахаха мрекк ваншотнул весь мой отряд", "дайте промокод", "я из 2009, ваш осу не тот", "куплю гемы (мамина карта кончилась)",
	"ну и дрочильня", "го арену", "OsuShallah выбил с x10, это законно?", "Chicony топ-1 RU, качайте его", "roaz: its ok", "кто-нибудь выбил Tom94? он режет pp врагам", "Taikonator на 7-10 непроходим", "its ok", "мой планшет сломался прям в бою", "BTMC орёт даже в игре", "кто тимой на рейд?",
]
const CHAT_REPLIES := [
	"@%s чел ты...", "@%s согл", "@%s ахахах", "@%s 727", "@%s подпишись на некорезку и не ной", "@%s кринж",
	"@%s го в клан", "@%s база", "@%s а ты кто", "@%s WYSI", "@%s ну такое", "@%s сколько у тебя мощи?",
]

const TIPS := [
	"Совет: Wooting даёт +10 SPD. Ardor Gaming даёт +2 SPD и чувство стыда.",
	"Совет: три одинаковых девайса собираются в девайс получше. Три Ardor = один Razer.",
	"Совет: моник 60 Гц - это не сетап, это испытание.",
	"Совет: не чокайте на последней ноте.",
	"Совет: если увидели 727 - скажите WYSI. Это обязательно.",
	"Совет: подписка на NEKOREZKA повышает шанс выпадения UR на 0% (но даёт VIP!).",
	"Совет: Чокер 99.9% промахивается в 50% случаев. Как и вы.",
	"Совет: тачпад - это тоже девайс. Технически.",
	"Совет: peppy обещал lazer. Мы обещали баланс. Никто не сдержал.",
	"Совет: аим бьёт тех, тех бьёт стрим, стрим бьёт аим.",
	"Совет: смотреть рекламу - это тоже геймплей.",
	"Совет: если проиграли - прокачайтесь. Или подпишитесь. Лучше и то и то.",
	"Совет: стамину можно тренировать. Энергию - только рекламой.",
]

const TICKER_TEMPLATES := [
	"Игрок %s выбил 727 Cookiezi из призыва!",
	"Игрок %s получил UR mrekk! Повезёт и тебе!",
	"Игрок %s прошёл главу 8 с командой из одних N-героев!",
	"Игрок %s подписался на NEKOREZKA и получил VIP!",
	"Игрок %s поставил 727 лайков. Легенда.",
	"Игрок %s нанёс 7 270 000 урона клан-боссу!",
	"Игрок %s чокнул на 99.9%% и удалил игру. Вернулся через 5 минут.",
	"Игрок %s выбил UR talala! RU-сервер гордится.",
	"Игрок %s занял 1 место на арене!",
]

const CLAN_NAME := "NEKOREZKA FAN CLUB"

var _by_id := {}
var _pools := []  # по редкости: массив id (только призываемые)


func _ready() -> void:
	for i in RARITY_NAMES.size():
		_pools.append([])
	for h in HEROES:
		_by_id[h.id] = h
		if not h.get("mob", false):
			_pools[h.r].append(h.id)


func hero(id: String) -> Dictionary:
	return L.hero(_by_id.get(id, {}))


func pool(r: int) -> Array:
	return _pools[r]


func all_summonable() -> Array:
	var out := []
	for p in _pools:
		out.append_array(p)
	return out


## Звёздность героя как star rating карты (стабильная, из хэша id)
func star_rating(id: String) -> float:
	var h := hero(id)
	if h.is_empty():
		return 1.0
	var rng: Array = RARITY_STARS[h.r]
	var t := float(absi(hash(id)) % 1000) / 1000.0
	return snappedf(lerpf(rng[0], rng[1], t), 0.01)


## Цвет по шкале star rating osu!lazer
func star_color(sr: float) -> Color:
	var pts := [[0.1, Color("aaaaaa")], [0.1, Color("4290fb")], [1.25, Color("4fc0ff")], [2.0, Color("4fffd5")], [2.5, Color("7cff4f")],
		[3.3, Color("f6f05c")], [4.2, Color("ff8068")], [4.9, Color("ff4e6f")], [5.8, Color("c645b8")], [6.7, Color("6563de")], [7.7, Color("18158e")], [9.0, Color("000000")]]
	if sr >= 9.0:
		return Color.BLACK
	for i in range(1, pts.size()):
		if sr <= pts[i][0]:
			var a: float = pts[i - 1][0]
			var b: float = pts[i][0]
			var t := 0.0 if b == a else (sr - a) / (b - a)
			return (pts[i - 1][1] as Color).lerp(pts[i][1], t)
	return Color.BLACK


func rarity_color(r: int) -> Color:
	return RARITY_COLORS[clampi(r, 0, 5)]


func faction_color(f: String) -> Color:
	return FACTIONS.get(f, FACTIONS.aim).color


func faction_mult(att: String, def: String) -> float:
	if ADVANTAGE.get(att, "") == def:
		return 1.3
	if ADVANTAGE.get(def, "") == att:
		return 0.8
	return 1.0


func random_nick(rng: RandomNumberGenerator = null) -> String:
	var r := rng if rng else RandomNumberGenerator.new()
	if not rng:
		r.randomize()
	return NICK_PARTS_A[r.randi() % NICK_PARTS_A.size()] + NICK_PARTS_B[r.randi() % NICK_PARTS_B.size()] + NICK_PARTS_C[r.randi() % NICK_PARTS_C.size()]


func stage_name(stage: int) -> String:
	var ch := stage / STAGES_PER_CHAPTER
	return "%d-%d" % [ch + 1, stage % STAGES_PER_CHAPTER + 1]


func chapter_title(stage: int) -> String:
	var ch := mini(stage / STAGES_PER_CHAPTER, CHAPTERS.size() - 1)
	return L.t(CHAPTERS[ch])


func max_stage() -> int:
	return CHAPTERS.size() * STAGES_PER_CHAPTER


## Состав врагов для этапа кампании: [{id, lvl, stars}]
func stage_enemies(stage: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 727 + stage * 31
	var ch := stage / STAGES_PER_CHAPTER
	var is_boss := stage % STAGES_PER_CHAPTER == STAGES_PER_CHAPTER - 1
	var lvl := 1 + int(stage * 1.45)
	var stars := 1 + stage / 18
	var team := []
	var mobs := ["sliderbreak", "multiacc"] if ch == 0 else ["sliderbreak", "multiacc", "restrict", "lazerbug", "disconnect"]
	var max_r := clampi(1 + ch / 2, 1, 5)
	for i in 5:
		var id: String
		if rng.randf() < 0.45:
			id = mobs[rng.randi() % mobs.size()]
		else:
			var r := rng.randi_range(0, max_r)
			var p: Array = _pools[r]
			id = p[rng.randi() % p.size()]
		team.append({"id": id, "lvl": maxi(1, lvl + rng.randi_range(-1, 0)), "stars": stars})
	if is_boss:
		team[1] = {"id": CHAPTER_BOSSES[mini(ch, CHAPTER_BOSSES.size() - 1)], "lvl": lvl + 3, "stars": stars, "boss": true}
	return team
