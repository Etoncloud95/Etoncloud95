## Progressão do personagem (seção 18): XP, níveis, moedas, bônus e habilidades.
## Valores em data/progression.json.
class_name Progression
extends RefCounted

signal xp_changed(xp: int, level: int, to_next: int)
signal leveled_up(level: int)
signal coins_changed(coins: int)

var xp := 0  # XP acumulado dentro do nível atual
var level := 1
var coins := 0
var total_xp := 0


func cfg() -> Dictionary:
	return Config.progression


func xp_to_next(lvl: int = level) -> int:
	return int(round(float(cfg().xp_base) * pow(float(lvl), float(cfg().xp_exponent))))


func max_level() -> int:
	return int(cfg().get("max_level", 20))


## Adiciona XP e sobe quantos níveis forem necessários. Retorna níveis ganhos.
func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	total_xp += amount
	xp += amount
	var gained := 0
	while level < max_level() and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		gained += 1
		leveled_up.emit(level)
	if level >= max_level():
		xp = mini(xp, xp_to_next())
	xp_changed.emit(xp, level, xp_to_next())
	return gained


func add_coins(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


## Multiplicador de atributo por nível: health, damage, accuracy, speed.
func stat_mult(stat: String) -> float:
	return 1.0 + float(cfg().per_level.get(stat, 0.0)) * float(level - 1)


func skill_def(id: String) -> Dictionary:
	return cfg().skills.get(id, {})


func is_skill_unlocked(id: String) -> bool:
	var d := skill_def(id)
	return not d.is_empty() and level >= int(d.unlock_level)


func unlocked_skills() -> Array:
	var out := []
	for id in cfg().skills:
		if is_skill_unlocked(id):
			out.append(id)
	return out


## Primeira habilidade ativa desbloqueada (usada pelo botão HABIL.).
func active_skill() -> String:
	for id in cfg().skills:
		if cfg().skills[id].get("active", false) and is_skill_unlocked(id):
			return id
	return ""


func to_dict() -> Dictionary:
	return {"xp": xp, "level": level, "coins": coins, "total_xp": total_xp}


func from_dict(d: Dictionary) -> void:
	xp = int(d.get("xp", 0))
	level = clampi(int(d.get("level", 1)), 1, max_level())
	coins = maxi(int(d.get("coins", 0)), 0)
	total_xp = int(d.get("total_xp", 0))
	xp_changed.emit(xp, level, xp_to_next())
	coins_changed.emit(coins)
