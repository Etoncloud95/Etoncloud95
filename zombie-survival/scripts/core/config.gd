## Carrega todos os dados de configuração (JSON em res://data).
## Regras e balanceamento ficam nos dados; a lógica apenas os lê.
extends Node

var balance: Dictionary = {}
var characters: Dictionary = {}
var weapons: Dictionary = {}
var enemies: Dictionary = {}
var items: Dictionary = {}
var starting_loadout: Dictionary = {}
var loot: Dictionary = {}
var progression: Dictionary = {}
var bases: Dictionary = {}
var recipes: Dictionary = {}
var missions: Dictionary = {}
var world: Dictionary = {}
var rules: Dictionary = {}  # modalidade -> regras (normal, survive)
var load_errors: PackedStringArray = []


func _init() -> void:
	reload()


func reload() -> void:
	load_errors.clear()
	balance = _load_json("res://data/balance.json")
	characters = _strip(_load_json("res://data/characters.json"))
	weapons = _strip(_load_json("res://data/weapons.json"))
	enemies = _strip(_load_json("res://data/enemies.json"))
	items = _strip(_load_json("res://data/items.json"))
	starting_loadout = _load_json("res://data/starting_loadout.json")
	progression = _load_json("res://data/progression.json")
	bases = _strip(_load_json("res://data/bases.json"))
	recipes = _strip(_load_json("res://data/recipes.json"))
	missions = _strip(_load_json("res://data/missions.json"))
	world = _load_json("res://data/world.json")
	loot = _load_json("res://data/loot.json")
	rules = {"normal": _load_json("res://data/rules_normal.json"), "survive": _load_json("res://data/rules_survive.json")}


## Lê um valor de balance.json por caminho "secao.chave".
func b(path: String, default: Variant = null) -> Variant:
	var node: Variant = balance
	for part in path.split("."):
		if node is Dictionary and node.has(part):
			node = node[part]
		else:
			if default == null:
				push_warning("Config: chave ausente '%s'" % path)
			return default
	return node


func weapon(id: String) -> Dictionary:
	return weapons.get(id, {})


func enemy(id: String) -> Dictionary:
	return enemies.get(id, {})


func item(id: String) -> Dictionary:
	return items.get(id, {})


func item_name_key(id: String) -> String:
	var it := item(id)
	if it.get("type", "") == "weapon":
		return weapon(it.weapon).get("name_key", id)
	if it.is_empty() and not weapon(id).is_empty():
		return weapon(id).get("name_key", id)
	return it.get("name_key", id)


func item_desc_key(id: String) -> String:
	var it := item(id)
	if it.get("type", "") == "weapon":
		return weapon(it.weapon).get("desc_key", id)
	if it.is_empty() and not weapon(id).is_empty():
		return weapon(id).get("desc_key", id)
	return it.get("desc_key", id)


func _strip(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		if not String(k).begins_with("_"):
			out[k] = d[k]
	return out


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		load_errors.append("missing " + path)
		push_error("Config: arquivo ausente " + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	load_errors.append("invalid " + path)
	push_error("Config: JSON inválido " + path)
	return {}
