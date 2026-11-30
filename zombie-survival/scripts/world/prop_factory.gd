## Fábrica de objetos do cenário (ASSETS PROVISÓRIOS, feitos com formas nativas e
## texturas pixel art). Cada função corresponde a um futuro modelo: se existir
## res://assets/models/<nome>.tscn, ele é instanciado no lugar.
class_name PropFactory
extends RefCounted

const WORLD_LAYER := 1
## Distância máxima de desenho de objetos pequenos, por perfil de qualidade (seção 26).
const VIEW_DISTANCE := {"low": 60.0, "medium": 90.0, "high": 130.0}


static func view_distance() -> float:
	return VIEW_DISTANCE.get(Settings.quality(), 90.0)


static func _override(name: String, parent: Node, pos: Vector3, rot_y: float) -> Node3D:
	var path := "res://assets/models/%s.tscn" % name
	if ResourceLoader.exists(path):
		var n: Node3D = load(path).instantiate()
		parent.add_child(n)
		n.position = pos
		n.rotation.y = rot_y
		return n
	return null


static func _root(parent: Node, pos: Vector3, rot_y: float) -> Node3D:
	var r := Node3D.new()
	parent.add_child(r)
	r.position = pos
	r.rotation.y = rot_y
	return r


## Caixa com colisão (opcional). Retorna o nó raiz.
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


static func mesh(parent: Node, m: Mesh, pos: Vector3, mat: String, far_cull := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Materials.get_mat(mat)
	if far_cull:
		mi.visibility_range_end = view_distance()
		mi.visibility_range_end_margin = 5.0
	parent.add_child(mi)
	mi.position = pos
	return mi


static func cylinder(parent: Node, r: float, h: float, pos: Vector3, mat: String, collide := true, segments := 10) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	if collide:
		root.collision_layer = WORLD_LAYER
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = r
		shape.height = h
		cs.shape = shape
		root.add_child(cs)
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segments
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Materials.get_mat(mat)
	root.add_child(mi)
	parent.add_child(root)
	root.position = pos
	return root


## Telhado de duas águas com beiral (duas placas inclinadas + oitões triangulares).
static func gable_roof(parent: Node3D, w: float, d: float, base_y: float, rise: float, roof_mat: String, gable_mat: String) -> void:
	var half := w / 2.0 + 0.35
	var slope := Vector2(half, rise).length()
	var ang := atan2(rise, half)
	for side in [-1, 1]:
		var plate := box(parent, Vector3(slope + 0.1, 0.16, d + 0.7), Vector3(side * half / 2.0, base_y + rise / 2.0, 0), roof_mat, 0.0, false)
		plate.rotation.z = -side * ang
	var prism := PrismMesh.new()
	prism.size = Vector3(w, rise, 0.2)
	for z in [-d / 2.0 + 0.1, d / 2.0 - 0.1]:
		mesh(parent, prism, Vector3(0, base_y + rise / 2.0, z), gable_mat)
	# cumeeira
	box(parent, Vector3(0.25, 0.25, d + 0.75), Vector3(0, base_y + rise + 0.02, 0), roof_mat, 0.0, false)


static func _window(parent: Node3D, pos: Vector3, rot_y: float, lit := false, shutter := "", boarded := false) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(1.1, 1.0, 0.08), Vector3.ZERO, "trim", 0.0, false)
	var g := box(r, Vector3(0.9, 0.8, 0.1), Vector3(0, 0, 0.02), "window_glow" if lit else "glass", 0.0, false)
	g.add_to_group("night_windows" if lit else "windows")
	box(r, Vector3(0.06, 0.8, 0.12), Vector3(0, 0, 0.04), "trim", 0.0, false)
	box(r, Vector3(0.9, 0.06, 0.12), Vector3(0, 0, 0.04), "trim", 0.0, false)
	box(r, Vector3(1.3, 0.1, 0.24), Vector3(0, -0.54, 0.08), "trim", 0.0, false)  # peitoril
	if shutter != "":
		for sx in [-0.8, 0.8]:  # venezianas
			box(r, Vector3(0.45, 1.05, 0.06), Vector3(sx, 0, 0.03), shutter, 0.0, false)
	if boarded:
		# tábuas pregadas (apocalipse)
		var b1 := box(r, Vector3(1.25, 0.16, 0.06), Vector3(0, 0.12, 0.1), "wood", 0.0, false)
		b1.rotation.z = 0.35
		var b2 := box(r, Vector3(1.25, 0.16, 0.06), Vector3(0, -0.15, 0.12), "wood", 0.0, false)
		b2.rotation.z = -0.28


## Casas criadas (para testes de acesso): [{root, w, d}]. Limpo a cada região.
static var houses: Array = []


static func _hash01(v: Vector3) -> float:
	return fposmod(sin(v.x * 12.9898 + v.z * 78.233) * 43758.5453, 1.0)


## Casa com telhado de duas águas, janelas com venezianas (algumas tapadas com
## tábuas), varanda coberta, chaminé, alicerce de pedra e INTERIOR SEMPRE
## ACESSÍVEL: piso no nível do chão e porta aberta (1,6 × 2,4 m), com móveis.
## A porta fica no lado +Z local. Retorna o nó raiz.
static func house(parent: Node, pos: Vector3, rot_y := 0.0, w := 8.0, d := 7.0, h := 3.0,
		wall := "wood_white", roof := "roof_gray", accessible := false) -> Node3D:
	var o := _override("house", parent, pos, rot_y)
	if o:
		return o
	var root := _root(parent, pos, rot_y)
	houses.append({"root": root, "w": w, "d": d})
	var t := 0.25
	var door := 1.6
	var door_h := 2.4
	var H := h + 0.3
	var hv := _hash01(pos)
	var shutters := ["car_blue", "wood_red", "roof_green", "trim"]
	var shutter: String = shutters[int(hv * 4.0) % 4]
	# paredes (do chão ao telhado) com vão de porta largo
	box(root, Vector3(w, H, t), Vector3(0, H / 2, -d / 2), wall)
	box(root, Vector3(t, H, d), Vector3(-w / 2, H / 2, 0), wall)
	box(root, Vector3(t, H, d), Vector3(w / 2, H / 2, 0), wall)
	var side_w := (w - door) / 2.0
	box(root, Vector3(side_w, H, t), Vector3(-(door + side_w) / 2.0, H / 2, d / 2), wall)
	box(root, Vector3(side_w, H, t), Vector3((door + side_w) / 2.0, H / 2, d / 2), wall)
	box(root, Vector3(door, H - door_h, t), Vector3(0, door_h + (H - door_h) / 2.0, d / 2), wall)
	# alicerce de pedra (visual, rente às paredes) e quinas/faixa de acabamento
	for z in [-d / 2, d / 2]:
		for sx in ([0.0] if z < 0.0 else [-(door + side_w) / 2.0, (door + side_w) / 2.0]):
			var ww: float = w + 0.3 if z < 0.0 else side_w + 0.15
			box(root, Vector3(ww, 0.45, t + 0.12), Vector3(sx, 0.22, z), "rock", 0.0, false)
	for x in [-w / 2, w / 2]:
		box(root, Vector3(t + 0.12, 0.45, d + 0.3), Vector3(x, 0.22, 0), "rock", 0.0, false)
		for z in [-d / 2, d / 2]:
			box(root, Vector3(0.32, H, 0.32), Vector3(x, H / 2, z), "trim", 0.0, false)
	for z in [-d / 2, d / 2]:
		box(root, Vector3(w + 0.35, 0.22, t + 0.14), Vector3(0, H - 0.11, z), "trim", 0.0, false)
	# porta: batente e folha aberta para dentro (encostada na parede)
	for sx in [-door / 2 - 0.06, door / 2 + 0.06]:
		box(root, Vector3(0.14, door_h, t + 0.1), Vector3(sx, door_h / 2, d / 2), "trim", 0.0, false)
	box(root, Vector3(door + 0.4, 0.18, t + 0.12), Vector3(0, door_h + 0.09, d / 2), "trim", 0.0, false)
	var leaf := box(root, Vector3(door - 0.1, door_h - 0.1, 0.08), Vector3(-door / 2 - 0.02, (door_h - 0.1) / 2, d / 2 - (door - 0.1) / 2 - 0.2), "wood_red" if hv > 0.5 else "wood", 0.0, false)
	leaf.rotation.y = PI / 2
	# janelas (algumas tapadas com tábuas)
	var k := 0
	for x in [-w / 3.0, w / 3.0]:
		_window(root, Vector3(x, 1.75, d / 2 + 0.14), 0.0, false, shutter, _hash01(pos + Vector3(k, 0, 1)) < 0.3)
		_window(root, Vector3(x, 1.75, -d / 2 - 0.14), PI, false, shutter, _hash01(pos + Vector3(k, 0, 2)) < 0.3)
		k += 1
	_window(root, Vector3(w / 2 + 0.14, 1.75, 0), PI / 2, false, shutter, hv < 0.25)
	_window(root, Vector3(-w / 2 - 0.14, 1.75, 0), -PI / 2, false, shutter, hv > 0.75)
	# floreiras sob as janelas da frente
	for x in [-w / 3.0, w / 3.0]:
		box(root, Vector3(1.1, 0.22, 0.25), Vector3(x, 1.08, d / 2 + 0.3), "wood", 0.0, false)
		box(root, Vector3(1.0, 0.14, 0.2), Vector3(x, 1.24, d / 2 + 0.3), "leaves", 0.0, false)
	gable_roof(root, w + t, d + t, H, w * 0.38, roof, wall)
	# chaminé com tampa
	box(root, Vector3(0.7, 1.6, 0.7), Vector3(w * 0.25, H + w * 0.3, -d * 0.2), "brick", 0.0, false)
	box(root, Vector3(0.9, 0.12, 0.9), Vector3(w * 0.25, H + w * 0.3 + 0.86, -d * 0.2), "concrete", 0.0, false)
	# varanda coberta (sem colisão nos postes: não atrapalha a entrada)
	var pw := door + 1.8
	box(root, Vector3(pw, 0.08, 1.6), Vector3(0, 0.04, d / 2 + 0.8), "wood", 0.0, false)
	var proof := box(root, Vector3(pw + 0.3, 0.12, 1.9), Vector3(0, door_h + 0.45, d / 2 + 0.85), roof, 0.0, false)
	proof.rotation.x = 0.18
	for sx in [-pw / 2 + 0.1, pw / 2 - 0.1]:
		box(root, Vector3(0.14, door_h + 0.4, 0.14), Vector3(sx, (door_h + 0.4) / 2, d / 2 + 1.5), "trim", 0.0, false)
	# interior: piso, tapete e móveis (sem bloquear a porta)
	box(root, Vector3(w - t, 0.05, d - t), Vector3(0, 0.025, 0), "wood", 0.0, false)
	box(root, Vector3(2.0, 0.02, 1.4), Vector3(0, 0.06, -0.3), "cloth_bag", 0.0, false)
	box(root, Vector3(1.4, 0.75, 0.8), Vector3(-w / 2 + 1.2, 0.375, -d / 2 + 1.0), "wood")  # mesa
	box(root, Vector3(0.45, 0.45, 0.45), Vector3(-w / 2 + 1.2, 0.225, -d / 2 + 1.75), "wood_red", 0.0, false)  # cadeira
	box(root, Vector3(0.45, 1.8, 1.8), Vector3(w / 2 - 0.45, 0.9, -d / 2 + 1.3), "wood")  # estante
	box(root, Vector3(0.5, 0.1, 1.6), Vector3(w / 2 - 0.5, 1.3, -d / 2 + 1.3), "car_red", 0.0, false)  # livros
	if d >= 6.0:
		box(root, Vector3(1.0, 0.45, 2.0), Vector3(w / 2 - 0.75, 0.225, d / 2 - 1.5), "cloth_bag")  # cama
		box(root, Vector3(0.8, 0.12, 0.4), Vector3(w / 2 - 0.75, 0.5, d / 2 - 2.3), "trim", 0.0, false)  # travesseiro
	return root


## Celeiro vermelho com portão grande e acabamento branco.
static func barn(parent: Node, pos: Vector3, rot_y := 0.0, w := 11.0, d := 14.0, h := 4.5) -> Node3D:
	var root := _root(parent, pos, rot_y)
	var t := 0.3
	box(root, Vector3(w, h, t), Vector3(0, h / 2, -d / 2), "wood_red")
	box(root, Vector3(t, h, d), Vector3(-w / 2, h / 2, 0), "wood_red")
	box(root, Vector3(t, h, d), Vector3(w / 2, h / 2, 0), "wood_red")
	var gate := 4.0
	var sw := (w - gate) / 2.0
	box(root, Vector3(sw, h, t), Vector3(-(gate + sw) / 2.0, h / 2, d / 2), "wood_red")
	box(root, Vector3(sw, h, t), Vector3((gate + sw) / 2.0, h / 2, d / 2), "wood_red")
	box(root, Vector3(gate, h - 3.4, t), Vector3(0, 3.4 + (h - 3.4) / 2.0, d / 2), "wood_red")
	# portão aberto (duas folhas) com X branco
	for s in [-1, 1]:
		var leaf := box(root, Vector3(gate / 2, 3.3, 0.12), Vector3(s * (gate / 2 + gate / 4 + 0.1), 1.65, d / 2 + 0.2), "wood_red")
		box(leaf, Vector3(gate / 2 - 0.1, 0.15, 0.14), Vector3(0, 0, 0.02), "trim", 0.0, false).rotation.z = 0.8
		box(leaf, Vector3(gate / 2 - 0.1, 0.15, 0.14), Vector3(0, 0, 0.02), "trim", 0.0, false).rotation.z = -0.8
	for x in [-w / 2, w / 2]:
		box(root, Vector3(0.2, h, 0.2), Vector3(x, h / 2, d / 2 + 0.05), "trim", 0.0, false)
	gable_roof(root, w + t, d + t, h, w * 0.5, "roof_gray", "wood_red")
	box(root, Vector3(1.6, 1.4, 0.1), Vector3(0, h + 1.2, d / 2 + 0.05), "wood", 0.0, false)  # porta do palheiro
	return root


static func tent(parent: Node, pos: Vector3, rot_y := 0.0, w := 3.0, d := 3.6, h := 2.2) -> Node3D:
	var root := _root(parent, pos, rot_y)
	var prism := PrismMesh.new()
	prism.size = Vector3(w, h, d)
	mesh(root, prism, Vector3(0, h / 2, 0), "canvas")
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w * 0.7, h * 0.7, d)
	cs.shape = bs
	cs.position.y = h * 0.35
	body.add_child(cs)
	root.add_child(body)
	return root


## Muro de paliçada entre dois pontos (com colisão).
static func palisade(parent: Node, from: Vector3, to: Vector3, height := 3.2) -> void:
	var dir := to - from
	var length := dir.length()
	var mid := (from + to) / 2.0
	var rot := atan2(dir.x, dir.z) + PI / 2
	box(parent, Vector3(length, height, 0.5), mid + Vector3(0, height / 2, 0), "palisade", rot)
	# pontas
	var prism := PrismMesh.new()
	prism.size = Vector3(0.5, 0.5, 0.5)
	var n := int(length / 1.0)
	var r := _root(parent, mid, rot)
	for i in n:
		var p := mesh(r, prism, Vector3(-length / 2 + 0.5 + i, height + 0.25, 0), "palisade", true)
		p.rotation.y = 0.0


## Escada com área de escalada. normal = direção para fora da parede.
static func ladder(parent: Node, pos: Vector3, height: float, normal: Vector3) -> ClimbArea:
	var root := _root(parent, pos, atan2(normal.x, normal.z))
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


## Torre de vigia com plataforma acessível por escada. Retorna a área da escada.
static func watchtower(parent: Node, pos: Vector3, height := 4.0) -> ClimbArea:
	var root := _root(parent, pos, 0.0)
	for x in [-1.4, 1.4]:
		for z in [-1.4, 1.4]:
			box(root, Vector3(0.25, height + 2.2, 0.25), Vector3(x, (height + 2.2) / 2, z), "wood")
	box(root, Vector3(3.4, 0.25, 3.4), Vector3(0, height - 0.12, 0), "wood")
	for s in [[Vector3(3.4, 0.9, 0.12), Vector3(0, height + 0.45, -1.65)], [Vector3(0.12, 0.9, 3.4), Vector3(-1.65, height + 0.45, 0)],
			[Vector3(0.12, 0.9, 3.4), Vector3(1.65, height + 0.45, 0)]]:
		box(root, s[0], s[1], "wood")
	var prism := PrismMesh.new()
	prism.size = Vector3(4.0, 1.2, 4.0)
	mesh(root, prism, Vector3(0, height + 2.8, 0), "roof_green")
	return ladder(root, Vector3(0, 0, 1.75), height + 0.05, Vector3.BACK)


static func water_tower(parent: Node, pos: Vector3, height := 6.0) -> ClimbArea:
	var root := _root(parent, pos, 0.0)
	for x in [-1.3, 1.3]:
		for z in [-1.3, 1.3]:
			box(root, Vector3(0.22, height, 0.22), Vector3(x, height / 2, z), "rust")
	box(root, Vector3(3.2, 0.2, 3.2), Vector3(0, height, 0), "wood")
	cylinder(root, 1.6, 2.6, Vector3(0, height + 1.4, 0), "rust", true, 12)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 1.8
	cone.height = 0.9
	cone.radial_segments = 12
	mesh(root, cone, Vector3(0, height + 3.1, 0), "metal")
	return ladder(root, Vector3(0, 0, 1.6), height + 0.05, Vector3.BACK)


static func silo(parent: Node, pos: Vector3, r := 2.2, h := 9.0) -> void:
	cylinder(parent, r, h, pos + Vector3(0, h / 2, 0), "metal", true, 14)
	var dome := SphereMesh.new()
	dome.radius = r
	dome.height = r * 1.2
	dome.is_hemisphere = true
	dome.radial_segments = 14
	dome.rings = 4
	mesh(parent, dome, pos + Vector3(0, h, 0), "rust")


static func hay_bale(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	var c := cylinder(r, 0.7, 1.3, Vector3(0, 0.7, 0), "hay", true, 10)
	c.rotation.z = PI / 2


static func barrel(parent: Node, pos: Vector3, mat := "rust") -> void:
	cylinder(parent, 0.35, 1.0, pos + Vector3(0, 0.5, 0), mat, true, 8)


# ------------------------------------------------------------ objetos de cenário (0.8.0)

## Poste de madeira com travessa e isoladores (colisão fina). Retorna o topo (para fios).
static func power_pole(parent: Node, pos: Vector3, rot_y := 0.0) -> Vector3:
	var r := _root(parent, pos, rot_y)
	cylinder(r, 0.14, 7.5, Vector3(0, 3.75, 0), "wood", true, 6)
	box(r, Vector3(1.8, 0.14, 0.14), Vector3(0, 7.0, 0), "wood", 0.0, false)
	for x in [-0.75, 0.0, 0.75]:
		box(r, Vector3(0.08, 0.2, 0.08), Vector3(x, 7.17, 0), "trim", 0.0, false)
	return pos + Vector3(0, 7.2, 0)


## Fio entre dois postes (caimento leve em 2 segmentos).
static func wire(parent: Node, a: Vector3, b: Vector3) -> void:
	var mid := (a + b) / 2.0 - Vector3(0, 0.6, 0)
	for seg in [[a, mid], [mid, b]]:
		var p0: Vector3 = seg[0]
		var p1: Vector3 = seg[1]
		var c := (p0 + p1) / 2.0
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.03, p0.distance_to(p1))
		var mi := mesh(parent, bm, c, "plastic_black", true)
		mi.basis = Basis.looking_at((p1 - p0).normalized(), Vector3.UP)


static func mailbox(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(0.1, 1.1, 0.1), Vector3(0, 0.55, 0), "wood", 0.0, false)
	box(r, Vector3(0.3, 0.28, 0.5), Vector3(0, 1.2, 0), "car_blue" if fposmod(pos.x, 2.0) < 1.0 else "car_red", 0.0, false)
	box(r, Vector3(0.04, 0.16, 0.06), Vector3(0.17, 1.34, 0.12), "paint_yellow", 0.0, false)


static func road_sign(parent: Node, pos: Vector3, rot_y := 0.0, stop := false) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(0.08, 2.4, 0.08), Vector3(0, 1.2, 0), "metal", 0.0, false)
	if stop:
		var c := CylinderMesh.new()
		c.top_radius = 0.42
		c.bottom_radius = 0.42
		c.height = 0.05
		c.radial_segments = 8
		var mi := mesh(r, c, Vector3(0, 2.3, 0.05), "car_red")
		mi.rotation.x = PI / 2
	else:
		var plate := box(r, Vector3(0.65, 0.65, 0.05), Vector3(0, 2.3, 0.05), "paint_yellow", 0.0, false)
		plate.rotation.z = PI / 4


static func trash_bags(parent: Node, pos: Vector3) -> void:
	for i in 3:
		var sm := SphereMesh.new()
		sm.radius = 0.32 - i * 0.03
		sm.height = 0.5 - i * 0.05
		sm.radial_segments = 6
		sm.rings = 3
		mesh(parent, sm, pos + Vector3((i - 1) * 0.42, 0.22, fposmod(i * 0.37, 0.3)), "plastic_black", true)


static func dumpster(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(1.9, 1.2, 1.2), Vector3(0, 0.7, 0), "paint_green")
	var lid := box(r, Vector3(1.95, 0.08, 1.25), Vector3(0, 1.35, -0.1), "paint_green", 0.0, false)
	lid.rotation.x = -0.25
	trash_bags(r, Vector3(1.6, 0, 0.6))


static func traffic_cone(parent: Node, pos: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.03
	c.bottom_radius = 0.2
	c.height = 0.6
	c.radial_segments = 6
	mesh(parent, c, pos + Vector3(0, 0.3, 0), "paint_orange", true)
	box(parent, Vector3(0.42, 0.04, 0.42), pos + Vector3(0, 0.02, 0), "paint_orange", 0.0, false)
	box(parent, Vector3(0.24, 0.07, 0.24), pos + Vector3(0, 0.36, 0), "trim", 0.0, false)


static func road_barrier(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(2.4, 0.35, 0.12), Vector3(0, 0.95, 0), "trim")
	for i in 4:
		box(r, Vector3(0.3, 0.36, 0.13), Vector3(-0.9 + i * 0.6, 0.95, 0), "car_red", 0.0, false)
	for x in [-1.0, 1.0]:
		box(r, Vector3(0.1, 0.9, 0.5), Vector3(x, 0.45, 0), "metal", 0.0, false)


static func sandbags(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(2.6, 0.9, 0.7), Vector3(0, 0.45, 0), "canvas")
	for row in 3:
		for i in 4:
			box(r, Vector3(0.62, 0.28, 0.72), Vector3(-0.96 + i * 0.64 + (0.32 if row % 2 else 0.0), 0.15 + row * 0.29, 0), "canvas", 0.0, false)


static func bench(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(1.6, 0.08, 0.45), Vector3(0, 0.45, 0), "wood", 0.0, false)
	box(r, Vector3(1.6, 0.4, 0.06), Vector3(0, 0.75, -0.2), "wood", 0.0, false)
	for x in [-0.7, 0.7]:
		box(r, Vector3(0.08, 0.45, 0.4), Vector3(x, 0.22, 0), "metal", 0.0, false)


static func wheelbarrow(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(0.7, 0.3, 0.9), Vector3(0, 0.55, 0), "rust", 0.0, false)
	cylinder(r, 0.22, 0.1, Vector3(0, 0.22, 0.55), "tire", false, 8).rotation.z = PI / 2
	for x in [-0.25, 0.25]:
		box(r, Vector3(0.05, 0.05, 1.0), Vector3(x, 0.45, -0.55), "wood", 0.0, false)


static func tractor(parent: Node, pos: Vector3, rot_y := 0.0) -> void:
	var r := _root(parent, pos, rot_y)
	box(r, Vector3(1.4, 1.1, 2.4), Vector3(0, 1.1, 0.4), "car_red")
	box(r, Vector3(1.2, 1.2, 1.1), Vector3(0, 2.0, -0.6), "glass", 0.0, false)
	box(r, Vector3(1.3, 0.1, 1.2), Vector3(0, 2.65, -0.6), "car_red", 0.0, false)
	box(r, Vector3(0.12, 0.9, 0.12), Vector3(0.4, 2.1, 1.2), "metal", 0.0, false)
	for x in [-0.95, 0.95]:
		cylinder(r, 0.85, 0.45, Vector3(x, 0.85, -0.7), "tire", false, 10).rotation.z = PI / 2
		cylinder(r, 0.45, 0.3, Vector3(x * 0.85, 0.45, 1.3), "tire", false, 8).rotation.z = PI / 2


static func well(parent: Node, pos: Vector3) -> void:
	var r := _root(parent, pos, 0.0)
	cylinder(r, 0.9, 0.9, Vector3(0, 0.45, 0), "rock", true, 10)
	cylinder(r, 0.7, 0.05, Vector3(0, 0.88, 0), "water", false, 10)
	for x in [-0.8, 0.8]:
		box(r, Vector3(0.12, 2.0, 0.12), Vector3(x, 1.0, 0), "wood", 0.0, false)
	gable_roof(r, 1.6, 1.4, 1.9, 0.5, "roof_red", "wood")
	box(r, Vector3(1.6, 0.08, 0.08), Vector3(0, 1.6, 0), "wood", 0.0, false)


static func pallets(parent: Node, pos: Vector3, rot_y := 0.0, n := 3) -> void:
	var r := _root(parent, pos, rot_y)
	for i in n:
		box(r, Vector3(1.2, 0.14, 1.0), Vector3(0, 0.07 + i * 0.16, 0), "wood", 0.0, i == 0)


static func tire_pile(parent: Node, pos: Vector3) -> void:
	for i in 3:
		var t := TorusMesh.new()
		t.inner_radius = 0.2
		t.outer_radius = 0.38
		t.rings = 8
		t.ring_segments = 4
		mesh(parent, t, pos + Vector3(fposmod(i * 0.13, 0.2), 0.12 + i * 0.17, 0), "tire", true)


static func campfire_remains(parent: Node, pos: Vector3) -> void:
	box(parent, Vector3(1.4, 0.03, 1.4), pos + Vector3(0, 0.015, 0), "ash", 0.0, false)
	for i in 6:
		var a := i * TAU / 6.0
		box(parent, Vector3(0.3, 0.2, 0.3), pos + Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75), "rock", a, false)
	for a in [0.3, 1.6]:
		box(parent, Vector3(0.9, 0.12, 0.12), pos + Vector3(0, 0.08, 0), "wood_red", a, false)


static func papers(parent: Node, pos: Vector3) -> void:
	for i in 3:
		box(parent, Vector3(0.3, 0.01, 0.22), pos + Vector3((i - 1) * 0.5, 0.01, fposmod(i * 0.47, 0.6) - 0.3), "paper", i * 0.9, false)


static func crate(parent: Node, pos: Vector3, s := 0.9, rot_y := 0.0) -> void:
	box(parent, Vector3(s, s, s), pos + Vector3(0, s / 2, 0), "wood", rot_y)


## Rocha de baixo polígono, achatada, com textura de pedra.
static func rock(parent: Node, pos: Vector3, s := 1.0) -> Node3D:
	var body := StaticBody3D.new()
	body.collision_layer = WORLD_LAYER
	parent.add_child(body)
	body.position = pos
	body.rotation.y = fposmod(pos.x * 12.9898 + pos.z * 78.233, TAU)  # determinístico
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.75 * s
	cs.shape = sp
	cs.position.y = 0.15 * s
	body.add_child(cs)
	var m := SphereMesh.new()
	m.radius = 0.95 * s
	m.height = 1.1 * s
	m.radial_segments = 7
	m.rings = 4
	var mi := mesh(body, m, Vector3(0, 0.2 * s, 0), "rock", true)
	mi.scale = Vector3(1.0, 0.7, 0.85)
	return body


static func container(parent: Node, pos: Vector3, rot_y := 0.0, mat := "rust") -> ClimbArea:
	var root := _root(parent, pos, rot_y)
	box(root, Vector3(6.0, 2.6, 2.4), Vector3(0, 1.3, 0), mat)
	box(root, Vector3(6.1, 0.12, 2.5), Vector3(0, 2.62, 0), "metal", 0.0, false)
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
	var root := _root(parent, pos, rot_y)
	# carroceria, capô mais baixo, cabine estreita com vidros, para-choques, rodas
	box(root, Vector3(1.9, 0.55, 4.3), Vector3(0, 0.62, 0), color)
	box(root, Vector3(1.86, 0.12, 1.3), Vector3(0, 0.95, 1.4), color, 0.0, false)
	box(root, Vector3(1.66, 0.6, 2.1), Vector3(0, 1.2, -0.35), color, 0.0, false)
	box(root, Vector3(1.7, 0.42, 1.9), Vector3(0, 1.22, -0.35), "glass", 0.0, false)
	box(root, Vector3(1.6, 0.08, 2.0), Vector3(0, 1.53, -0.35), color, 0.0, false)
	for z in [2.18, -2.18]:
		box(root, Vector3(2.0, 0.22, 0.14), Vector3(0, 0.45, z), "metal", 0.0, false)
	for x in [-0.7, 0.7]:
		box(root, Vector3(0.32, 0.16, 0.05), Vector3(x, 0.72, 2.17), "lamp_glow", 0.0, false)
	for x in [-0.92, 0.92]:
		for z in [-1.35, 1.35]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.36
			wheel.bottom_radius = 0.36
			wheel.height = 0.26
			wheel.radial_segments = 12
			var mi := mesh(root, wheel, Vector3(x, 0.36, z), "tire")
			mi.rotation.z = PI / 2
	root.rotation.z = sin(pos.x * 3.1 + pos.z * 1.7) * 0.04  # levemente tombado, determinístico
	return root


static func fence(parent: Node, from: Vector3, to: Vector3) -> void:
	var dir := to - from
	var length := dir.length()
	var mid := (from + to) / 2.0
	var rot := atan2(dir.x, dir.z) + PI / 2
	box(parent, Vector3(length, 0.12, 0.07), mid + Vector3(0, 0.95, 0), "wood", rot, false)
	box(parent, Vector3(length, 0.12, 0.07), mid + Vector3(0, 0.5, 0), "wood", rot, false)
	box(parent, Vector3(length, 1.1, 0.12), mid + Vector3(0, 0.55, 0), "wood", rot).get_child(1).visible = false
	var n := int(length / 2.2) + 1
	for i in n + 1:
		box(parent, Vector3(0.14, 1.25, 0.14), from + dir * (float(i) / n) + Vector3(0, 0.62, 0), "wood", 0.0, false)


static func bridge(parent: Node, from: Vector3, to: Vector3, width := 8.0) -> void:
	var dir := to - from
	var length := dir.length()
	var mid := (from + to) / 2.0
	var rot := atan2(dir.x, dir.z)
	box(parent, Vector3(width, 0.5, length), mid + Vector3(0, -0.25, 0), "wood", rot)
	var r := _root(parent, mid, rot)
	for s in [-1, 1]:
		box(r, Vector3(0.2, 1.0, length), Vector3(s * (width / 2 - 0.1), 0.5, 0), "wood")
		var n := int(length / 3.0)
		for i in n + 1:
			box(r, Vector3(0.3, 1.2, 0.3), Vector3(s * (width / 2 - 0.1), 0.6, -length / 2 + i * length / n), "wood", 0.0, false)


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


## Item coletável com visual (caixa para vasculhar ou item flutuante).
## Caixa de saque com conteúdo sorteado (data/loot.json).
static func loot_crate(parent: Node, pos: Vector3, table_id: String, id: String, rot_y := 0.0) -> Pickup:
	var t := LootTables.container(table_id)
	var p := Pickup.new()
	p.loot_table = table_id
	p.respawn_time = float(t.get("respawn", 600.0))
	p.pickup_id = id
	p.prompt_key = "PROMPT_SEARCH"
	parent.add_child(p)
	p.position = pos
	p.rotation.y = rot_y
	var vis := Node3D.new()
	p.add_child(vis)
	p.visual_root = vis
	var mat := String(t.get("material", "wood"))
	# cada caixa = 1 malha (corpo + tampa juntos) + detalhe: menos nós e chamadas de desenho
	match table_id:
		"equipment":
			merged_boxes(vis, [[Vector3(1.1, 0.45, 0.55), Vector3(0, 0.23, 0)], [Vector3(1.14, 0.08, 0.59), Vector3(0, 0.47, 0)],
				[Vector3(0.1, 0.46, 0.57), Vector3(-0.35, 0.23, 0)], [Vector3(0.1, 0.46, 0.57), Vector3(0.35, 0.23, 0)]], mat)
		"medical":
			merged_boxes(vis, [[Vector3(0.7, 0.5, 0.5), Vector3(0, 0.25, 0)], [Vector3(0.74, 0.06, 0.54), Vector3(0, 0.5, 0)]], mat)
			merged_boxes(vis, [[Vector3(0.36, 0.1, 0.02), Vector3(0, 0.3, 0.26)], [Vector3(0.1, 0.36, 0.02), Vector3(0, 0.3, 0.26)]], "car_red")
		_:
			merged_boxes(vis, [[Vector3(0.9, 0.6, 0.6), Vector3(0, 0.3, 0)], [Vector3(0.95, 0.08, 0.65), Vector3(0, 0.62, 0)],
				[Vector3(0.92, 0.08, 0.62), Vector3(0, 0.3, 0)]], mat)
	# caixas pequenas: não desenha de longe (economiza chamadas de desenho no celular)
	for mi in vis.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 45.0
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var icon := {"supplies": "food_can", "equipment": "ammo_pistol", "medical": "medkit"}.get(table_id, "btn_inventory") as String
	highlight(p, vis, icon, 1.35, 0.6)
	return p


## Várias caixas num só MeshInstance3D (mesmo material).
static func merged_boxes(parent: Node3D, parts: Array, mat: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		var bm := BoxMesh.new()
		bm.size = part[0]
		st.append_from(bm, 0, Transform3D(Basis(), part[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Materials.get_mat(mat)
	parent.add_child(mi)
	return mi


## Destaque de coletável: ícone do item flutuando (billboard pixel art) e anel
## brilhante pulsando no chão. Some junto com o item (fica em visual_root).
const HIGHLIGHT_COLOR := Color(1.0, 0.86, 0.25)
static var _ring_mesh: TorusMesh
static var _ring_mat: StandardMaterial3D


static func highlight(p: Pickup, vis: Node3D, icon_id: String, icon_y := 1.0, icon_m := 0.6) -> void:
	var tex: Texture2D = UiIcons.item(icon_id) if Config.item(icon_id).size() > 0 else UiIcons.get_icon(icon_id)
	if tex:
		var spr := Sprite3D.new()
		spr.texture = tex
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.shaded = false
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.pixel_size = icon_m / float(tex.get_height())
		spr.position.y = icon_y
		spr.visibility_range_end = 40.0
		spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spr.render_priority = 1
		vis.add_child(spr)
		p.icon = spr
		p.icon_base_y = icon_y
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.62
		_ring_mesh.outer_radius = 0.72
		_ring_mesh.rings = 20
		_ring_mesh.ring_segments = 3
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.albedo_color = HIGHLIGHT_COLOR
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_mat.disable_fog = false
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = _ring_mat
	ring.scale = Vector3(1.0, 0.12, 1.0)
	ring.position.y = 0.05
	ring.visibility_range_end = 40.0
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.add_child(ring)
	p.ring = ring


static func pickup(parent: Node, pos: Vector3, items: Dictionary, crate_visual := false, respawn := 0.0, id := "") -> Pickup:
	var p := Pickup.new()
	p.items = items
	p.respawn_time = respawn
	p.pickup_id = id
	p.prompt_key = "PROMPT_SEARCH" if crate_visual else "PROMPT_PICKUP"
	parent.add_child(p)
	p.position = pos
	var vis := Node3D.new()
	p.add_child(vis)
	p.visual_root = vis
	if crate_visual:
		merged_boxes(vis, [[Vector3(0.9, 0.6, 0.6), Vector3(0, 0.3, 0)], [Vector3(0.95, 0.08, 0.65), Vector3(0, 0.62, 0)]], "wood")
	else:
		# item solto: ícone grande do item flutuando (fácil de reconhecer) + anel
		var first: String = items.keys()[0]
		highlight(p, vis, first, 0.75, 0.75)
	if crate_visual:
		highlight(p, vis, "btn_inventory", 1.35, 0.6)
	return p
