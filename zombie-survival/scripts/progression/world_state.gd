## Estado persistente do mundo: locais descobertos, regiões, bases, depósitos de
## morte, coletáveis, missões e horário. Serializável (SaveSystem).
class_name WorldState
extends RefCounted

signal changed

var discovered: Array = []
var regions: Dictionary = {}  # id -> bool (desbloqueada)
var bases: Dictionary = {}  # id -> {"active": bool, "storage": Inventory.to_dict()}
var deposits: Array = []  # [{id, position:[x,y,z], items: Inventory.to_dict(), death_number}]
var pickups: Dictionary = {}  # pickup_id -> {"available": bool, "respawn_left": float}
var missions: Dictionary = {}  # id -> {"state": String, "progress": Dictionary}
var hour := -1.0  # -1 = usar horário inicial
var next_deposit_id := 1
var deaths := 0
## Local do acidente onde este jogo começou ([] = ainda não escolhido).
var start: Array = []
## Objetivo final deste jogo (id de RegionDemo.OBJECTIVES) e se já foi alcançado.
var objective := ""
var won := false
## Dicas iniciais já mostradas neste jogo.
var tips_done := false


func _init() -> void:
	for id in Config.world.get("regions", {}):
		regions[id] = bool(Config.world.regions[id].get("unlocked", false))


func is_discovered(poi: String) -> bool:
	return discovered.has(poi)


func discover(poi: String) -> bool:
	if discovered.has(poi):
		return false
	discovered.append(poi)
	changed.emit()
	return true


func is_region_unlocked(id: String) -> bool:
	return bool(regions.get(id, false))


func unlock_region(id: String) -> bool:
	if is_region_unlocked(id):
		return false
	regions[id] = true
	changed.emit()
	return true


func base_state(id: String) -> Dictionary:
	if not bases.has(id):
		bases[id] = {"active": false, "storage": {}}
	return bases[id]


func add_deposit(position: Vector3, items: Dictionary) -> Dictionary:
	deaths += 1
	var d := {"id": next_deposit_id, "position": [position.x, position.y, position.z], "items": items, "death_number": deaths}
	next_deposit_id += 1
	deposits.append(d)
	changed.emit()
	return d


func remove_deposit(id: int) -> void:
	for d in deposits.duplicate():
		if int(d.id) == id:
			deposits.erase(d)
	changed.emit()


func to_dict() -> Dictionary:
	return {"discovered": discovered.duplicate(), "regions": regions.duplicate(), "bases": bases.duplicate(true),
		"deposits": deposits.duplicate(true), "pickups": pickups.duplicate(true), "missions": missions.duplicate(true),
		"hour": hour, "next_deposit_id": next_deposit_id, "deaths": deaths, "start": start.duplicate(), "tips_done": tips_done, "objective": objective, "won": won}


func from_dict(d: Dictionary) -> void:
	discovered = Array(d.get("discovered", []))
	for k in d.get("regions", {}):
		regions[k] = bool(d.regions[k])
	bases = d.get("bases", {}).duplicate(true)
	deposits = Array(d.get("deposits", [])).duplicate(true)
	for dep in deposits:
		dep.id = int(dep.id)
	pickups = d.get("pickups", {}).duplicate(true)
	missions = d.get("missions", {}).duplicate(true)
	hour = float(d.get("hour", -1.0))
	next_deposit_id = int(d.get("next_deposit_id", 1))
	deaths = int(d.get("deaths", 0))
	start = Array(d.get("start", []))
	tips_done = bool(d.get("tips_done", true))
	objective = String(d.get("objective", ""))
	won = bool(d.get("won", false))
	changed.emit()
