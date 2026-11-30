## Item coletável/saqueável no mundo (seção 13). Interação simples com feedback.
## respawn_time > 0: reaparece depois desse tempo (recursos renováveis);
## respawn_time <= 0: recurso limitado (some de vez).
class_name Pickup
extends Area3D

signal collected(pickup: Pickup)

@export var items: Dictionary = {}
@export var respawn_time := 0.0
@export var prompt_key := "PROMPT_PICKUP"
## Identificador estável para o salvamento (estado de coleta).
@export var pickup_id := ""
## Caixa de saque (data/loot.json): o conteúdo é sorteado ao abrir.
@export var loot_table := ""
## > 0: some sozinho depois desse tempo (itens deixados por zumbis).
@export var lifetime := 0.0

var available := true
var visual_root: Node3D
## Destaque (PropFactory.highlight): ícone flutuante e anel no chão.
var icon: Sprite3D
var icon_base_y := 1.0
var ring: MeshInstance3D
var _respawn_left := 0.0
var _bob_t := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitorable = true
	var s := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	s.shape = sphere
	s.position.y = 0.4
	add_child(s)
	add_to_group("pickups")


func can_interact(_who: Node) -> bool:
	return available


## Quantidade de um item ao coletar: munição encontrada vem sempre com
## data/loot.json > ammo_per_find unidades (50).
static func amount_of(id: String, listed: int) -> int:
	if Config.item(id).get("type", "") == "ammo":
		return int(Config.loot.get("ammo_per_find", listed))
	return listed


func get_prompt() -> String:
	if loot_table != "":
		return tr(prompt_key) + ": " + tr(LootTables.container(loot_table).get("name_key", loot_table))
	var names: PackedStringArray = []
	for id in items:
		names.append("%s x%d" % [tr(Config.item_name_key(id)), amount_of(id, int(items[id]))])
	return tr(prompt_key) + ": " + ", ".join(names)


func interact(who: Node) -> void:
	if not available or who.get("inventory") == null:
		return
	var inv: Inventory = who.inventory
	if loot_table != "":
		items = LootTables.roll(loot_table, inv)
		if items.is_empty():
			items = {"scrap": 1}
	for id in items:
		var n := amount_of(id, int(items[id]))
		inv.add(id, n)
		Events.item_picked.emit(id, n)
		if Config.item(id).get("type") == "weapon":
			Events.message("MSG_GOT_WEAPON", [tr(Config.item_name_key(id))])
		else:
			Events.message("MSG_PICKED", [tr(Config.item_name_key(id)), n])
	if who.get("weapons"):
		who.weapons._emit_ammo()
	Audio.play("pickup", global_position)
	available = false
	if visual_root:
		visual_root.visible = false
	_respawn_left = respawn_time
	collected.emit(self)


func get_state() -> Dictionary:
	return {"available": available, "respawn_left": _respawn_left}


func set_state(st: Dictionary) -> void:
	available = bool(st.get("available", true))
	_respawn_left = float(st.get("respawn_left", 0.0))
	if visual_root:
		visual_root.visible = available


func _process(delta: float) -> void:
	if lifetime > 0.0:
		lifetime -= delta
		if lifetime <= 0.0 or not available:
			queue_free()
			return
	if available and (icon or ring):
		_bob_t += delta
		if icon:
			icon.position.y = icon_base_y + sin(_bob_t * 3.0) * 0.1
		if ring:
			var k := 1.0 + 0.12 * sin(_bob_t * 4.0)
			ring.scale = Vector3(k, 0.12, k)
	if not available and respawn_time > 0.0:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			available = true
			if visual_root:
				visual_root.visible = true
