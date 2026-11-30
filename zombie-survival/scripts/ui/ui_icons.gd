## Ícones pixel art (assets/ui/icons, gerados por tools/generate_icons.py).
class_name UiIcons
extends RefCounted

static var _cache: Dictionary = {}


static func get_icon(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path := "res://assets/ui/icons/%s.png" % id
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[id] = t
	return t


## Ícone de um item do inventário/arma (aceita id de item que aponta para arma).
static func item(id: String) -> Texture2D:
	var it := Config.item(id)
	if it.get("type", "") == "weapon":
		return get_icon(String(it.weapon))
	return get_icon(id)
