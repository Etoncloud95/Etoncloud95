## Inventário: quantidades de itens, armas possuídas e níveis de melhoria das armas
## corpo a corpo. Não contém regras de morte (ficam no DeathSystem, por modalidade).
class_name Inventory
extends RefCounted

signal changed

## item_id -> quantidade (munição, consumíveis, materiais)
var items: Dictionary = {}
## armas possuídas (ids de weapons.json), na ordem de troca
var weapons: Array[String] = []
## arma corpo a corpo -> nível de melhoria (0 = base)
var weapon_levels: Dictionary = {}
## arma de fogo -> balas no carregador
var magazines: Dictionary = {}
var equipped: String = ""
## Armas inatas do personagem (corpo a corpo + à distância): infinitas, fora dos
## espaços do inventário, nunca perdidas na morte nem guardadas/vendidas. Vêm de
## data/characters.json (innate_weapons) e não são salvas (o personagem define).
var innate: Array[String] = []


func count(id: String) -> int:
	return int(items.get(id, 0))


func add(id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	var def := Config.item(id)
	if def.get("type", "") == "weapon":
		add_weapon(def.weapon)
		return
	items[id] = count(id) + amount
	changed.emit()


## Remove até `amount` unidades; retorna quantas foram removidas.
func remove(id: String, amount: int = 1) -> int:
	var have := count(id)
	var real := mini(have, amount)
	if real <= 0:
		return 0
	if have - real == 0:
		items.erase(id)
	else:
		items[id] = have - real
	changed.emit()
	return real


func has_weapon(id: String) -> bool:
	return weapons.has(id) or innate.has(id)


func is_innate(id: String) -> bool:
	return innate.has(id)


## Todas as armas na ordem de troca: inatas primeiro, depois as encontradas.
func all_weapons() -> Array[String]:
	var out: Array[String] = innate.duplicate()
	out.append_array(weapons)
	return out


func set_innate(ids: Array) -> void:
	innate.clear()
	for id in ids:
		if not Config.weapon(String(id)).is_empty():
			innate.append(String(id))
			weapons.erase(String(id))
			if Config.weapon(String(id)).kind == "melee" and not weapon_levels.has(String(id)):
				weapon_levels[String(id)] = 0
	if not has_weapon(equipped):
		equipped = all_weapons()[0] if all_weapons().size() > 0 else ""
	changed.emit()


func add_weapon(id: String) -> void:
	if has_weapon(id) or Config.weapon(id).is_empty():
		return
	weapons.append(id)
	if Config.weapon(id).kind == "melee" and not weapon_levels.has(id):
		weapon_levels[id] = 0
	if Config.weapon(id).kind == "firearm" and not magazines.has(id):
		magazines[id] = 0
	if equipped == "":
		equipped = id
	changed.emit()


func remove_weapon(id: String) -> void:
	if not weapons.has(id):
		return
	weapons.erase(id)
	magazines.erase(id)
	if equipped == id:
		equipped = all_weapons()[0] if all_weapons().size() > 0 else ""
	changed.emit()


func weapon_level(id: String) -> int:
	return int(weapon_levels.get(id, 0))


func set_weapon_level(id: String, level: int) -> void:
	weapon_levels[id] = level
	changed.emit()


func apply_loadout(loadout: Dictionary) -> void:
	for w in loadout.get("weapons", []):
		add_weapon(w)
	for id in loadout.get("items", {}):
		add(id, int(loadout.items[id]))
	if loadout.has("equipped") and weapons.has(loadout.equipped):
		equipped = loadout.equipped
	for w in magazines:
		magazines[w] = int(Config.weapon(w).magazine)
	changed.emit()


func to_dict() -> Dictionary:
	return {"items": items.duplicate(), "weapons": weapons.duplicate(),
		"weapon_levels": weapon_levels.duplicate(), "magazines": magazines.duplicate(),
		"equipped": equipped}


func from_dict(d: Dictionary) -> void:
	items = {}
	for k in d.get("items", {}):
		items[k] = int(d.items[k])
	weapons.clear()
	for w in d.get("weapons", []):
		weapons.append(String(w))
	weapon_levels = d.get("weapon_levels", {}).duplicate()
	magazines = d.get("magazines", {}).duplicate()
	equipped = d.get("equipped", "")
	changed.emit()
