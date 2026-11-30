## Controla a arma equipada: disparo (hitscan), corpo a corpo, munição, recarga,
## troca de arma e mira automática ajustável.
class_name WeaponController
extends Node

signal weapon_changed(weapon_id: String)
signal ammo_changed(magazine: int, reserve: int)
signal reload_started(duration: float)
signal reload_finished
signal attacked(weapon_id: String)

var owner_body: Node3D
var inventory: Inventory
var current_target: Node3D = null
## Ajuste manual da mira, em graus (gira o cone da mira automática).
var manual_offset_deg := 0.0

var _cooldown := 0.0
var _reload_left := 0.0
var _attack_anim := 0.0
var _aim_cfg: Dictionary


func setup(body: Node3D, inv: Inventory) -> void:
	owner_body = body
	inventory = inv
	_aim_cfg = Config.balance.aim
	if not inventory.has_weapon(inventory.equipped) and inventory.all_weapons().size() > 0:
		inventory.equipped = inventory.all_weapons()[0]
	weapon_changed.emit.call_deferred(inventory.equipped)
	_emit_ammo.call_deferred()


func current_id() -> String:
	return inventory.equipped


func current_def() -> Dictionary:
	return Config.weapon(inventory.equipped)


func is_firearm() -> bool:
	return current_def().get("kind", "") == "firearm"


## Arma de munição infinita (arco, besta, estilingue): sem carregador nem recarga.
func is_infinite() -> bool:
	return bool(current_def().get("infinite_ammo", false))


func is_reloading() -> bool:
	return _reload_left > 0.0


func is_attacking() -> bool:
	return _attack_anim > 0.0


func magazine() -> int:
	return int(inventory.magazines.get(inventory.equipped, 0))


func reserve() -> int:
	var def := current_def()
	return inventory.count(def.get("ammo", "")) if def.has("ammo") else 0


# ------------------------------------------------------------ troca

func equip(id: String) -> bool:
	if not inventory.has_weapon(id):
		return false
	if id == inventory.equipped:
		return true
	_reload_left = 0.0
	inventory.equipped = id
	inventory.changed.emit()
	weapon_changed.emit(id)
	_emit_ammo()
	return true


func cycle() -> void:
	var all := inventory.all_weapons()
	if all.size() < 2:
		return
	var i := all.find(inventory.equipped)
	equip(all[(i + 1) % all.size()])
	Audio.play("ui_click")


# ------------------------------------------------------------ mira

## Direção base da mira: frente da câmera (ou do personagem) + ajuste manual.
func aim_forward() -> Vector3:
	var base := -owner_body.global_transform.basis.z
	var rig: Node = owner_body.get("camera_rig")
	if rig and rig.has_method("get_yaw") and owner_body.get("aiming"):
		base = Vector3.FORWARD.rotated(Vector3.UP, rig.get_yaw())
	return base.rotated(Vector3.UP, deg_to_rad(manual_offset_deg)).normalized()


## Ajuste manual por arrasto (em pixels), limitado.
func adjust_aim(pixels: float) -> void:
	var max_deg: float = _aim_cfg.max_manual_adjust_deg
	manual_offset_deg = clampf(manual_offset_deg - pixels * _aim_cfg.manual_adjust_deg_per_px * Settings.get_value("aim_sensitivity"), -max_deg, max_deg)


func _update_target() -> void:
	var strength: float = Settings.get_value("auto_aim_strength")
	if strength <= 0.01 or owner_body == null or not owner_body.is_inside_tree():
		current_target = null
		return
	var def := current_def()
	var range_mult := 1.0
	if Session.progression.is_skill_unlocked("eagle_eye"):
		range_mult = float(Session.progression.skill_def("eagle_eye").aim_range_mult)
	var rng: float = minf(float(def.get("range", 2.0)) + (0.0 if is_firearm() else 1.5), _aim_cfg.auto_aim_range * range_mult)
	var fwd := aim_forward()
	if not owner_body.get("aiming") and current_target == null:
		# fora do modo mira, procura em torno da direção do movimento/visão
		fwd = -owner_body.global_transform.basis.z
	current_target = AutoAim.find_target(_origin(), fwd, rng, _aim_cfg.auto_aim_cone_deg * strength,
		owner_body.get_tree().get_nodes_in_group("enemies"), owner_body.get_world_3d().direct_space_state, [owner_body])


func _origin() -> Vector3:
	return owner_body.aim_origin() if owner_body.has_method("aim_origin") else owner_body.global_position + Vector3.UP


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_attack_anim = maxf(_attack_anim - delta, 0.0)
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()
	if owner_body and not owner_body.get("aiming"):
		manual_offset_deg = move_toward(manual_offset_deg, 0.0, 120.0 * delta)
	_update_target()


# ------------------------------------------------------------ ataque

func try_attack() -> bool:
	if _cooldown > 0.0 or inventory.equipped == "":
		return false
	return _fire() if is_firearm() else _melee()


func _fire() -> bool:
	var def := current_def()
	if is_reloading():
		return false
	var infinite := is_infinite()
	if not infinite and magazine() <= 0:
		_cooldown = 0.25
		Audio.play("dry_fire", owner_body.global_position)
		if not start_reload():
			Events.message("MSG_NO_AMMO")
		return false
	if not infinite:
		inventory.magazines[inventory.equipped] = magazine() - 1
	_cooldown = float(def.fire_interval)
	_attack_anim = 0.2
	var origin := _origin()
	var aim_dir := aim_forward()
	if current_target:
		aim_dir = (AutoAim.aim_point(current_target) - origin).normalized()
	var space := owner_body.get_world_3d().direct_space_state
	var pellets := int(def.get("pellets", 1))
	var spread := float(def.get("spread_deg", 0.0)) / maxf(float(owner_body.stat("accuracy")), 0.1)
	var dmg := float(def.damage) * float(owner_body.stat("damage"))
	var world := owner_body.get_parent()
	for i in pellets:
		var dir := _pellet_dir(aim_dir, i, pellets, spread)
		var to := origin + dir * float(def.range)
		var q := PhysicsRayQueryParameters3D.create(origin, to, 1 | 4)
		q.exclude = [owner_body.get_rid()]
		var hit := space.intersect_ray(q)
		if def.has("projectile"):
			# arco, besta, estilingue: projétil visível; dano ao chegar
			var end_pos: Vector3 = to if hit.is_empty() else hit.position
			Projectile.fire(world, String(def.projectile), origin + dir * 0.5, end_pos, null if hit.is_empty() else hit.collider, dmg, owner_body)
			continue
		if hit.is_empty():
			CombatFx.tracer(world, origin, to)
			continue
		CombatFx.tracer(world, origin, hit.position)
		var collider: Object = hit.collider
		if collider and collider.has_method("take_damage"):
			collider.take_damage(dmg, owner_body, hit.position)
			CombatFx.hit(world, hit.position, true)
		else:
			CombatFx.hit(world, hit.position, false)
	if not def.get("no_muzzle", false):
		CombatFx.muzzle(world, origin + aim_dir * 0.6)
	Audio.play(def.get("sfx", "shot_pistol"), origin)
	Events.noise(owner_body.global_position, float(def.get("noise_radius", 20.0)), owner_body)
	Events.camera_shake.emit(0.12 * pellets / 3.0 + 0.1)
	_play_attack_anim()
	attacked.emit(inventory.equipped)
	_emit_ammo()
	if not infinite and magazine() == 0:
		start_reload()
	return true


## Dispersão determinística: chumbos distribuídos em leque fixo (sem aleatoriedade).
func _pellet_dir(dir: Vector3, i: int, count: int, spread_deg: float) -> Vector3:
	if count <= 1 or spread_deg <= 0.0:
		return dir
	var right := dir.cross(Vector3.UP).normalized()
	var t := (float(i) / float(count - 1)) * 2.0 - 1.0
	var yaw := deg_to_rad(spread_deg * 0.5) * t
	var pitch := deg_to_rad(spread_deg * 0.15) * (1.0 if i % 2 == 0 else -1.0)
	return dir.rotated(Vector3.UP, yaw).rotated(right, pitch).normalized()


func melee_damage(id: String) -> float:
	var def := Config.weapon(id)
	var lvl := inventory.weapon_level(id)
	var skill := float(owner_body.melee_skill_mult()) if owner_body.has_method("melee_skill_mult") else 1.0
	return (float(def.damage) + float(def.get("damage_per_level", 0)) * lvl) * float(owner_body.stat("damage")) * skill


func _melee() -> bool:
	var def := current_def()
	var mult := 1.0
	var energy: EnergyComponent = owner_body.get("energy")
	if energy and not energy.consume(float(def.get("energy_cost", 0.0))):
		mult = Config.b("player.melee_without_energy_damage_mult", 0.5)
	_cooldown = float(def.attack_interval)
	_attack_anim = float(def.attack_interval) * 0.6
	# vira para o alvo, se houver
	var fwd := -owner_body.global_transform.basis.z
	if current_target:
		fwd = current_target.global_position - owner_body.global_position
		fwd.y = 0.0
		fwd = fwd.normalized()
		owner_body.rotation.y = atan2(-fwd.x, -fwd.z)
	var hits := 0
	var targets := owner_body.get_tree().get_nodes_in_group("enemies")
	targets.sort_custom(func(a, b): return a.global_position.distance_squared_to(owner_body.global_position) < b.global_position.distance_squared_to(owner_body.global_position))
	for e in targets:
		if hits >= int(def.get("max_targets", 1)) or not e.is_alive():
			continue
		var to: Vector3 = e.global_position - owner_body.global_position
		to.y = 0.0
		var reach := float(def.range) + float(e.get("radius") if e.get("radius") != null else 0.4)
		if to.length() > reach:
			continue
		if to.length() > 0.2 and rad_to_deg(fwd.angle_to(to.normalized())) > float(def.arc_deg) * 0.5:
			continue
		var dmg := melee_damage(inventory.equipped) * mult
		var hp: Vector3 = AutoAim.aim_point(e)
		e.take_damage(dmg, owner_body, hp)
		CombatFx.hit(owner_body.get_parent(), hp, true)
		hits += 1
	Audio.play(def.get("sfx", "swing_light"), owner_body.global_position)
	if hits > 0:
		Audio.play("hit_flesh", owner_body.global_position)
		Events.camera_shake.emit(0.15)
	Events.noise(owner_body.global_position, float(def.get("noise_radius", 3.0)), owner_body)
	_play_attack_anim()
	attacked.emit(inventory.equipped)
	return true


func _play_attack_anim() -> void:
	var v: Variant = owner_body.get("visual")
	if v:
		v.play("attack")


# ------------------------------------------------------------ recarga

func start_reload() -> bool:
	var def := current_def()
	if not is_firearm() or is_infinite() or is_reloading():
		return false
	if magazine() >= int(def.magazine) or reserve() <= 0:
		return false
	_reload_left = float(def.reload_time)
	Audio.play("reload", owner_body.global_position)
	reload_started.emit(_reload_left)
	return true


func _finish_reload() -> void:
	_reload_left = 0.0
	var def := current_def()
	if not is_firearm():
		return
	var need := int(def.magazine) - magazine()
	var got := inventory.remove(def.ammo, need)
	inventory.magazines[inventory.equipped] = magazine() + got
	reload_finished.emit()
	_emit_ammo()


func _emit_ammo() -> void:
	ammo_changed.emit(magazine(), reserve())


# ------------------------------------------------------------ melhorias (só corpo a corpo)

func can_upgrade(id: String) -> bool:
	var def := Config.weapon(id)
	return def.get("kind", "") == "melee" and inventory.weapon_level(id) < int(def.get("max_level", 0))


func upgrade_cost(id: String) -> int:
	var costs: Array = Config.weapon(id).get("upgrade_cost_scrap", [])
	var lvl := inventory.weapon_level(id)
	return int(costs[lvl]) if lvl < costs.size() else -1


## Melhora arma corpo a corpo gastando sucata. Armas de fogo nunca recebem melhorias.
func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	var cost := upgrade_cost(id)
	if cost < 0 or inventory.count("scrap") < cost:
		return false
	inventory.remove("scrap", cost)
	inventory.set_weapon_level(id, inventory.weapon_level(id) + 1)
	return true
