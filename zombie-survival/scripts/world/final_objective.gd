## Objetivo final do jogo (sorteado na abertura): chegar a este local "zera" o
## jogo. Cada tipo tem um cenário próprio e um feixe de luz amarelo visível de
## longe; no mapa aparece como ponto amarelo.
class_name FinalObjective
extends Area3D

signal reached

const RADIUS := 4.5

var objective_id := ""
var done := false
var _beam: MeshInstance3D
var _t := 0.0


static func build(parent: Node, id: String, pos: Vector3) -> FinalObjective:
	var o := FinalObjective.new()
	o.name = "FinalObjective"
	o.objective_id = id
	parent.add_child(o)
	o.global_position = pos
	o._make()
	return o


func _make() -> void:
	collision_layer = 0
	collision_mask = 2  # jogador
	monitoring = true
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = RADIUS
	cs.shape = sp
	cs.position.y = 1.0
	add_child(cs)
	body_entered.connect(_on_body)
	add_to_group("final_objective")
	match objective_id:
		"heliponto": _helipad()
		"antena": _antenna()
		"barco": _boat()
		"caminhao": _truck()
		"bunker": _bunker()
		"posto_militar": _outpost()
		_: _flare()
	# feixe amarelo (visível de longe) e anel no chão
	var beam := CylinderMesh.new()
	beam.top_radius = 0.55
	beam.bottom_radius = 0.9
	beam.height = 60.0
	beam.radial_segments = 8
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.15, 0.32)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_receive_shadows = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam = MeshInstance3D.new()
	_beam.mesh = beam
	_beam.material_override = m
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position.y = 30.0
	add_child(_beam)
	var ring := TorusMesh.new()
	ring.inner_radius = RADIUS - 0.3
	ring.outer_radius = RADIUS
	ring.rings = 24
	ring.ring_segments = 4
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.85, 0.2)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ri := MeshInstance3D.new()
	ri.mesh = ring
	ri.material_override = rm
	ri.position.y = 0.08
	ri.scale = Vector3(1, 0.15, 1)
	ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ri)


func _box(size: Vector3, pos: Vector3, mat: String, rot := 0.0, collide := false) -> void:
	PropFactory.box(self, size, pos, mat, rot, collide)


func _helipad() -> void:
	_box(Vector3(8, 0.15, 8), Vector3(0, 0.07, 0), "concrete")
	for p in [[Vector3(0.5, 0.05, 3.6), Vector3(-1.4, 0.16, 0)], [Vector3(0.5, 0.05, 3.6), Vector3(1.4, 0.16, 0)], [Vector3(2.4, 0.05, 0.5), Vector3(0, 0.16, 0)]]:
		_box(p[0], p[1], "lamp_glow")
	# helicóptero de resgate
	_box(Vector3(1.8, 1.6, 4.2), Vector3(0, 1.05, -1.0), "car_white", 0.0, true)
	_box(Vector3(0.5, 0.5, 4.0), Vector3(0, 1.4, 2.8), "car_white")
	_box(Vector3(9.0, 0.08, 0.3), Vector3(0, 2.0, -1.0), "metal")
	_box(Vector3(0.3, 0.08, 9.0), Vector3(0, 2.0, -1.0), "metal")
	_box(Vector3(1.6, 0.6, 1.4), Vector3(0, 1.3, -2.6), "glass")
	_box(Vector3(1.9, 0.18, 0.18), Vector3(0, 0.3, -0.4), "metal")
	_box(Vector3(0.12, 0.12, 4.4), Vector3(-0.85, 0.12, -1.0), "metal")
	_box(Vector3(0.12, 0.12, 4.4), Vector3(0.85, 0.12, -1.0), "metal")


func _antenna() -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var leg := BoxMesh.new()
			leg.size = Vector3(0.15, 14.0, 0.15)
			var mi := PropFactory.mesh(self, leg, Vector3(x * 0.6, 7.0, z * 0.6), "rust")
			mi.rotation = Vector3(z * 0.05, 0, -x * 0.05)
	for y in range(1, 14, 2):
		_box(Vector3(1.6 - y * 0.06, 0.08, 0.08), Vector3(0, y, 0.6 - y * 0.02), "rust")
		_box(Vector3(1.6 - y * 0.06, 0.08, 0.08), Vector3(0, y, -0.6 + y * 0.02), "rust")
	_box(Vector3(0.6, 0.6, 0.6), Vector3(0, 14.3, 0), "lamp_glow")
	_box(Vector3(2.2, 2.0, 2.2), Vector3(2.8, 1.0, 0), "concrete", 0.0, true)
	_box(Vector3(0.9, 1.6, 0.05), Vector3(2.8, 0.8, 1.11), "wood")


func _boat() -> void:
	_box(Vector3(2.4, 0.9, 6.0), Vector3(0, 0.45, 0), "car_white", 0.3, true)
	_box(Vector3(2.2, 0.2, 5.6), Vector3(0, 0.95, 0), "wood", 0.3)
	_box(Vector3(1.4, 1.0, 1.6), Vector3(0.3, 1.5, -1.0), "car_blue", 0.3)
	_box(Vector3(1.2, 0.4, 1.4), Vector3(0.3, 1.6, -1.0), "glass", 0.3)
	_box(Vector3(0.3, 0.3, 4.0), Vector3(-2.5, 0.15, 1.5), "wood", 0.3)


func _truck() -> void:
	_box(Vector3(2.5, 2.2, 3.0), Vector3(0, 1.3, 2.5), "canvas", 0.0, true)
	_box(Vector3(2.5, 2.6, 4.8), Vector3(0, 1.6, -1.6), "canvas", 0.0, true)
	_box(Vector3(2.2, 0.8, 0.1), Vector3(0, 1.8, 4.0), "glass")
	for z in [2.6, -0.4, -2.8]:
		for x in [-1.25, 1.25]:
			var w := CylinderMesh.new()
			w.top_radius = 0.5
			w.bottom_radius = 0.5
			w.height = 0.35
			var mi := PropFactory.mesh(self, w, Vector3(x, 0.5, z), "tire")
			mi.rotation.z = PI / 2
	_box(Vector3(0.6, 0.6, 0.02), Vector3(0, 2.2, -4.02), "lamp_glow")


func _bunker() -> void:
	_box(Vector3(6, 1.2, 5), Vector3(0, 0.6, -1.5), "concrete", 0.0, true)
	_box(Vector3(6.4, 0.3, 5.4), Vector3(0, 1.35, -1.5), "concrete")
	_box(Vector3(1.6, 0.12, 1.6), Vector3(0, 0.07, 2.2), "metal")
	_box(Vector3(1.2, 0.06, 1.2), Vector3(0, 0.15, 2.2), "rust")
	_box(Vector3(0.5, 0.3, 0.02), Vector3(0, 1.0, 1.01), "lamp_glow")


func _outpost() -> void:
	for p in [Vector3(-2.5, 0.5, 0), Vector3(2.5, 0.5, 0), Vector3(0, 0.5, -2.5)]:
		_box(Vector3(2.6, 1.0, 0.8), p, "canvas", 0.0 if p.z == 0.0 else PI / 2, true)
	_box(Vector3(3.6, 2.2, 3.0), Vector3(0, 1.1, -5.0), "canvas", 0.0, true)
	_box(Vector3(0.1, 4.0, 0.1), Vector3(3.5, 2.0, -3.5), "metal")
	_box(Vector3(1.2, 0.7, 0.04), Vector3(4.1, 3.6, -3.5), "car_white")


func _flare() -> void:
	_box(Vector3(0.4, 1.6, 0.4), Vector3(0, 0.8, 0), "metal")
	_box(Vector3(0.6, 0.6, 0.6), Vector3(0, 1.9, 0), "lamp_glow")
	_box(Vector3(2.0, 0.8, 1.2), Vector3(2.0, 0.4, 0.5), "crate_military", 0.4, true)


func _process(delta: float) -> void:
	_t += delta
	if _beam:
		(_beam.material_override as StandardMaterial3D).albedo_color.a = 0.24 + 0.1 * sin(_t * 2.5)


func _on_body(body: Node) -> void:
	if done or not (body is Player) or not body.is_alive():
		return
	done = true
	reached.emit()
