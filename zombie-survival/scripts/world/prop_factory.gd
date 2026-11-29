## Fábrica de objetos de cenário (ASSETS PROVISÓRIOS feitos com formas nativas).
## Cada função corresponde a um futuro modelo: para substituir, crie
## res://assets/models/<nome>.tscn — se existir, ele é instanciado no lugar.
class_name PropFactory
extends RefCounted

const WORLD_LAYER := 1


static func _override(name: String, parent: Node, pos: Vector3, rot_y: float) -> Node3D:
	var path := "res://assets/models/%s.tscn" % name
	if ResourceLoader.exists(path):
		var n: Node3D = load(path).instantiate()
		parent.add_child(n)
		n.position = pos
		n.rotation.y = rot_y
		return n
	return null


## Caixa estática com colisão.
static func box(parent: Node, size: Vector3, pos: Vector3, mat: String, rot_y := 0.0, collide := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	if collide:
		root.collision_layer = WORLD_LAYER
		root.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		root.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Materials.get_mat(mat)
	root.add_child(mi)
	parent.add_child(root)
	root.position = pos
	root.rotation.y = rot_y
	return root


## Distância máxima de desenho de objetos pequenos, por perfil de qualidade (seção 26).
const VIEW_DISTANCE := {"low": 55.0, "medium": 80.0, "high": 120.0}


static func view_distance() -> float:
	return VIEW_DISTANCE.get(String(Settings.get_value("quality")), 80.0)


static func mesh(parent: Node, m: Mesh, pos: Vector3, mat: String, far_cull := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if far_cull:
		mi.visibility_range_end = view_distance()
		mi.visibility_range_end_margin = 5.0
	mi.material_override = Materials.get_mat(mat)
	parent.add_child(mi)
	mi.position = pos
	return mi


static func tree(parent: Node, pos: Vector3, s := 1.0) -> Node3D:
	var o := _override("tree", parent, pos, 0.0)
	if o:
		return o
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	parent.add_child(body)
	body.position = pos
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.3 * s
	cyl.height = 3.0 * s
	cs.shape = cyl
	cs.position.y = 1.5 * s
	body.add_child(cs)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2 * s
	trunk.bottom_radius = 0.32 * s
	trunk.height = 3.0 * s
	trunk.radial_segments = 6
	mesh(body, trunk, Vector3(0, 1.5 * s, 0), "bark", true)
	for i in 3:
		var crown := SphereMesh.new()
		var r := (1.5 - i * 0.35) * s
		crown.radius = r
		crown.height = r * 1.6
		crown.radial_segments = 7
		crown.rings = 3
		mesh(body, crown, Vector3(0, (3.0 + i * 0.9) * s, 0), "leaves", true)
	return body


static func rock(parent: Node, pos: Vector3, s := 1.0) -> Node3D:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	parent.add_child(body)
	body.position = pos
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.8 * s
	cs.shape = sp
	cs.position.y = 0.3 * s
	body.add_child(cs)
	var m := SphereMesh.new()
	m.radius = 0.9 * s
	m.height = 1.2 * s
	m.radial_segments = 5
	m.rings = 2
	mesh(body, m, Vector3(0, 0.3 * s, 0), "rock", true)
	return body


## Casa acessível: porta, janelas, interior e laje no telhado (acessível pela escada).
static func house(parent: Node, pos: Vector3, rot_y := 0.0, w := 10.0, d := 8.0, h := 3.2) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = pos
	root.rotation.y = rot_y
	var t := 0.3
	var door := 1.8
	# fundo e laterais
	box(root, Vector3(w, h, t), Vector3(0, h / 2, -d / 2), "brick")
	box(root, Vector3(t, h, d), Vector3(-w / 2, h / 2, 0), "brick")
	# lateral direita com janela
	box(root, Vector3(t, h, d * 0.3), Vector3(w / 2, h / 2, -d * 0.35), "brick")
	box(root, Vector3(t, h, d * 0.3), Vector3(w / 2, h / 2, d * 0.35), "brick")
	box(root, Vector3(t, 1.0, d * 0.4), Vector3(w / 2, 0.5, 0), "brick")
	box(root, Vector3(t, 0.8, d * 0.4), Vector3(w / 2, h - 0.4, 0), "brick")
	# frente com porta centralizada
	var side_w := (w - door) / 2.0
	box(root, Vector3(side_w, h, t), Vector3(-(door + side_w) / 2.0, h / 2, d / 2), "brick")
	box(root, Vector3(side_w, h, t), Vector3((door + side_w) / 2.0, h / 2, d / 2), "brick")
	box(root, Vector3(door, h - 2.3, t), Vector3(0, 2.3 + (h - 2.3) / 2.0, d / 2), "brick")
	# piso e laje
	box(root, Vector3(w, 0.1, d), Vector3(0, 0.05, 0), "wood")
	box(root, Vector3(w + 0.4, 0.25, d + 0.4), Vector3(0, h + 0.125, 0), "concrete")
	# parapeito do telhado
	box(root, Vector3(w + 0.4, 0.5, 0.2), Vector3(0, h + 0.5, -(d + 0.2) / 2), "concrete")
	box(root, Vector3(w + 0.4, 0.5, 0.2), Vector3(0, h + 0.5, (d + 0.2) / 2), "concrete")
	box(root, Vector3(0.2, 0.5, d + 0.4), Vector3(-(w + 0.2) / 2, h + 0.5, 0), "concrete")
	# interior simples
	box(root, Vector3(2.0, 0.8, 1.0), Vector3(-2.5, 0.4, -2.5), "wood")
	box(root, Vector3(0.5, 2.0, 2.5), Vector3(-w / 2 + 0.5, 1.0, 1.5), "wood")
	return root


## Escada de mão com área de escalada. normal = direção para fora da parede.
static func ladder(parent: Node, pos: Vector3, height: float, normal: Vector3) -> ClimbArea:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = pos
	root.rotation.y = atan2(normal.x, normal.z)
	for x in [-0.35, 0.35]:
		box(root, Vector3(0.08, height, 0.08), Vector3(x, height / 2, 0.1), "wood", 0.0, false)
	var y := 0.3
	while y < height:
		box(root, Vector3(0.7, 0.06, 0.06), Vector3(0, y, 0.1), "wood", 0.0, false)
		y += 0.4
	var area := ClimbArea.new()
	area.climb_normal = Vector3.BACK
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, height + 0.3, 1.2)
	cs.shape = shape
	cs.position = Vector3(0, (height + 0.3) / 2.0, 0.5)
	area.add_child(cs)
	root.add_child(area)
	return area


## Contêiner com lateral escalável (sem escada: demonstra escalada em muro).
static func container(parent: Node, pos: Vector3, rot_y := 0.0) -> ClimbArea:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = pos
	root.rotation.y = rot_y
	box(root, Vector3(6.0, 2.6, 2.4), Vector3(0, 1.3, 0), "rust")
	for i in 7:
		box(root, Vector3(0.1, 2.5, 2.45), Vector3(-2.7 + i * 0.9, 1.3, 0), "rust", 0.0, false)
	var area := ClimbArea.new()
	area.climb_normal = Vector3.BACK
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.5, 2.9, 1.0)
	cs.shape = shape
	cs.position = Vector3(0, 1.45, 1.6)
	area.add_child(cs)
	root.add_child(area)
	return area


static func car_wreck(parent: Node, pos: Vector3, rot_y: float, color := "car_red") -> Node3D:
	var o := _override("car_wreck", parent, pos, rot_y)
	if o:
		return o
	var root := Node3D.new()
	parent.add_child(root)
	root.position = pos
	root.rotation.y = rot_y
	box(root, Vector3(1.9, 0.8, 4.2), Vector3(0, 0.6, 0), color)
	box(root, Vector3(1.7, 0.6, 2.0), Vector3(0, 1.3, -0.3), "glass")
	for x in [-0.9, 0.9]:
		for z in [-1.3, 1.3]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.35
			wheel.bottom_radius = 0.35
			wheel.height = 0.25
			wheel.radial_segments = 8
			var mi := mesh(root, wheel, Vector3(x, 0.3, z), "asphalt")
			mi.rotation.z = PI / 2
	root.rotation.z = 0.04  # levemente tombado (destruído)
	return root


static func fence(parent: Node, from: Vector3, to: Vector3) -> void:
	var dir := to - from
	var length := dir.length()
	var mid := (from + to) / 2.0
	var rot := atan2(dir.x, dir.z) + PI / 2
	box(parent, Vector3(length, 0.1, 0.08), mid + Vector3(0, 0.9, 0), "wood", rot, false)
	box(parent, Vector3(length, 0.1, 0.08), mid + Vector3(0, 0.45, 0), "wood", rot, false)
	box(parent, Vector3(length, 1.1, 0.12), mid + Vector3(0, 0.55, 0), "wood", rot).get_child(1).visible = false
	var n := int(length / 2.0) + 1
	for i in n + 1:
		box(parent, Vector3(0.12, 1.2, 0.12), from + dir * (float(i) / n) + Vector3(0, 0.6, 0), "wood", 0.0, false)


static func street_lamp(parent: Node, pos: Vector3) -> OmniLight3D:
	box(parent, Vector3(0.15, 4.5, 0.15), pos + Vector3(0, 2.25, 0), "metal")
	box(parent, Vector3(0.9, 0.1, 0.15), pos + Vector3(0.4, 4.45, 0), "metal", 0.0, false)
	box(parent, Vector3(0.35, 0.15, 0.3), pos + Vector3(0.8, 4.35, 0), "lamp_glow", 0.0, false)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.55)
	l.light_energy = 2.0
	l.omni_range = 11.0
	l.add_to_group("night_lights")
	parent.add_child(l)
	l.position = pos + Vector3(0.8, 4.1, 0)
	l.visible = false
	return l


## Item coletável com visual (caixa de madeira ou item flutuante colorido).
static func pickup(parent: Node, pos: Vector3, items: Dictionary, crate := false, respawn := 0.0, id := "") -> Pickup:
	var p := Pickup.new()
	p.items = items
	p.respawn_time = respawn
	p.pickup_id = id
	p.prompt_key = "PROMPT_SEARCH" if crate else "PROMPT_PICKUP"
	parent.add_child(p)
	p.position = pos
	var vis := Node3D.new()
	p.add_child(vis)
	p.visual_root = vis
	if crate:
		box(vis, Vector3(0.9, 0.6, 0.6), Vector3(0, 0.3, 0), "wood", 0.0, false)
		box(vis, Vector3(0.95, 0.08, 0.65), Vector3(0, 0.62, 0), "metal", 0.0, false)
	else:
		var first: String = items.keys()[0]
		var col := Color(Config.item(first).get("color", "#ffffff"))
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, 0.25, 0.35) if Config.item(first).get("type") != "weapon" else Vector3(0.7, 0.15, 0.2)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col * 0.35
		mi.material_override = m
		vis.add_child(mi)
		vis.set_meta("bob", true)
	return p
