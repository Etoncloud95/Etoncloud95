## Regras de perda de itens na morte (seção 15), separadas do inventário e da modalidade.
## Lê as regras de data/rules_<modalidade>.json. Retorna o que foi PERDIDO
## (formato Inventory.to_dict) e remove esses itens do inventário.
class_name DeathRules
extends RefCounted

const CATEGORIES := ["ammo", "consumable", "material", "weapon"]


static func apply(inv: Inventory, death_rules: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var lost := {"items": {}, "weapons": [], "weapon_levels": {}, "magazines": {}}
	match String(death_rules.get("mode", "split")):
		"lose_all":
			for id in inv.items.keys():
				lost.items[id] = inv.items[id]
			for w in inv.weapons.duplicate():
				_lose_weapon(inv, w, lost)
			inv.items.clear()
			inv.changed.emit()
		"split":
			var keep := float(death_rules.get("keep_fraction", 0.5))
			var include_equipped := bool(death_rules.get("include_equipped", false))
			match String(death_rules.get("split_strategy", "per_unit")):
				"per_stack": _per_stack(inv, keep, include_equipped, rng, lost)
				"per_type": _per_type(inv, keep, include_equipped, rng, lost)
				_: _per_unit(inv, keep, include_equipped, rng, lost)
		_:
			push_error("DeathRules: modo desconhecido " + str(death_rules.get("mode")))
	return lost


## Quantidade a perder de n com arredondamento aleatório (ex.: 5 unidades -> perde 2 ou 3).
static func _lose_count(n: int, keep: float, rng: RandomNumberGenerator) -> int:
	var exact := float(n) * (1.0 - keep)
	var base := floori(exact)
	if rng.randf() < exact - base:
		base += 1
	return clampi(base, 0, n)


static func _candidate_weapons(inv: Inventory, include_equipped: bool) -> Array:
	var out := []
	for w in inv.weapons:
		if include_equipped or w != inv.equipped:
			out.append(w)
	return out


static func _lose_weapon(inv: Inventory, w: String, lost: Dictionary) -> void:
	lost.weapons.append(w)
	if inv.weapon_levels.has(w):
		lost.weapon_levels[w] = inv.weapon_levels[w]
		inv.weapon_levels.erase(w)
	if inv.magazines.has(w):
		lost.magazines[w] = inv.magazines[w]
	inv.remove_weapon(w)


static func _lose_item(inv: Inventory, id: String, n: int, lost: Dictionary) -> void:
	if n <= 0:
		return
	var real := inv.remove(id, n)
	lost.items[id] = int(lost.items.get(id, 0)) + real


## Metade das unidades de cada pilha; armas tratadas como unidades.
static func _per_unit(inv: Inventory, keep: float, include_equipped: bool, rng: RandomNumberGenerator, lost: Dictionary) -> void:
	for id in inv.items.keys():
		_lose_item(inv, id, _lose_count(inv.count(id), keep, rng), lost)
	var ws := _candidate_weapons(inv, include_equipped)
	_shuffle(ws, rng)
	for i in _lose_count(ws.size(), keep, rng):
		_lose_weapon(inv, ws[i], lost)


## Metade das pilhas (cada pilha de item ou cada arma é uma pilha), inteiras.
static func _per_stack(inv: Inventory, keep: float, include_equipped: bool, rng: RandomNumberGenerator, lost: Dictionary) -> void:
	var stacks := []
	for id in inv.items:
		stacks.append(["item", id])
	for w in _candidate_weapons(inv, include_equipped):
		stacks.append(["weapon", w])
	_shuffle(stacks, rng)
	for i in _lose_count(stacks.size(), keep, rng):
		if stacks[i][0] == "item":
			_lose_item(inv, stacks[i][1], inv.count(stacks[i][1]), lost)
		else:
			_lose_weapon(inv, stacks[i][1], lost)


## Metade das categorias presentes (munição, consumível, material, arma), inteiras.
static func _per_type(inv: Inventory, keep: float, include_equipped: bool, rng: RandomNumberGenerator, lost: Dictionary) -> void:
	var present := []
	for c in CATEGORIES:
		if c == "weapon":
			if _candidate_weapons(inv, include_equipped).size() > 0:
				present.append(c)
		else:
			for id in inv.items:
				if Config.item(id).get("type") == c and not present.has(c):
					present.append(c)
	_shuffle(present, rng)
	for i in _lose_count(present.size(), keep, rng):
		var c: String = present[i]
		if c == "weapon":
			for w in _candidate_weapons(inv, include_equipped):
				_lose_weapon(inv, w, lost)
		else:
			for id in inv.items.keys():
				if Config.item(id).get("type") == c:
					_lose_item(inv, id, inv.count(id), lost)


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


static func count_units(d: Dictionary) -> int:
	var n := 0
	for id in d.get("items", {}):
		n += int(d.items[id])
	return n + Array(d.get("weapons", [])).size()


static func is_empty(d: Dictionary) -> bool:
	return count_units(d) == 0
