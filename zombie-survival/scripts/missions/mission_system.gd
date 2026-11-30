## Missões (seção 19): exploração, combate e horda (defesa), definidas em data/missions.json.
## Estados: locked → available → active → completed (ou de volta a available ao falhar).
## O personagem e o equipamento são os mesmos do mundo normal.
class_name MissionSystem
extends Node

signal horde_phase_changed(phase: String, info: Dictionary)

var world: Node  # GameWorld
## Horda em andamento: {"id", "phase": prep|wave|break|done, "time_left", "wave", "alive": [Zombie]}
var horde: Dictionary = {}


func _ready() -> void:
	Events.location_discovered.connect(_on_discovered)
	Events.enemy_killed.connect(_on_killed)


func ws() -> WorldState:
	return Session.world_state


func def(id: String) -> Dictionary:
	return Config.missions.get(id, {})


func state(id: String) -> String:
	return String(_entry(id).state)


func _entry(id: String) -> Dictionary:
	if not ws().missions.has(id):
		ws().missions[id] = {"state": "locked", "progress": {}}
	return ws().missions[id]


## Recalcula disponibilidade (chamado ao iniciar e quando bases mudam).
func refresh() -> void:
	for id in Config.missions:
		var e := _entry(id)
		if e.state != "locked":
			continue
		var d := def(id)
		if d.get("requires_base", false) and not _any_base_active():
			continue
		if d.get("auto_start", false):
			start(id)
		else:
			e.state = "available"
			Events.mission_updated.emit(id)


func _any_base_active() -> bool:
	for b in get_tree().get_nodes_in_group("bases"):
		if b.is_active():
			return true
	return false


func list_visible() -> Array:
	var out := []
	for id in Config.missions:
		if state(id) != "locked":
			out.append(id)
	return out


func start(id: String) -> bool:
	var e := _entry(id)
	if e.state == "active" or e.state == "completed":
		return false
	if def(id).get("requires_base", false) and not _any_base_active():
		return false
	e.state = "active"
	e.progress = {}
	var d := def(id)
	match String(d.type):
		"explore":
			for poi in d.objectives.get("discover", []):
				if ws().is_discovered(poi):
					e.progress[poi] = true
		"combat":
			if int(d.objectives.get("kill", {}).get("colossus", 0)) > 0 and world and world.has_method("ensure_boss"):
				world.ensure_boss()
		"horde":
			_start_horde(id)
	Events.message("MSG_MISSION_STARTED", [tr(d.name_key)])
	Events.mission_updated.emit(id)
	_check_complete(id)
	return true


## Texto do objetivo atual para o HUD e a lista de missões.
func objective_text(id: String) -> String:
	var d := def(id)
	var e := _entry(id)
	match String(d.type):
		"explore":
			var total: int = d.objectives.discover.size()
			var done := 0
			for poi in d.objectives.discover:
				if e.progress.get(poi, false):
					done += 1
			return tr("OBJ_DISCOVER") % [done, total]
		"combat":
			var parts: PackedStringArray = []
			var kills: Dictionary = d.objectives.get("kill", {})
			for t in kills:
				var tname := tr("OBJ_ANY_ZOMBIE") if t == "any" else tr(Config.enemy(t).name_key)
				parts.append("%s %d/%d" % [tname, mini(int(e.progress.get(t, 0)), int(kills[t])), int(kills[t])])
			return tr("OBJ_KILL") % ", ".join(parts)
		"horde":
			if horde.get("id") == id:
				match String(horde.phase):
					"prep": return tr("OBJ_HORDE_PREP") % ceili(horde.time_left)
					"wave": return tr("OBJ_HORDE_WAVE") % [horde.wave + 1, d.waves.size(), _horde_alive()]
					"break": return tr("OBJ_HORDE_BREAK") % ceili(horde.time_left)
			return tr("OBJ_HORDE_DEFEND") % d.waves.size()
	return ""


func active_missions() -> Array:
	var out := []
	for id in Config.missions:
		if state(id) == "active":
			out.append(id)
	return out


# ------------------------------------------------------------ progresso

func _on_discovered(poi: String) -> void:
	for id in active_missions():
		var d := def(id)
		if d.type == "explore" and Array(d.objectives.discover).has(poi):
			_entry(id).progress[poi] = true
			Events.mission_updated.emit(id)
			_check_complete(id)


func _on_killed(enemy: Node, _killer: Node) -> void:
	for id in active_missions():
		var d := def(id)
		if d.type != "combat":
			continue
		var e := _entry(id)
		var kills: Dictionary = d.objectives.get("kill", {})
		if kills.has("any"):
			e.progress["any"] = int(e.progress.get("any", 0)) + 1
		if kills.has(enemy.type_id):
			e.progress[enemy.type_id] = int(e.progress.get(enemy.type_id, 0)) + 1
		Events.mission_updated.emit(id)
		_check_complete(id)


func _check_complete(id: String) -> void:
	var d := def(id)
	var e := _entry(id)
	if e.state != "active":
		return
	var done := false
	match String(d.type):
		"explore":
			done = true
			for poi in d.objectives.discover:
				if not e.progress.get(poi, false):
					done = false
		"combat":
			done = true
			var kills: Dictionary = d.objectives.get("kill", {})
			for t in kills:
				if int(e.progress.get(t, 0)) < int(kills[t]):
					done = false
	if done:
		complete(id)


func complete(id: String) -> void:
	var e := _entry(id)
	if e.state == "completed":
		return
	e.state = "completed"
	var r: Dictionary = def(id).get("rewards", {})
	var player: Node = world.player if world else null
	if r.has("xp"):
		Session.progression.add_xp(int(r.xp))
		Events.xp_gained.emit(int(r.xp), "mission")
	if r.has("coins"):
		Session.progression.add_coins(int(r.coins))
	if player and r.has("items"):
		for item in r.items:
			player.inventory.add(item, int(r.items[item]))
		player.weapons._emit_ammo()
	if r.has("unlock_region") and ws().unlock_region(r.unlock_region):
		var rxp := int(Config.progression.xp.region_unlocked)
		Session.progression.add_xp(rxp)
		Events.region_unlocked.emit(r.unlock_region)
		Events.message("MSG_REGION_UNLOCKED", [tr(Config.world.regions[r.unlock_region].name_key)])
	Audio.play("heal")
	Events.message("MSG_MISSION_COMPLETE", [tr(def(id).name_key)])
	Events.mission_completed.emit(id)
	Events.mission_updated.emit(id)
	SaveSystem.save_game("mission_completed")


func fail(id: String, reason_key: String) -> void:
	var e := _entry(id)
	if e.state != "active":
		return
	e.state = "available"
	e.progress = {}
	Events.message("MSG_MISSION_FAILED", [tr(def(id).name_key), tr(reason_key)])
	Events.mission_updated.emit(id)


# ------------------------------------------------------------ horda

func _base_for(id: String) -> Base:
	for b in get_tree().get_nodes_in_group("bases"):
		if b.base_id == String(def(id).get("base", "")):
			return b
	return null


func _start_horde(id: String) -> void:
	var d := def(id)
	var base := _base_for(id)
	base.reset_core(float(d.get("core_health", 400)))
	if not base.core_destroyed.is_connected(_on_core_destroyed):
		base.core_destroyed.connect(_on_core_destroyed)
	horde = {"id": id, "phase": "prep", "time_left": float(d.prep_time), "wave": 0, "alive": [], "spawn_left": 0, "spawn_timer": 0.0}
	Events.horde_warning.emit(float(d.prep_time))
	Events.message("MSG_HORDE_WARNING", [int(d.prep_time)])
	horde_phase_changed.emit("prep", horde)


func horde_active() -> bool:
	return not horde.is_empty()


func _horde_alive() -> int:
	var n := 0
	for z in horde.get("alive", []):
		if is_instance_valid(z) and z.is_alive():
			n += 1
	return n + int(horde.get("spawn_left", 0))


func _process(delta: float) -> void:
	if horde.is_empty():
		return
	var d := def(horde.id)
	match String(horde.phase):
		"prep", "break":
			horde.time_left -= delta
			if horde.time_left <= 0.0:
				_begin_wave()
		"wave":
			if horde.spawn_left > 0:
				horde.spawn_timer -= delta
				if horde.spawn_timer <= 0.0:
					horde.spawn_timer = float(d.waves[horde.wave].get("interval", 0.5))
					_spawn_horde_zombie()
			elif _horde_alive() == 0:
				if horde.wave + 1 >= d.waves.size():
					var id: String = horde.id
					horde = {}
					horde_phase_changed.emit("done", {})
					complete(id)
				else:
					horde.wave += 1
					horde.phase = "break"
					horde.time_left = float(d.get("wave_break", 10.0))
					Events.message("MSG_HORDE_WAVE_CLEARED")
					horde_phase_changed.emit("break", horde)
	if not horde.is_empty():
		Events.mission_updated.emit(horde.id)
	var player: Node = world.player if world else null
	if not horde.is_empty() and player and not player.is_alive():
		_abort_horde("MSG_FAIL_PLAYER_DIED")


func _begin_wave() -> void:
	var d := def(horde.id)
	horde.phase = "wave"
	horde.spawn_left = int(d.waves[horde.wave].count)
	horde.spawn_timer = 0.0
	horde.alive = []
	Events.message("MSG_HORDE_WAVE", [horde.wave + 1])
	Audio.play("scream")
	horde_phase_changed.emit("wave", horde)


func _wave_type() -> String:
	var types: Dictionary = def(horde.id).waves[horde.wave].types
	var total := 0
	for t in types:
		total += int(types[t])
	var r := randi() % maxi(total, 1)
	for t in types:
		r -= int(types[t])
		if r < 0:
			return t
	return types.keys()[0]


func _spawn_horde_zombie() -> void:
	var base := _base_for(horde.id)
	var d := def(horde.id)
	var a := randf() * TAU
	var pos := base.global_position + Vector3(cos(a), 0, sin(a)) * float(d.get("spawn_radius", 30.0))
	var map: RID = base.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0:
		pos = NavigationServer3D.map_get_closest_point(map, pos)
	pos.y += 0.2
	var z: Zombie = world.spawner.spawn(_wave_type(), pos, true)
	z.objective = base
	z._set_state(Zombie.State.ASSAULT)
	horde.alive.append(z)
	horde.spawn_left -= 1


func _on_core_destroyed(_b: Base) -> void:
	if not horde.is_empty():
		_abort_horde("MSG_FAIL_CORE")


func _abort_horde(reason_key: String) -> void:
	var id: String = horde.id
	for z in horde.alive:
		if is_instance_valid(z) and z.is_alive():
			z.objective = null
	horde = {}
	var base := _base_for(id)
	if base:
		base.reset_core(float(def(id).get("core_health", 400)))
	horde_phase_changed.emit("failed", {})
	fail(id, reason_key)
