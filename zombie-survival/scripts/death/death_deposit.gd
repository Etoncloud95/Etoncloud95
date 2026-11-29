## Local de recuperação de itens deixado na morte (modo normal). Vários podem
## existir ao mesmo tempo; cada um persiste até ser esvaziado.
class_name DeathDeposit
extends Area3D

signal emptied(deposit: DeathDeposit)

var deposit_id := 0
var death_number := 0
var contents: Dictionary = {}  # formato Inventory.to_dict (parcial)
var world_state: WorldState
var _beam: MeshInstance3D
var _t := 0.0


func setup(data: Dictionary, ws: WorldState) -> void:
	deposit_id = int(data.id)
	death_number = int(data.get("death_number", deposit_id))
	contents = data.items
	world_state = ws
	var p: Array = data.position
	position = Vector3(float(p[0]), float(p[1]), float(p[2]))


func _ready() -> void:
	add_to_group("deposits")
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.8
	cs.shape = sp
	cs.position.y = 0.5
	add_child(cs)
	# mochila + feixe de luz visível de longe (asset provisório)
	PropFactory.box(self, Vector3(0.5, 0.45, 0.3), Vector3(0, 0.25, 0), "cloth_bag", 0.0, false)
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.2
	cyl.height = 14.0
	cyl.radial_segments = 6
	_beam.mesh = cyl
	_beam.position.y = 7.0
	_beam.material_override = Materials.get_mat("deposit_beam")
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.9, 1.0)
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.position.y = 1.0
	add_child(l)


func _process(delta: float) -> void:
	_t += delta
	_beam.scale.x = 1.0 + sin(_t * 3.0) * 0.15
	_beam.scale.z = _beam.scale.x


func can_interact(_who: Node) -> bool:
	return not DeathRules.is_empty(contents)


func get_prompt() -> String:
	return tr("PROMPT_RECOVER") % [death_number, DeathRules.count_units(contents)]


func interact(_who: Node) -> void:
	Events.open_recovery.emit(self)


## Lista de entradas para a tela de recuperação: [tipo, id, quantidade].
func entries() -> Array:
	var out := []
	for w in contents.get("weapons", []):
		out.append(["weapon", w, 1])
	for id in contents.get("items", {}):
		out.append(["item", id, int(contents.items[id])])
	return out


func take(player: Node, kind: String, id: String) -> bool:
	var inv: Inventory = player.inventory
	if kind == "weapon":
		if not contents.weapons.has(id):
			return false
		inv.add_weapon(id)
		if contents.get("weapon_levels", {}).has(id):
			inv.set_weapon_level(id, int(contents.weapon_levels[id]))
		if contents.get("magazines", {}).has(id):
			inv.magazines[id] = int(contents.magazines[id])
		contents.weapons.erase(id)
	else:
		var n := int(contents.items.get(id, 0))
		if n <= 0:
			return false
		inv.add(id, n)
		contents.items.erase(id)
	Audio.play("pickup", global_position)
	if player.get("weapons"):
		player.weapons._emit_ammo()
	_check_empty()
	return true


func take_all(player: Node) -> int:
	var n := 0
	for e in entries():
		if take(player, e[0], e[1]):
			n += 1
	return n


func _check_empty() -> void:
	if DeathRules.is_empty(contents):
		if world_state:
			world_state.remove_deposit(deposit_id)
		Events.message("MSG_DEPOSIT_RECOVERED", [death_number])
		emptied.emit(self)
		queue_free()
