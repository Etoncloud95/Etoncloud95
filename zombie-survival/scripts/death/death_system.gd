## Trata a morte do jogador conforme a modalidade (seção 15 / 20):
## - normal: divide o inventário (DeathRules) e cria um NOVO depósito no local;
##   depósitos anteriores continuam existindo.
## - survive: perda total, sem depósito (regras de data/rules_survive.json).
## Também faz o renascimento (na base ativa, se houver).
class_name DeathSystem
extends Node

signal death_processed(report: Dictionary)
signal respawned

var world: Node  # GameWorld
var rng := RandomNumberGenerator.new()
var last_report: Dictionary = {}


func _ready() -> void:
	rng.randomize()


## Cria os nós dos depósitos salvos no estado do mundo.
func restore_deposits() -> void:
	for d in Session.world_state.deposits:
		spawn_deposit_node(d)


func spawn_deposit_node(data: Dictionary) -> DeathDeposit:
	var dep := DeathDeposit.new()
	dep.setup(data, Session.world_state)
	world.add_child(dep)
	return dep


func on_player_died(player: Player) -> Dictionary:
	var rules: Dictionary = Session.rules().get("death", {})
	var lost := DeathRules.apply(player.inventory, rules, rng)
	var coins_lost := int(floor(Session.progression.coins * float(rules.get("coins_lost_fraction", 0.0))))
	if coins_lost > 0:
		Session.progression.spend_coins(coins_lost)
	var deposit: Dictionary = {}
	if rules.get("mode", "split") == "split" and rules.get("create_deposit", true) and not DeathRules.is_empty(lost):
		deposit = Session.world_state.add_deposit(_safe_position(player.global_position), lost)
		spawn_deposit_node(deposit)
	else:
		Session.world_state.deaths += 1
	player.weapons._emit_ammo()
	player.weapons.weapon_changed.emit(player.inventory.equipped)
	last_report = {"lost": lost, "lost_units": DeathRules.count_units(lost), "coins_lost": coins_lost,
		"deposit_id": int(deposit.get("id", 0)), "mode": Session.mode}
	death_processed.emit(last_report)
	return last_report


## Depósitos ficam acessíveis: no fundo do lago sobem para a margem da água.
func _safe_position(p: Vector3) -> Vector3:
	var out := p
	if world.region and world.region.water:
		var w: WaterArea = world.region.water
		if p.y < w.surface_y:
			out.y = w.surface_y - 0.6
	return out


func respawn(player: Player) -> void:
	var rules: Dictionary = Session.rules().get("death", {})
	var pos: Vector3 = world.respawn_point()
	player.revive(float(rules.get("respawn_health_fraction", 1.0)), float(rules.get("respawn_energy_fraction", 1.0)))
	if rules.get("respawn_with_starting_loadout", false):
		player.inventory.apply_loadout(Config.starting_loadout)
		player.weapons.weapon_changed.emit(player.inventory.equipped)
		player.weapons._emit_ammo()
	player.global_position = pos
	player.velocity = Vector3.ZERO
	if world.camera_rig:
		world.camera_rig.attach(player)
	respawned.emit()
