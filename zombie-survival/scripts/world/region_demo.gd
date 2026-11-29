## Monta a região demonstrativa (MVP: "Vila Abandonada", provisória).
## Toda a geometria é estática, filha de `nav_region` para gerar a navmesh.
class_name RegionDemo
extends RefCounted

const HALF := 85.0
const POND := Rect2(18.0, 12.0, 16.0, 16.0)  # x, z, largura, profundidade
const POND_FLOOR := -2.2
const WATER_Y := -0.35

## Pontos de interesse expostos para o mundo (spawn do jogador, zumbis fixos etc.).
var player_spawn := Vector3(0, 0.2, 26)
var fixed_zombies: Array = []  # [tipo, posição]
var lamps: Array[OmniLight3D] = []
var water: WaterArea
var ladder_area: ClimbArea
var container_area: ClimbArea


func build(nav_region: Node3D) -> void:
	_ground(nav_region)
	_road(nav_region)
	_pond(nav_region)

	# Casa acessível (porta para o sul) + escada até a laje
	PropFactory.house(nav_region, Vector3(-12, 0, 6))
	ladder_area = PropFactory.ladder(nav_region, Vector3(-6.85, 0, 8.8), 3.35, Vector3.RIGHT)
	PropFactory.pickup(nav_region, Vector3(-14.5, 0.1, 4.0), {"shotgun": 1, "ammo_shells": 12}, true, 0.0, "house_crate")
	PropFactory.pickup(nav_region, Vector3(-9.5, 0.1, 3.0), {"bandage": 2}, false, 240.0, "house_bandage")
	PropFactory.pickup(nav_region, Vector3(-12, 3.4, 4.5), {"medkit": 1, "ammo_pistol": 12}, true, 0.0, "roof_crate")

	# Contêiner escalável com o machado em cima (recompensa por escalar)
	container_area = PropFactory.container(nav_region, Vector3(6, 0, 2))
	PropFactory.pickup(nav_region, Vector3(6, 2.65, 2), {"axe": 1}, false, 0.0, "container_axe")

	# Posto abandonado com carros destruídos para vasculhar
	var canopy := Vector3(32, 0, -26)
	for p in [Vector3(-5, 0, -4), Vector3(5, 0, -4), Vector3(-5, 0, 4), Vector3(5, 0, 4)]:
		PropFactory.box(nav_region, Vector3(0.4, 4.0, 0.4), canopy + p + Vector3(0, 2, 0), "metal")
	PropFactory.box(nav_region, Vector3(12, 0.3, 10), canopy + Vector3(0, 4.15, 0), "car_red")
	PropFactory.box(nav_region, Vector3(1.2, 1.6, 0.8), canopy + Vector3(-1.5, 0.8, 0), "metal")
	PropFactory.box(nav_region, Vector3(1.2, 1.6, 0.8), canopy + Vector3(1.5, 0.8, 0), "metal")
	PropFactory.car_wreck(nav_region, canopy + Vector3(-3.5, 0, 6.5), 0.3, "car_red")
	PropFactory.car_wreck(nav_region, Vector3(-20, 0, -12), 1.4, "car_blue")
	PropFactory.car_wreck(nav_region, Vector3(14, 0, -9), -1.2, "car_red")
	PropFactory.pickup(nav_region, canopy + Vector3(-1.8, 0.1, 8.3), {"scrap": 4, "ammo_pistol": 10}, true, 300.0, "station_car")
	PropFactory.pickup(nav_region, Vector3(-20, 0.1, -9.6), {"scrap": 3, "gunpowder": 2}, true, 300.0, "blue_car")
	PropFactory.pickup(nav_region, canopy + Vector3(0, 0.1, 0), {"food_can": 2, "water_bottle": 2}, true, 180.0, "station_food")

	# Rifle protegido pelo chefe no canto distante (área iluminada)
	PropFactory.pickup(nav_region, Vector3(58, 0.1, 58), {"rifle": 1, "ammo_rifle": 16}, false, 0.0, "boss_rifle")
	for p in [Vector3(52, 0, 52), Vector3(64, 0, 52), Vector3(52, 0, 64), Vector3(64, 0, 64)]:
		PropFactory.rock(nav_region, p, 1.6)
	fixed_zombies.append(["colossus", Vector3(58, 0.2, 54)])

	# Cercas e postes
	PropFactory.fence(nav_region, Vector3(-20, 0, 14), Vector3(-4, 0, 14))
	PropFactory.fence(nav_region, Vector3(-20, 0, -2), Vector3(-20, 0, 14))
	for x in [-30.0, -10.0, 10.0, 30.0, 50.0]:
		lamps.append(PropFactory.street_lamp(nav_region, Vector3(x, 0, -10.2)))

	# Vegetação e rochas (posições determinísticas)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var placed := 0
	while placed < 70:
		var p := Vector3(rng.randf_range(-HALF + 5, HALF - 5), 0, rng.randf_range(-HALF + 5, HALF - 5))
		if _blocked(p):
			continue
		if rng.randf() < 0.8:
			PropFactory.tree(nav_region, p, rng.randf_range(0.8, 1.3))
		else:
			PropFactory.rock(nav_region, p, rng.randf_range(0.6, 1.4))
		placed += 1

	# Zumbis posicionados
	fixed_zombies.append(["walker", Vector3(-12, 0.2, 18)])
	fixed_zombies.append(["walker", Vector3(-3, 0.2, -2)])
	fixed_zombies.append(["runner", Vector3(20, 0.2, -8)])
	fixed_zombies.append(["brute", Vector3(34, 0.2, -18)])
	fixed_zombies.append(["screamer", Vector3(26, 0.2, -30)])

	# Limites do mapa
	for s in [[Vector3(0, 3, -HALF), Vector3(HALF * 2, 6, 1)], [Vector3(0, 3, HALF), Vector3(HALF * 2, 6, 1)],
			[Vector3(-HALF, 3, 0), Vector3(1, 6, HALF * 2)], [Vector3(HALF, 3, 0), Vector3(1, 6, HALF * 2)]]:
		PropFactory.box(nav_region, s[1], s[0], "rock").get_child(1).visible = false


func _blocked(p: Vector3) -> bool:
	if absf(p.z + 5.0) < 7.0:  # estrada
		return true
	if POND.grow(4.0).has_point(Vector2(p.x, p.z)):
		return true
	if Rect2(-22, -4, 34, 24).has_point(Vector2(p.x, p.z)):  # casa, contêiner, cerca
		return true
	if Rect2(22, -36, 22, 24).has_point(Vector2(p.x, p.z)):  # posto
		return true
	if Rect2(48, 48, 22, 22).has_point(Vector2(p.x, p.z)):  # arena do chefe
		return true
	if p.distance_to(player_spawn) < 6.0:
		return true
	return false


## Chão de grama com um buraco para o lago.
func _ground(parent: Node3D) -> void:
	var x0 := -HALF - 5
	var x1 := HALF + 5
	var px0 := POND.position.x
	var px1 := POND.end.x
	var pz0 := POND.position.y
	var pz1 := POND.end.y
	var th := 1.0
	var y := -th / 2.0
	# faixas: norte, sul, oeste, leste do lago
	_slab(parent, x0, x1, x0, pz0, y, th, "grass")
	_slab(parent, x0, x1, pz1, x1, y, th, "grass")
	_slab(parent, x0, px0, pz0, pz1, y, th, "grass")
	_slab(parent, px1, x1, pz0, pz1, y, th, "grass")


func _slab(parent: Node3D, xa: float, xb: float, za: float, zb: float, y: float, th: float, mat: String) -> void:
	PropFactory.box(parent, Vector3(xb - xa, th, zb - za), Vector3((xa + xb) / 2.0, y, (za + zb) / 2.0), mat)


func _road(parent: Node3D) -> void:
	PropFactory.box(parent, Vector3(HALF * 2, 0.04, 8), Vector3(0, 0.02, -5), "asphalt")
	for x in range(-80, 81, 8):
		PropFactory.box(parent, Vector3(3, 0.05, 0.25), Vector3(x, 0.03, -5), "sand", 0.0, false)


func _pond(parent: Node3D) -> void:
	var c := Vector3(POND.get_center().x, 0, POND.get_center().y)
	# fundo e paredes do lago
	PropFactory.box(parent, Vector3(POND.size.x, 0.5, POND.size.y), c + Vector3(0, POND_FLOOR - 0.25, 0), "sand")
	PropFactory.box(parent, Vector3(POND.size.x, -POND_FLOOR, 0.5), c + Vector3(0, POND_FLOOR / 2, -POND.size.y / 2 - 0.25), "dirt")
	PropFactory.box(parent, Vector3(POND.size.x, -POND_FLOOR, 0.5), c + Vector3(0, POND_FLOOR / 2, POND.size.y / 2 + 0.25), "dirt")
	PropFactory.box(parent, Vector3(0.5, -POND_FLOOR, POND.size.y), c + Vector3(-POND.size.x / 2 - 0.25, POND_FLOOR / 2, 0), "dirt")
	PropFactory.box(parent, Vector3(0.5, -POND_FLOOR, POND.size.y), c + Vector3(POND.size.x / 2 + 0.25, POND_FLOOR / 2, 0), "dirt")
	# rampa (praia) no lado sul para entrar e sair da água
	var ramp_len := 7.0
	var ang := atan2(-POND_FLOOR, ramp_len)
	var ramp := PropFactory.box(parent, Vector3(5, 0.3, ramp_len / cos(ang)), c + Vector3(-4, POND_FLOOR / 2 - 0.1, POND.size.y / 2 - ramp_len / 2), "sand")
	ramp.rotation.x = -ang  # extremidade sul sobe até o nível do chão
	# água
	water = WaterArea.new()
	water.surface_y = WATER_Y
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(POND.size.x, WATER_Y - POND_FLOOR, POND.size.y)
	cs.shape = shape
	water.add_child(cs)
	parent.add_child(water)
	water.position = c + Vector3(0, (WATER_Y + POND_FLOOR) / 2.0, 0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(POND.size.x, POND.size.y)
	PropFactory.mesh(parent, plane, c + Vector3(0, WATER_Y, 0), "water")
