extends Node
## Языки: весь текст в коде написан по-русски, L.t() отдаёт английский вариант, если выбран EN.
## Словарь - lang_en.gd (ключ = русская строка ровно как в коде).

const LANGS := ["ru", "en"]

var lang := "ru"
var _en: Dictionary = {}
var _hero_cache := {}
var _cache := {}


func set_lang(l: String) -> void:
	lang = l if l in LANGS else "ru"
	_hero_cache.clear()
	_cache.clear()
	if lang == "en" and _en.is_empty():
		_en = load("res://scripts/lang_en.gd").D


func t(s: String) -> String:
	if lang != "en" or s == "":
		return s
	return _en.get(s, s)


## Копия словаря с переведёнными текстовыми полями (для данных из const: герои, медали, девайсы).
func dict(d: Dictionary, fields: Array) -> Dictionary:
	if lang != "en" or d.is_empty():
		return d
	var c := d.duplicate(true)
	for f in fields:
		if c.has(f) and c[f] is String:
			c[f] = t(c[f])
	return c


## Герой с переведёнными title/quote/ult (кешируется).
func hero(h: Dictionary) -> Dictionary:
	if lang != "en" or h.is_empty():
		return h
	var id: String = h.get("id", "")
	if _hero_cache.has(id):
		return _hero_cache[id]
	var c := dict(h, ["name", "title", "quote"])
	if c.has("ult"):
		c.ult = dict(c.ult, ["name", "shout", "desc"])
	_hero_cache[id] = c
	return c


## dict() с кешем по ключу: для данных, которые запрашиваются часто (девайсы, медали).
func cached(key: String, d: Dictionary, fields: Array) -> Dictionary:
	if lang != "en" or d.is_empty():
		return d
	if not _cache.has(key):
		_cache[key] = dict(d, fields)
	return _cache[key]
