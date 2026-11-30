## Sorteio de saque (data/loot.json): caixas de suprimentos, equipamento e
## remédios espalhadas pelo mapa, e itens deixados por zumbis.
class_name LootTables
extends RefCounted


static func container(id: String) -> Dictionary:
	return Config.loot.get("containers", {}).get(id, {})


## Sorteia o conteúdo de uma caixa. Não repete item e troca armas que o
## jogador já tem por outro sorteio (inv pode ser null).
static func roll(table_id: String, inv: Inventory = null, rng: RandomNumberGenerator = null) -> Dictionary:
	var t := container(table_id)
	if t.is_empty():
		return {}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var rolls: Array = t.get("rolls", [1, 1])
	return _pick(t.entries, rng.randi_range(int(rolls[0]), int(rolls[1])), inv, rng)


## Item deixado por um zumbi ao morrer ({} = nada).
static func zombie_drop(boss: bool, rng: RandomNumberGenerator = null) -> Dictionary:
	var t: Dictionary = Config.loot.get("zombie_drop", {})
	if t.is_empty():
		return {}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	if rng.randf() >= float(t.get("boss_chance" if boss else "chance", 0.0)):
		return {}
	return _pick(t.entries, 2 if boss else 1, null, rng)


static func _pick(entries: Array, n: int, inv: Inventory, rng: RandomNumberGenerator) -> Dictionary:
	var pool := []
	for e in entries:
		var id := String(e[0])
		if inv and Config.item(id).get("type") == "weapon" and inv.has_weapon(String(Config.item(id).weapon)):
			continue
		pool.append(e)
	var out := {}
	for i in n:
		if pool.is_empty():
			break
		var total := 0.0
		for e in pool:
			total += float(e[3])
		var r := rng.randf() * total
		for j in pool.size():
			r -= float(pool[j][3])
			if r <= 0.0 or j == pool.size() - 1:
				var e: Array = pool[j]
				out[String(e[0])] = rng.randi_range(int(e[1]), int(e[2]))
				pool.remove_at(j)
				break
	return out
