## Base preexistente (seção 16). Ativada com recursos; oferece armazenamento,
## descanso (cura + energia), loja, oficina (melhorias e fabricação) e missões.
## Também é o ponto de renascimento e uma referência no mapa.
class_name Base
extends Node3D

signal activated(base: Base)
signal core_destroyed(base: Base)

@export var base_id := "station"
var def: Dictionary
var storage: Inventory
var core: StaticBody3D
var core_health: HealthComponent
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("bases")
	def = Config.bases.get(base_id, {})
	var st := Session.world_state.base_state(base_id)
	storage = Inventory.new()
	storage.from_dict(st.storage)
	storage.changed.connect(func(): Session.world_state.base_state(base_id).storage = storage.to_dict())
	# gerador (núcleo) — asset provisório
	core = StaticBody3D.new()
	core.collision_layer = 1
	core.name = "Core"
	add_child(core)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 1.6, 1.0)
	cs.shape = bs
	cs.position.y = 0.8
	core.add_child(cs)
	PropFactory.box(core, Vector3(1.4, 1.2, 1.0), Vector3(0, 0.6, 0), "metal", 0.0, false)
	PropFactory.box(core, Vector3(0.5, 0.4, 0.5), Vector3(0, 1.4, 0), "core_glow", 0.0, false)
	core_health = HealthComponent.new()
	core.add_child(core_health)
	core_health.setup(400)
	core_health.died.connect(func(_s): core_destroyed.emit(self))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.4, 1.0, 0.5)
	_light.omni_range = 8.0
	_light.position.y = 2.0
	add_child(_light)
	InteractProxy.attach(self, 2.0)
	_refresh_visual()


func is_active() -> bool:
	return bool(Session.world_state.base_state(base_id).active)


func has_feature(f: String) -> bool:
	return Array(def.get("features", [])).has(f)


func display_name() -> String:
	return tr(def.get("name_key", base_id))


func activation_cost() -> Dictionary:
	return def.get("activation_cost", {})


func can_interact(_w: Node) -> bool:
	return true


func get_prompt() -> String:
	if is_active():
		return tr("PROMPT_BASE_OPEN") % display_name()
	var parts: PackedStringArray = []
	for id in activation_cost():
		parts.append("%s x%d" % [tr(Config.item_name_key(id)), activation_cost()[id]])
	return tr("PROMPT_BASE_ACTIVATE") % [display_name(), ", ".join(parts)]


func interact(who: Node) -> void:
	if not is_active():
		if not activate(who):
			Events.message("MSG_BASE_NEED", [_missing_text(who.inventory)])
			return
	Events.open_base.emit(self)


func _missing_text(inv: Inventory) -> String:
	var parts: PackedStringArray = []
	var cost := activation_cost()
	for id in cost:
		var miss := int(cost[id]) - inv.count(id)
		if miss > 0:
			parts.append("%s x%d" % [tr(Config.item_name_key(id)), miss])
	return ", ".join(parts)


func can_activate(inv: Inventory) -> bool:
	var cost := activation_cost()
	for id in cost:
		if inv.count(id) < int(cost[id]):
			return false
	return true


func activate(player: Node) -> bool:
	if is_active():
		return true
	if not can_activate(player.inventory):
		return false
	var cost := activation_cost()
	for id in cost:
		player.inventory.remove(id, int(cost[id]))
	Session.world_state.base_state(base_id).active = true
	Session.world_state.changed.emit()
	_refresh_visual()
	Audio.play("heal", global_position, 0.8)
	Events.message("MSG_BASE_ACTIVATED", [display_name()])
	activated.emit(self)
	SaveSystem.save_game("base_activated")
	return true


func _refresh_visual() -> void:
	_light.visible = is_active()
	_light.light_energy = 1.5 if is_active() else 0.0


## Alvo da horda: zumbis atacam o gerador (seção 19, defesa).
func take_damage(amount: float, source: Node = null, _p := Vector3.ZERO) -> float:
	var real := core_health.apply_damage(amount, source)
	if real > 0.0:
		Events.camera_shake.emit(0.1)
	return real


func is_alive() -> bool:
	return not core_health.is_dead()


func reset_core(hp: float) -> void:
	core_health.setup(hp)


func safe_radius() -> float:
	return float(def.get("safe_radius", 20.0)) if is_active() else 0.0


func respawn_point() -> Vector3:
	return global_position + Vector3(0, 0.2, 3.0)


# ------------------------------------------------------------ serviços

## Descanso: vida e energia completas; o tempo avança (seção 7 / 16).
func rest(player: Node) -> bool:
	if not is_active() or not has_feature("rest"):
		return false
	player.health.heal(player.health.max_health)
	player.energy.restore(player.energy.max_energy)
	var dn := get_tree().get_first_node_in_group("day_night")
	if dn:
		dn.set_hour(dn.hour + float(def.get("rest_hours", 3.0)))
	Audio.play("heal")
	Events.message("MSG_RESTED")
	return true


## Move uma pilha inteira entre mochila e armazém. to_storage=true: guarda.
func transfer(player: Node, id: String, to_storage: bool, amount := -1) -> bool:
	if not is_active() or not has_feature("storage"):
		return false
	var src: Inventory = player.inventory if to_storage else storage
	var dst: Inventory = storage if to_storage else player.inventory
	if Config.item(id).get("type") == "weapon" or Config.weapons.has(id):
		var w := String(Config.item(id).get("weapon", id))
		if not src.has_weapon(w) or src.is_innate(w) or (to_storage and w == player.inventory.equipped):
			return false
		dst.add_weapon(w)
		dst.set_weapon_level(w, src.weapon_level(w))
		if src.magazines.has(w):
			dst.magazines[w] = src.magazines[w]
		src.remove_weapon(w)
		if not to_storage:
			player.weapons._emit_ammo()
		return true
	if to_storage and not storage.items.has(id) and storage.items.size() + storage.weapons.size() >= int(def.get("storage_slots", 30)):
		Events.message("MSG_STORAGE_FULL")
		return false
	var n := src.count(id) if amount < 0 else mini(amount, src.count(id))
	if n <= 0:
		return false
	src.remove(id, n)
	dst.add(id, n)
	player.weapons._emit_ammo()
	return true


func buy(player: Node, item_id: String) -> bool:
	if not is_active() or not has_feature("shop"):
		return false
	var ok := Shop.buy(def.shop, item_id, player.inventory, Session.progression)
	if ok:
		Audio.play("pickup")
		player.weapons._emit_ammo()
	else:
		Events.message("MSG_NO_COINS")
	return ok


func sell(player: Node, item_id: String) -> bool:
	if not is_active() or not has_feature("shop"):
		return false
	var ok := Shop.sell(def.shop, item_id, player.inventory, Session.progression)
	if ok:
		Audio.play("ui_click")
	return ok


func craft(player: Node, recipe_id: String) -> bool:
	if not is_active() or not has_feature("workshop"):
		return false
	var ok := Crafting.craft(player.inventory, recipe_id)
	if ok:
		Audio.play("reload")
		player.weapons._emit_ammo()
	return ok


func upgrade_weapon(player: Node, weapon_id: String) -> bool:
	if not is_active() or not has_feature("workshop"):
		return false
	var ok: bool = player.weapons.upgrade(weapon_id)
	if ok:
		Audio.play("reload")
	return ok
