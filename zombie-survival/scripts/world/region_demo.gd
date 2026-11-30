## Região explorável do MVP: "Planície Central", no layout do mapa do mundo
## (assets/reference/mapa_do_mundo.jpg): Base Segura no centro, fazendas a
## noroeste/nordeste, subúrbios a sudoeste/sudeste, rios a oeste e ao sul, canal a
## leste, floresta de pinheiros ao norte, lago com Zona de Horda a nordeste e o
## Complexo Industrial (bloqueado) do outro lado da ponte sul.
## Norte = -Z. Toda a geometria estática fica sob `nav_region` (navmesh).
class_name RegionDemo
extends RefCounted

const HALF := 125.0
## Versão do layout: aumente ao mudar a geometria (invalida o navmesh pré-calculado).
const LAYOUT_VERSION := 6
## Área jogável (x, z, largura, profundidade) — inclui o Complexo Industrial.
const BOUNDS := Rect2(-112, -122, 225, 268)
const WATER_Y := -0.8
const RIVER_W := 102.0   # x do rio oeste
const RIVER_S := 100.0   # z do rio sul
const CHANNEL_E := 104.0  # x do canal leste
const LAKE := Vector2(78, -92)
const LAKE_R := 18.0
const MAIN_ROAD_Z := 18.0
const NS_ROAD_X := 8.0
const BASE_RECT := Rect2(-12, -28, 40, 36)
const INDUSTRIAL := Rect2(-30, 110, 80, 34)
## Campo aberto e plano usado pelos testes automatizados (sem objetos).
const TEST_MEADOW := Rect2(-94, -6, 56, 38)

var player_spawn := Vector3(8, 0.2, 26)
var fixed_zombies: Array = []  # [tipo, posição]
var lamps: Array[OmniLight3D] = []
var water: WaterArea  # lago (natação)
var ladder_area: ClimbArea  # torre de vigia da base
var container_area: ClimbArea
var base: Base
var barricade: Barricade  # Complexo Industrial
var boss_spawn := Vector3(86, 0.2, -68)
var pois: Dictionary = {}
var map_shapes: Array = []
var locked_areas: Array = []  # [{"region": id, "rect": Rect2}]
var safehouse_rect := Rect2()  # casa acessível da base (x, z, w, d)
var suburb_house_rect := Rect2()  # casa acessível do subúrbio oeste
var terrain: Terrain
var vegetation: Vegetation
var _occupied: Array[Rect2] = []
## Pontos possíveis para o início do jogo (acidente). Cada novo jogo começa num
## deles, longe do anterior (ver pick_start).
var start_spots: Array[Vector3] = []
## Áreas de início (cada novo jogo começa numa área diferente das últimas).
## Pontos validados por teste (livres de construções, longe do rio e da base).
const START_AREAS := {
	"fazenda_oeste": [Vector2(-75, -33), Vector2(-44, -85)],
	"fazenda_leste": [Vector2(33, -74), Vector2(87, -41)],
	"suburbio_oeste": [Vector2(-84, 74), Vector2(-30, 70)],
	"suburbio_leste": [Vector2(87, 50), Vector2(34, 78)],
	"estrada_leste": [Vector2(46, -14), Vector2(72, 6)],
	"campos_sul": [Vector2(-16, 80), Vector2(24, 60)],
	"beira_rio_oeste": [Vector2(-84, -22), Vector2(-62, -14)],
}
## Objetivo final (sorteado na abertura): chegar a um destes locais "zera" o jogo.
const OBJECTIVES := {
	"heliponto": Vector2(-66, -100),
	"antena": Vector2(0, -104),
	"barco": Vector2(-33, 83),
	"caminhao": Vector2(57, 83),
	"bunker": Vector2(-84, 50),
	"posto_militar": Vector2(-84, -66),
	"sinalizador": Vector2(87, 7),
}
const OBJECTIVE_MIN_DIST := 110.0
## Quantas áreas recentes são evitadas: todas menos uma (percorre o mapa
## inteiro antes de repetir uma área).
const START_HISTORY := 6
const START_MIN_DIST := 60.0
## Posições das caixas de saque espalhadas.
var loot_spots: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()


# ------------------------------------------------------------------ relevo

func _river_dist(x: float, z: float) -> float:
	var d := INF
	if z < RIVER_S + 8.0:
		d = minf(d, absf(x + RIVER_W))
		d = minf(d, absf(x - CHANNEL_E))
	if x > -RIVER_W - 8.0:
		d = minf(d, absf(z - RIVER_S))
	return d


func height_at(x: float, z: float) -> float:
	var h := 0.0
	var rd := _river_dist(x, z)
	if rd < 12.0:
		h = -3.0 * (1.0 - smoothstep(6.5, 12.0, rd))
		# cabeceiras das pontes: margem plana até o vão do rio
		var on_bridge := (absf(z - MAIN_ROAD_Z) < 5.5 and (absf(x + RIVER_W) < 14.0 or absf(x - CHANNEL_E) < 14.0)) \
			or (absf(x - NS_ROAD_X) < 5.5 and absf(z - RIVER_S) < 14.0)
		if on_bridge and rd > 6.0:
			h = 0.0
	var ld := Vector2(x, z).distance_to(LAKE)
	if ld < LAKE_R:
		h = minf(h, -3.0 * (1.0 - smoothstep(7.0, LAKE_R, ld)))
	elif z < -86.0 and rd > 14.0:
		# colinas suaves na floresta do norte
		var k := smoothstep(-86.0, -118.0, z)
		h += k * (1.2 + 1.3 * sin(x * 0.07 + 1.3) * cos(z * 0.11))
	return h


func color_at(x: float, z: float, h: float) -> Color:
	var dirt := 0.0
	var sand := 0.0
	var dark := 0.0
	var rd := _river_dist(x, z)
	var ld := Vector2(x, z).distance_to(LAKE)
	if rd < 13.0 or ld < LAKE_R + 1.5:
		sand = 1.0 - smoothstep(9.0, 13.5, minf(rd, ld - LAKE_R + 11.0))
	# estradas de terra das fazendas e caminho até o lago
	var dd := minf(_seg_dist(Vector2(x, z), Vector2(-72, -48), Vector2(72, -48)), _seg_dist(Vector2(x, z), Vector2(62, -48), Vector2(74, -74)))
	dirt = maxf(dirt, 1.0 - smoothstep(2.0, 3.5, dd))
	if BASE_RECT.grow(-0.5).has_point(Vector2(x, z)):
		dirt = 0.85
	for f in [Rect2(-80, -60, 18, 22), Rect2(64, -58, 18, 18)]:
		if f.has_point(Vector2(x, z)):
			dirt = 1.0
	if INDUSTRIAL.has_point(Vector2(x, z)):
		dirt = 0.7
	if z < -82.0:
		dark = smoothstep(-82.0, -92.0, z)
	dark = maxf(dark, 0.5 + 0.5 * sin(x * 0.13 + z * 0.05) * sin(z * 0.11 - x * 0.03) - 0.35)
	return Color(dirt, sand, clampf(dark, 0.0, 1.0))


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# ------------------------------------------------------------------ construção

func build(nav_region: Node3D) -> void:
	_rng.seed = 2026
	PropFactory.houses.clear()
	terrain = Terrain.new()
	terrain.name = "Terrain"
	terrain.rect = Rect2(-140, -150, 290, 310)
	terrain.height_fn = height_at
	terrain.color_fn = color_at
	nav_region.add_child(terrain)
	terrain.build()
	vegetation = Vegetation.new()
	vegetation.name = "Vegetation"
	vegetation.view_distance = PropFactory.view_distance()
	for area in START_AREAS:
		for sp in START_AREAS[area]:
			vegetation.exclusions.append(sp)
	for id in OBJECTIVES:
		vegetation.exclusions.append(OBJECTIVES[id])
	_map_base_shapes()
	_water(nav_region)
	_roads(nav_region)
	_safe_base(nav_region)
	_farms(nav_region)
	_suburbs(nav_region)
	_lake_arena(nav_region)
	_industrial(nav_region)
	_bridges_and_barricades(nav_region)
	_bounds(nav_region)
	_scatter_props(nav_region)
	_scatter_vegetation()
	nav_region.add_child(vegetation)
	vegetation.build()
	_backdrop(nav_region)
	_scatter_loot(nav_region)
	for area in START_AREAS:
		for c in START_AREAS[area]:
			var sp := Vector3(c.x, 0, c.y)
			if _free(sp, 4.0):
				sp.y = height_at(sp.x, sp.z)
				start_spots.append(sp)

	_poi(nav_region, "base_segura", Vector3(8, 1, -10), 16.0)
	_poi(nav_region, "fazenda_oeste", Vector3(-58, 1, -60), 13.0)
	_poi(nav_region, "fazenda_leste", Vector3(60, 1, -60), 13.0)
	_poi(nav_region, "suburbio_oeste", Vector3(-55, 1, 52), 14.0)
	_poi(nav_region, "suburbio_leste", Vector3(55, 1, 52), 14.0)
	_poi(nav_region, "lago_horda", Vector3(82, 1, -76), 13.0)
	_poi(nav_region, "complexo_industrial", Vector3(10, 1, 126), 14.0)

	fixed_zombies.append(["walker", Vector3(-52, 0.2, 44)])
	fixed_zombies.append(["walker", Vector3(-58, 0.2, 60)])
	fixed_zombies.append(["walker", Vector3(52, 0.2, 46)])
	fixed_zombies.append(["runner", Vector3(40, 0.2, 18)])
	fixed_zombies.append(["brute", Vector3(-52, 0.2, -52)])
	fixed_zombies.append(["screamer", Vector3(55, 0.2, -52)])
	fixed_zombies.append(["colossus", boss_spawn])


func _occupy(r: Rect2) -> void:
	_occupied.append(r)


func _map_rect(r: Rect2, color: String) -> void:
	map_shapes.append({"rect": r, "color": Color(color)})


func _map_dot(p: Vector3, radius: float, color: String) -> void:
	map_shapes.append({"dot": Vector2(p.x, p.z), "radius": radius, "color": Color(color)})


func _map_base_shapes() -> void:
	_map_rect(Rect2(-150, -160, 300, 320), "#4e7a35")
	_map_rect(Rect2(-150, -160, 300, 38), "#2f5a2a")  # floresta norte
	_map_rect(Rect2(-RIVER_W - 7, -160, 14, 268), "#3f7fb3")
	_map_rect(Rect2(CHANNEL_E - 7, -160, 60, 268), "#3f7fb3")
	_map_rect(Rect2(-RIVER_W - 7, RIVER_S - 7, 260, 14), "#3f7fb3")
	_map_rect(Rect2(LAKE.x - 11, LAKE.y - 11, 22, 22), "#3f7fb3")


func _water(parent: Node3D) -> void:
	# superfícies (visual) e volumes de natação
	var spans := [
		[Vector3(-RIVER_W, 0, -20), Vector3(14, 0, 260)],
		[Vector3(CHANNEL_E + 20, 0, -20), Vector3(56, 0, 260)],
		[Vector3(20, 0, RIVER_S), Vector3(260, 0, 14)],
		[Vector3(LAKE.x, 0, LAKE.y), Vector3(28, 0, 28)],
	]
	for s in spans:
		var plane := PlaneMesh.new()
		plane.size = Vector2(s[1].x, s[1].z)
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.material_override = Materials.get_mat("water")
		parent.add_child(mi)
		mi.position = s[0] + Vector3(0, WATER_Y, 0)
		var area := WaterArea.new()
		area.surface_y = WATER_Y
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(s[1].x, 3.0, s[1].z)
		cs.shape = shape
		area.add_child(cs)
		parent.add_child(area)
		area.position = s[0] + Vector3(0, WATER_Y - 1.5, 0)
		if s[0].x == LAKE.x:
			water = area


## Estrada asfaltada (faixa com UV ao longo do comprimento para a linha central).
func _road(parent: Node3D, from: Vector2, to: Vector2, width: float, lines := true) -> void:
	var dir := (to - from)
	var length := dir.length()
	var side := Vector2(-dir.y, dir.x).normalized() * width / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [from - side, from + side, to + side, to - side]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, length / 4.0), Vector2(0, length / 4.0)]
	st.set_normal(Vector3.UP)
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[i])
		st.add_vertex(Vector3(corners[i].x, 0.03, corners[i].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = Materials.texture("road" if lines else "asphalt")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	mi.material_override = m
	parent.add_child(mi)
	var r := Rect2(minf(from.x, to.x), minf(from.y, to.y), absf(dir.x), absf(dir.y)).grow(width / 2.0 + 1.0)
	_occupy(r)
	_map_rect(r.grow(-1.0), "#55555a")


func _roads(parent: Node3D) -> void:
	_road(parent, Vector2(-RIVER_W + 9, MAIN_ROAD_Z), Vector2(CHANNEL_E - 9, MAIN_ROAD_Z), 8.0)
	_road(parent, Vector2(NS_ROAD_X, 9), Vector2(NS_ROAD_X, RIVER_S - 9), 8.0)
	_road(parent, Vector2(NS_ROAD_X, -48), Vector2(NS_ROAD_X, -29), 7.0)
	_road(parent, Vector2(-55, MAIN_ROAD_Z + 4), Vector2(-55, 74), 6.0, false)
	_road(parent, Vector2(55, MAIN_ROAD_Z + 4), Vector2(55, 74), 6.0, false)
	_map_rect(Rect2(-72, -50, 144, 4), "#8a6d4f")
	# carros abandonados (congestionamento perto do cruzamento e das pontes)
	var cars := [[Vector3(-22, 0, 16), 1.5, "car_red", "car_a", {"scrap": 4, "ammo_pistol": 10}],
		[Vector3(-14, 0, 21), 1.7, "car_white", "", {}], [Vector3(24, 0, 20.5), -1.6, "car_blue", "car_b", {"scrap": 3, "gunpowder": 2}],
		[Vector3(34, 0, 15), 1.45, "car_red", "", {}], [Vector3(11, 0, 40), 0.1, "car_white", "car_c", {"scrap": 2, "cloth": 3}],
		[Vector3(5, 0, 62), -0.2, "car_blue", "", {}], [Vector3(80, 0, 20), 1.6, "car_white", "", {}],
		[Vector3(86, 0, 15.5), 1.4, "car_red", "", {}]]
	for c in cars:
		PropFactory.car_wreck(parent, c[0], c[1], c[2])
		_occupy(Rect2(c[0].x - 3, c[0].z - 3, 6, 6))
		_map_dot(c[0], 1.5, "#8a2d22")
		if c[3] != "":
			var p: Vector3 = c[0] + Vector3(2.2, 0.1, 0).rotated(Vector3.UP, c[1])
			PropFactory.pickup(parent, p, c[4], true, 300.0, c[3])
	for x in [-30.0, -8.0, 26.0, 48.0, 72.0]:
		lamps.append(PropFactory.street_lamp(parent, Vector3(x, 0, MAIN_ROAD_Z - 5.2)))


func _safe_base(parent: Node3D) -> void:
	var r := BASE_RECT
	_occupy(r.grow(1.5))
	_map_rect(r, "#8a6d4f")
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y
	var z1 := r.end.y
	var g := 3.5  # meia largura dos portões
	PropFactory.palisade(parent, Vector3(x0, 0, z1), Vector3(NS_ROAD_X - g, 0, z1))
	PropFactory.palisade(parent, Vector3(NS_ROAD_X + g, 0, z1), Vector3(x1, 0, z1))
	PropFactory.palisade(parent, Vector3(x0, 0, z0), Vector3(NS_ROAD_X - g, 0, z0))
	PropFactory.palisade(parent, Vector3(NS_ROAD_X + g, 0, z0), Vector3(x1, 0, z0))
	PropFactory.palisade(parent, Vector3(x0, 0, z0), Vector3(x0, 0, z1))
	PropFactory.palisade(parent, Vector3(x1, 0, z0), Vector3(x1, 0, z1))
	# casa segura (acessível, telhado verde) com a porta para o pátio (sul)
	var hp := Vector3(-3, 0, -19)
	PropFactory.house(parent, hp, 0.0, 9.0, 7.0, 3.0, "wood", "roof_green", true)
	safehouse_rect = Rect2(hp.x - 4.5, hp.z - 3.5, 9.0, 7.0)
	_map_rect(safehouse_rect, "#376343")
	PropFactory.pickup(parent, hp + Vector3(-2.5, 0.35, -1.5), {"medkit": 1, "ammo_pistol": 12}, true, 0.0, "base_crate")
	PropFactory.tent(parent, Vector3(18, 0, -19), 0.3)
	PropFactory.tent(parent, Vector3(21, 0, -9), -0.2)
	PropFactory.tent(parent, Vector3(-6, 0, -4), 1.5)
	for p in [Vector3(14, 0, -2), Vector3(15, 0, -3.2), Vector3(-9, 0, -12)]:
		PropFactory.crate(parent, p, 0.9, p.x * 0.37)
	PropFactory.barrel(parent, Vector3(16.5, 0, -1.5))
	PropFactory.pickup(parent, Vector3(13, 0.1, -12), {"food_can": 2, "water_bottle": 2}, true, 180.0, "base_food")
	ladder_area = PropFactory.watchtower(parent, Vector3(24, 0, -24))
	# fogueira
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.6, 0.25)
	fire.light_energy = 1.6
	fire.omni_range = 8.0
	parent.add_child(fire)
	fire.position = Vector3(4, 0.6, -12)
	PropFactory.rock(parent, Vector3(4, 0, -12), 0.4)
	# gerador = núcleo da Base Segura
	base = Base.new()
	base.base_id = "safe_base"
	parent.add_child(base)
	base.position = Vector3(NS_ROAD_X + 5, 0, -6)
	for x in [NS_ROAD_X - g - 0.6, NS_ROAD_X + g + 0.6]:
		lamps.append(PropFactory.street_lamp(parent, Vector3(x, 0, z1 + 1.2)))


func _farms(parent: Node3D) -> void:
	# Fazenda oeste
	PropFactory.barn(parent, Vector3(-58, 0, -70), 0.0)
	PropFactory.house(parent, Vector3(-40, 0, -64), -PI / 2, 8.0, 7.0, 3.0, "wood_white", "roof_gray")
	PropFactory.water_tower(parent, Vector3(-46, 0, -78))
	_occupy(Rect2(-66, -80, 34, 24))
	_map_rect(Rect2(-63.5, -77, 11, 14), "#8a2f25")
	_map_rect(Rect2(-44, -68, 8, 8), "#c4bfb1")
	PropFactory.pickup(parent, Vector3(-58, 0.1, -66), {"gunpowder": 3, "scrap": 2}, true, 400.0, "barn_west")
	for p in [Vector3(-52, 0, -58), Vector3(-50, 0, -60), Vector3(-66, 0, -58)]:
		PropFactory.hay_bale(parent, p, p.x * 1.7 + p.z)
	_field(parent, Rect2(-80, -60, 18, 22))
	# Fazenda leste
	PropFactory.barn(parent, Vector3(60, 0, -70), 0.0)
	PropFactory.house(parent, Vector3(44, 0, -62), PI / 2, 8.0, 7.0, 3.0, "wood_white", "roof_red")
	PropFactory.silo(parent, Vector3(70, 0, -66))
	_occupy(Rect2(38, -80, 38, 24))
	_map_rect(Rect2(54.5, -77, 11, 14), "#8a2f25")
	PropFactory.pickup(parent, Vector3(60, 0.1, -66), {"food_can": 2, "water_bottle": 1, "chemicals": 2}, true, 400.0, "barn_east")
	for p in [Vector3(52, 0, -56), Vector3(50.5, 0, -57.5)]:
		PropFactory.hay_bale(parent, p, p.x * 1.7 + p.z)
	_field(parent, Rect2(64, -58, 18, 18))


func _field(parent: Node3D, r: Rect2) -> void:
	_occupy(r.grow(1.0))
	_map_rect(r, "#8a6d4f")
	var z := r.position.y + 1.0
	while z < r.end.y - 0.5:
		var x := r.position.x + 0.8
		while x < r.end.x - 0.5:
			if _rng.randf() < 0.8:
				vegetation.add("crop", Vector3(x + _rng.randf_range(-0.2, 0.2), 0, z), 1.3, 0.0, _rng.randf_range(0.85, 1.1))
			x += 1.2
		z += 2.4
	PropFactory.fence(parent, Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y))
	PropFactory.fence(parent, Vector3(r.position.x, 0, r.end.y), Vector3(r.end.x, 0, r.end.y))


func _suburbs(parent: Node3D) -> void:
	var walls := ["wood_white", "brick", "wood", "wood_white"]
	var roofs := ["roof_gray", "roof_red", "roof_green", "roof_red"]
	var i := 0
	for sx: float in [-55.0, 55.0]:
		for z: float in [38.0, 52.0, 66.0]:
			for side: int in [-1, 1]:
				var hx: float = sx + side * 10.0
				var pos := Vector3(hx, 0, z)
				var accessible: bool = sx < 0 and z == 52.0 and side == 1
				# porta virada para a rua do subúrbio
				PropFactory.house(parent, pos, -side * PI / 2, 8.0, 7.0, 3.0, walls[i % 4], roofs[(i + 1) % 4], accessible)
				_occupy(Rect2(hx - 5, z - 5, 10, 10))
				_map_rect(Rect2(hx - 3.5, z - 4, 7, 8), "#a5523a")
				if accessible:
					suburb_house_rect = Rect2(hx - 3.5, z - 4, 7, 8)
					PropFactory.pickup(parent, pos + Vector3(1.5, 0.35, -2.0), {"shotgun": 1, "ammo_shells": 12}, true, 0.0, "house_crate")
					PropFactory.pickup(parent, pos + Vector3(-1.0, 0.35, 1.5), {"bandage": 2}, false, 240.0, "house_bandage")
					PropFactory.pickup(parent, pos + Vector3(1.5, 0.35, 2.0), {"cloth": 2, "chemicals": 1}, false, 400.0, "house_cloth")
				# cerca do quintal
				PropFactory.fence(parent, Vector3(hx - side * 4.5, 0, z - 6), Vector3(hx + side * 4.5, 0, z - 6))
				i += 1
	# pátio de contêineres a leste do subúrbio leste
	container_area = PropFactory.container(parent, Vector3(80, 0, 34))
	PropFactory.container(parent, Vector3(80, 0, 40), 0.0, "metal")
	_occupy(Rect2(75, 30, 12, 14))
	_map_rect(Rect2(77, 32.8, 6, 8.4), "#8a4b2a")
	PropFactory.pickup(parent, Vector3(80, 2.65, 34), {"axe": 1}, false, 0.0, "container_axe")


func _lake_arena(parent: Node3D) -> void:
	for a in 7:
		var ang := a * TAU / 7.0
		PropFactory.rock(parent, boss_spawn + Vector3(cos(ang), 0, sin(ang)) * 9.0, 1.4)
	PropFactory.pickup(parent, boss_spawn + Vector3(-3, 0, 2), {"rifle": 1, "ammo_rifle": 16}, false, 0.0, "boss_rifle")
	_occupy(Rect2(boss_spawn.x - 10, boss_spawn.z - 10, 20, 20))
	_occupy(Rect2(LAKE.x - LAKE_R, LAKE.y - LAKE_R, LAKE_R * 2, LAKE_R * 2))


func _industrial(parent: Node3D) -> void:
	var c := Vector3(INDUSTRIAL.get_center().x, 0, INDUSTRIAL.get_center().y)
	PropFactory.house(parent, c + Vector3(-12, 0, 6), 0.0, 18.0, 11.0, 6.0, "brick", "roof_gray")
	PropFactory.cylinder(parent, 1.2, 18.0, c + Vector3(-20, 9, 2), "brick")
	PropFactory.container(parent, c + Vector3(14, 0, -4), 0.4)
	PropFactory.container(parent, c + Vector3(16, 0, 4), -0.2, "metal")
	for p in [Vector3(4, 0, -6), Vector3(5, 0, -4.8), Vector3(22, 0, 10)]:
		PropFactory.barrel(parent, c + p)
	PropFactory.pickup(parent, c + Vector3(2, 0.1, -2), {"ammo_rifle": 12, "ammo_shells": 12}, true, 0.0, "ind_ammo")
	PropFactory.pickup(parent, c + Vector3(6, 0.1, 4), {"medkit": 2, "chemicals": 3}, true, 0.0, "ind_med")
	PropFactory.pickup(parent, c + Vector3(-2, 0.1, 10), {"scrap": 8, "gunpowder": 4, "cloth": 4}, true, 600.0, "ind_materials")
	_occupy(INDUSTRIAL)
	_map_rect(Rect2(c.x - 21, c.z + 0.5, 18, 11), "#984433")
	locked_areas.append({"region": "industrial", "rect": INDUSTRIAL})


func _barricade(parent: Node3D, region_id: String, pos: Vector3, along_x: bool, approach: Vector3) -> Barricade:
	var b := Barricade.new()
	b.region_id = region_id
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8.4, 3.0, 0.6) if along_x else Vector3(0.6, 3.0, 8.4)
	cs.shape = bs
	cs.position.y = 1.5
	b.add_child(cs)
	for i in 3:
		var plank := PropFactory.box(b, Vector3(9.0, 0.35, 0.3) if along_x else Vector3(0.3, 0.35, 9.0), Vector3(0, 0.5 + i * 0.9, 0), "barricade", 0.0, false)
		if along_x:
			plank.rotation.z = 0.12 * (1 if i % 2 else -1)
		else:
			plank.rotation.x = 0.12 * (1 if i % 2 else -1)
	parent.add_child(b)
	b.position = pos
	InteractProxy.attach(b, 2.5, approach + Vector3(0, 1, 0))
	return b


func _bridges_and_barricades(parent: Node3D) -> void:
	PropFactory.bridge(parent, Vector3(-RIVER_W - 9, 0, MAIN_ROAD_Z), Vector3(-RIVER_W + 9, 0, MAIN_ROAD_Z))
	PropFactory.bridge(parent, Vector3(CHANNEL_E - 9, 0, MAIN_ROAD_Z), Vector3(CHANNEL_E + 9, 0, MAIN_ROAD_Z))
	PropFactory.bridge(parent, Vector3(NS_ROAD_X, 0, RIVER_S - 9), Vector3(NS_ROAD_X, 0, RIVER_S + 9))
	barricade = _barricade(parent, "industrial", Vector3(NS_ROAD_X, 0, RIVER_S + 8.5), true, Vector3(0, 0, -1.6))
	_barricade(parent, "quarantine", Vector3(-RIVER_W - 8.5, 0, MAIN_ROAD_Z), false, Vector3(1.6, 0, 0))
	_barricade(parent, "city", Vector3(CHANNEL_E + 8.5, 0, MAIN_ROAD_Z), false, Vector3(-1.6, 0, 0))
	_map_dot(Vector3(NS_ROAD_X, 0, RIVER_S), 3.0, "#9b7149")
	_map_dot(Vector3(-RIVER_W, 0, MAIN_ROAD_Z), 3.0, "#9b7149")
	_map_dot(Vector3(CHANNEL_E, 0, MAIN_ROAD_Z), 3.0, "#9b7149")


## Muros invisíveis: margens distantes dos rios (impede contornar as barricadas
## nadando) e limite norte da floresta.
func _bounds(parent: Node3D) -> void:
	var walls := [
		[Vector3(-RIVER_W - 8.0, 3, -20), Vector3(1, 8, 260)],
		[Vector3(CHANNEL_E + 8.0, 3, -20), Vector3(1, 8, 260)],
		[Vector3(-35, 3, RIVER_S + 8.0), Vector3(130, 8, 1)],
		[Vector3(70, 3, RIVER_S + 8.0), Vector3(116, 8, 1)],
		[Vector3(0, 3, -122), Vector3(240, 10, 1)],
		[Vector3(INDUSTRIAL.position.x, 3, INDUSTRIAL.get_center().y), Vector3(1, 8, INDUSTRIAL.size.y + 4)],
		[Vector3(INDUSTRIAL.end.x, 3, INDUSTRIAL.get_center().y), Vector3(1, 8, INDUSTRIAL.size.y + 4)],
		[Vector3(INDUSTRIAL.get_center().x, 3, INDUSTRIAL.end.y), Vector3(INDUSTRIAL.size.x, 8, 1)],
	]
	for w in walls:
		var b := PropFactory.box(parent, w[1], w[0], "rock")
		b.get_child(1).visible = false


func _free(p: Vector3, margin := 0.0) -> bool:
	var q := Vector2(p.x, p.z)
	if not BOUNDS.has_point(q) or TEST_MEADOW.has_point(q):
		return false
	if height_at(p.x, p.z) < -0.4 or _river_dist(p.x, p.z) < 12.5 + margin:
		return false
	if INDUSTRIAL.grow(2.0).has_point(q):
		return false
	for r in _occupied:
		if r.grow(margin).has_point(q):
			return false
	return q.distance_to(Vector2(player_spawn.x, player_spawn.z)) > 5.0


## Objetos de cenário (0.8.0): postes com fios, placas, cones e barreiras nas
## estradas; caixas de correio, lixo e caçambas no subúrbio; trator, poço,
## carrinho de mão e paletes nas fazendas; bancos e sacos de areia na base;
## restos de fogueira, pneus e papéis espalhados. Gerador próprio (seed fixa).
func _scatter_props(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 515
	# postes e fios ao longo das estradas
	for line in [[Vector3(-92, 0, MAIN_ROAD_Z - 6.5), Vector3(18, 0, 0), 11], [Vector3(NS_ROAD_X + 6.5, 0, 26), Vector3(0, 0, 16), 4]]:
		var prev: Variant = null
		for i in int(line[2]):
			var p: Vector3 = line[0] + line[1] * i
			if not _free(p, 0.3):
				prev = null
				continue
			p.y = height_at(p.x, p.z)
			var top := PropFactory.power_pole(parent, p, 0.0 if (line[1] as Vector3).x > 0.0 else PI / 2)
			if prev is Vector3 and (prev as Vector3).distance_to(top) < 26.0:
				PropFactory.wire(parent, prev, top)
			prev = top
	# placas e cones
	for c in [[Vector3(NS_ROAD_X - 5.5, 0, MAIN_ROAD_Z + 5.5), true], [Vector3(NS_ROAD_X + 5.5, 0, MAIN_ROAD_Z - 5.5), true],
			[Vector3(-RIVER_W + 17, 0, MAIN_ROAD_Z + 5.0), false], [Vector3(CHANNEL_E - 17, 0, MAIN_ROAD_Z + 5.0), false],
			[Vector3(NS_ROAD_X - 5.0, 0, RIVER_S - 16), false], [Vector3(-55 + 4.0, 0, MAIN_ROAD_Z + 7), false], [Vector3(55 - 4.0, 0, MAIN_ROAD_Z + 7), false]]:
		PropFactory.road_sign(parent, c[0], rng.randf_range(-0.3, 0.3), c[1])
	for i in 18:
		var x := rng.randf_range(-85, 90)
		var p := Vector3(x, 0, MAIN_ROAD_Z + rng.randf_range(-3.5, 3.5))
		if _free(p, 0.0) or absf(p.z - MAIN_ROAD_Z) < 4.0:
			PropFactory.traffic_cone(parent, p)
	for b in [[Vector3(-RIVER_W + 20, 0, MAIN_ROAD_Z - 2.5), 0.2], [Vector3(CHANNEL_E - 20, 0, MAIN_ROAD_Z + 2.5), -0.2], [Vector3(NS_ROAD_X + 2.5, 0, RIVER_S - 19), 1.4]]:
		PropFactory.road_barrier(parent, b[0], b[1])
	# subúrbio: caixa de correio, lixo e caçamba por casa
	var k := 0
	for h in PropFactory.houses:
		var root: Node3D = h.root
		var t := root.transform
		var d: float = h.d
		var w: float = h.w
		if absf(root.position.z - 52.0) > 26.0:
			continue
		PropFactory.mailbox(parent, t * Vector3(2.6, 0, d / 2 + 3.4), root.rotation.y)
		PropFactory.trash_bags(parent, t * Vector3(-w / 2 - 0.9, 0, d / 2 - 0.8))
		if k % 3 == 0:
			PropFactory.dumpster(parent, t * Vector3(w / 2 + 1.9, 0, -0.5), root.rotation.y + PI / 2)
		if k % 2 == 1:
			PropFactory.papers(parent, t * Vector3(0.5, 0, d / 2 + 4.5))
		k += 1
	# fazendas
	for f in [Vector3(-58, 0, -60), Vector3(60, 0, -60)]:
		for item in [["tractor", Vector3(9, 0, -14)], ["well", Vector3(-10, 0, 4)], ["wheelbarrow", Vector3(5, 0, 5)], ["pallets", Vector3(-8, 0, -4)], ["pallets", Vector3(8, 0, 2)]]:
			var p: Vector3 = f + (item[1] as Vector3) * Vector3(-1 if f.x > 0 else 1, 1, 1)
			if not _free(p, 1.5):
				continue
			p.y = height_at(p.x, p.z)
			match item[0]:
				"tractor": PropFactory.tractor(parent, p, rng.randf() * TAU)
				"well": PropFactory.well(parent, p)
				"wheelbarrow": PropFactory.wheelbarrow(parent, p, rng.randf() * TAU)
				_: PropFactory.pallets(parent, p, rng.randf() * TAU, rng.randi_range(2, 4))
			_occupy(Rect2(p.x - 2, p.z - 2, 4, 4))
	# base: sacos de areia no portão sul e bancos perto da fogueira
	PropFactory.sandbags(parent, Vector3(BASE_RECT.position.x + 14.0, 0, BASE_RECT.end.y + 2.6))
	PropFactory.sandbags(parent, Vector3(BASE_RECT.end.x - 14.0, 0, BASE_RECT.end.y + 2.6))
	PropFactory.bench(parent, Vector3(5, 0, -6), 0.0)
	PropFactory.bench(parent, Vector3(11, 0, -6), 0.0)
	# espalhados pelo mapa
	var spots := {"campfire": 8, "tires": 10, "papers": 18, "trash": 10, "pallets": 6}
	for kind in spots:
		var placed := 0
		var tries := 0
		while placed < int(spots[kind]) and tries < 400:
			tries += 1
			var p := Vector3(rng.randf_range(-90, 95), 0, rng.randf_range(-80, 92))
			if not _free(p, 1.0):
				continue
			p.y = height_at(p.x, p.z)
			match kind:
				"campfire": PropFactory.campfire_remains(parent, p)
				"tires": PropFactory.tire_pile(parent, p)
				"papers": PropFactory.papers(parent, p)
				"trash": PropFactory.trash_bags(parent, p)
				_: PropFactory.pallets(parent, p, rng.randf() * TAU, rng.randi_range(1, 3))
			placed += 1


## Caixas de saque espalhadas (data/loot.json, "count" por tipo). Usa um
## gerador próprio: não altera o resto do layout (nem o navmesh pré-calculado).
func _scatter_loot(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var n := 0
	for table_id in Config.loot.get("containers", {}):
		var t: Dictionary = Config.loot.containers[table_id]
		var placed := 0
		var tries := 0
		while placed < int(t.get("count", 0)) and tries < 2000:
			tries += 1
			var p := Vector3(rng.randf_range(BOUNDS.position.x + 8, BOUNDS.end.x - 8), 0, rng.randf_range(BOUNDS.position.y + 30, BOUNDS.end.y - 8))
			if not _free(p, 1.5) or Vector2(p.x, p.z).distance_to(LAKE) < LAKE_R + 2.0:
				continue
			var near := false
			for q in loot_spots:
				if Vector2(q.x, q.z).distance_to(Vector2(p.x, p.z)) < 12.0:
					near = true
					break
			if near:
				continue
			p.y = height_at(p.x, p.z)
			PropFactory.loot_crate(parent, p, table_id, "loot_%d" % n, rng.randf() * TAU)
			loot_spots.append(p)
			placed += 1
			n += 1


## Escolhe o início de um novo jogo: uma área fora das últimas START_HISTORY
## usadas e, dentro dela, um ponto a START_MIN_DIST m ou mais do início anterior.
## Não precisa da região montada (a abertura usa antes de carregar o mundo).
## Retorna {"area": String, "pos": Vector2 (x, z)}.
static func choose_start(history: Array, previous: Variant = null, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var recent := history.slice(maxi(0, history.size() - START_HISTORY))
	var areas: Array = []
	for a in START_AREAS:
		if not recent.has(a):
			areas.append(a)
	if areas.is_empty():
		areas = START_AREAS.keys()
	areas.shuffle()
	for a in areas:
		var spots: Array = START_AREAS[a].duplicate()
		spots.shuffle()
		for sp in spots:
			if not (previous is Vector2) or (sp as Vector2).distance_to(previous) >= START_MIN_DIST:
				return {"area": a, "pos": sp}
	# nenhuma área nova tem ponto longe o bastante: área nova mesmo assim, no ponto mais longe
	var best: Dictionary = {}
	for a in areas:
		for sp in START_AREAS[a]:
			var d: float = 0.0 if not (previous is Vector2) else (sp as Vector2).distance_to(previous)
			if best.is_empty() or d > best.d:
				best = {"area": a, "pos": sp, "d": d}
	return {"area": best.area, "pos": best.pos}


## Sorteia o objetivo final: longe do início e diferente do jogo anterior.
static func choose_objective(start: Vector2, previous_id := "", rng: RandomNumberGenerator = null) -> String:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var far: Array = []
	var any: Array = []
	for id in OBJECTIVES:
		if id == previous_id:
			continue
		any.append(id)
		if (OBJECTIVES[id] as Vector2).distance_to(start) >= OBJECTIVE_MIN_DIST:
			far.append(id)
	var pool := far if not far.is_empty() else any
	return pool[rng.randi_range(0, pool.size() - 1)]


## Área de um ponto de início (ou "").
static func area_of(p: Vector2) -> String:
	for a in START_AREAS:
		for sp in START_AREAS[a]:
			if (sp as Vector2).distance_to(p) < 1.0:
				return a
	return ""


func _scatter_vegetation() -> void:
	# floresta de pinheiros ao norte (densa)
	var z := -121.0
	while z < -84.0:
		var x := -RIVER_W + 10.0
		while x < CHANNEL_E - 10.0:
			var p := Vector3(x + _rng.randf_range(-2.0, 2.0), 0, z + _rng.randf_range(-2.0, 2.0))
			if _free(p, 1.0) and Vector2(p.x, p.z).distance_to(LAKE) > LAKE_R + 3.0:
				p.y = height_at(p.x, p.z)
				vegetation.add("pine_snow" if z < -112.0 and _rng.randf() < 0.4 else ("pine_a" if _rng.randf() < 0.6 else "pine_b"), p, _rng.randf_range(6.0, 8.5), 0.35)
				_map_dot(p, 1.6, "#1f4229")
			x += _rng.randf_range(4.5, 7.0)
		z += _rng.randf_range(4.5, 6.5)
	# margens dos rios: pinheiros e árvores secas
	for i in 160:
		var t := _rng.randf()
		var p: Vector3
		match i % 3:
			0: p = Vector3(-RIVER_W + 14.0 + _rng.randf_range(0, 6), 0, lerpf(-80, 90, t))
			1: p = Vector3(lerpf(-90, 95, t), 0, RIVER_S - 14.0 - _rng.randf_range(0, 6))
			_: p = Vector3(CHANNEL_E - 14.0 - _rng.randf_range(0, 6), 0, lerpf(-80, 90, t))
		if _free(p, 1.0):
			var sprite: String = "tree_dead" if p.z > 70 and _rng.randf() < 0.5 else (["pine_a", "tree_round", "tree_birch", "pine_b"][_rng.randi() % 4])
			vegetation.add(sprite, p, _rng.randf_range(5.5, 7.5), 0.3)
			_map_dot(p, 1.4, "#2f5a2a")
	# árvores espalhadas pela planície
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 3000:
		tries += 1
		var p := Vector3(_rng.randf_range(-90, 95), 0, _rng.randf_range(-82, 90))
		if not _free(p, 2.0):
			continue
		var roll := _rng.randf()
		var sprite := "tree_round" if roll < 0.35 else ("tree_oak" if roll < 0.6 else ("tree_birch" if roll < 0.75 else ("tree_autumn" if roll < 0.87 else "pine_b")))
		var th := _rng.randf_range(7.0, 9.0) if sprite == "tree_oak" else _rng.randf_range(5.0, 7.0)
		vegetation.add(sprite, p, th, 0.3 if sprite != "tree_oak" else 0.4)
		_map_dot(p, 1.5, "#2f5a2a")
		placed += 1
	# arbustos e rochas
	for i in 140:
		var p := Vector3(_rng.randf_range(-90, 95), 0, _rng.randf_range(-118, 90))
		if _free(p, 0.5):
			p.y = height_at(p.x, p.z)
			var roll := _rng.randf()
			if roll < 0.55:
				vegetation.add("bush", p, _rng.randf_range(0.9, 1.4))
			elif roll < 0.7:
				vegetation.add("bush_berry", p, _rng.randf_range(0.8, 1.2))
			elif roll < 0.82:
				vegetation.add("fern", p, _rng.randf_range(0.6, 0.9))
			else:
				PropFactory.rock(terrain, p, _rng.randf_range(0.5, 1.1))
	# detalhes do chão: pedras, tocos, troncos caídos, samambaias e canteiros de flores
	var decor: int = {"low": 140, "medium": 220, "high": 320}.get(Settings.quality(), 220)
	for i in decor:
		var p := Vector3(_rng.randf_range(-92, 96), 0, _rng.randf_range(-118, 92))
		if not _free(p, 0.5):
			continue
		p.y = height_at(p.x, p.z)
		var roll := _rng.randf()
		if roll < 0.25:
			vegetation.add("rock_a" if _rng.randf() < 0.5 else "rock_b", p, _rng.randf_range(0.45, 0.8))
		elif roll < 0.38:
			vegetation.add("stump", p, _rng.randf_range(0.45, 0.6))
		elif roll < 0.48:
			vegetation.add("log", p, _rng.randf_range(0.4, 0.5))
		elif roll < 0.68 or p.z < -78.0:
			vegetation.add("fern", p, _rng.randf_range(0.55, 0.85))
		else:
			vegetation.add("flowers_purple" if _rng.randf() < 0.5 else "tuft_flowers", p, _rng.randf_range(0.4, 0.6))
	# tufos de grama (densidade por qualidade)
	var tufts: int = {"low": 700, "medium": 1500, "high": 2600}.get(Settings.quality(), 1500)
	for i in tufts:
		var p := Vector3(_rng.randf_range(-92, 96), 0, _rng.randf_range(-118, 92))
		if _free(p, -0.5):
			p.y = height_at(p.x, p.z)
			vegetation.add(["tuft_a", "tuft_b", "tuft_a", "tuft_flowers", "tuft_b", "flowers_purple"][i % 6], p, _rng.randf_range(0.35, 0.55))


## Cenário distante (fora da área jogável): montanhas geladas ao norte, cânion a
## oeste e a silhueta da Cidade Arruinada a leste, como no mapa do mundo.
func _backdrop(parent: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 14:
		var x := -260.0 + i * 40.0 + r.randf_range(-10, 10)
		var h := r.randf_range(45, 85)
		var p := Vector3(x, -2, -230 - r.randf_range(0, 60))
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = h * 0.9
		cone.height = h
		cone.radial_segments = 6
		PropFactory.mesh(parent, cone, p + Vector3(0, h / 2, 0), "mountain")
		var cap := CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = h * 0.32
		cap.height = h * 0.36
		cap.radial_segments = 6
		PropFactory.mesh(parent, cap, p + Vector3(0, h * 0.82, 0), "snow")
	for i in 12:
		var bw := r.randf_range(10, 22)
		var bh := r.randf_range(18, 60)
		PropFactory.box(parent, Vector3(bw, bh, bw), Vector3(190 + r.randf_range(0, 70), bh / 2 - 1, -70 + i * 14 + r.randf_range(-4, 4)), "concrete", r.randf(), false)
	for i in 8:
		var h := r.randf_range(14, 30)
		PropFactory.box(parent, Vector3(30, h, 26), Vector3(-200 - r.randf_range(0, 40), h / 2 - 2, -60 + i * 26), "sand", r.randf(), false)


func _poi(parent: Node3D, id: String, pos: Vector3, radius: float) -> void:
	var p := PointOfInterest.new()
	p.poi_id = id
	p.radius = radius
	parent.add_child(p)
	p.position = pos
	pois[id] = pos
