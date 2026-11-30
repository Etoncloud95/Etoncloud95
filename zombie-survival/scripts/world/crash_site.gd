## Local do acidente onde o jogo começa: carro de evacuação capotado, destroços,
## fogo com fumaça e uma mochila com suprimentos. Muda de lugar a cada novo jogo
## (RegionDemo.start_spots); a posição fica salva no mundo (WorldState.start).
class_name CrashSite
extends Node3D

var light: OmniLight3D
var _t := 0.0


static func build(parent: Node, pos: Vector3, rot_y: float) -> CrashSite:
	var c := CrashSite.new()
	c.name = "CrashSite"
	parent.add_child(c)
	c.position = pos
	c.rotation.y = rot_y
	c._make()
	return c


func _make() -> void:
	# carro capotado (de lado), com colisão
	var car := PropFactory.car_wreck(self, Vector3(0, 0.95, 0), 0.0, "car_white")
	car.rotation = Vector3(0.0, 0.0, deg_to_rad(96))
	# destroços espalhados (sem colisão, não atrapalham)
	var debris := [[Vector3(2.6, 0.08, 1.2), Vector3(0.9, 0.12, 0.6), "metal", 0.4],
		[Vector3(-2.2, 0.06, -1.6), Vector3(1.4, 0.1, 0.5), "rust", 1.1],
		[Vector3(1.4, 0.05, -2.8), Vector3(0.5, 0.1, 0.5), "glass", 0.2],
		[Vector3(-1.0, 0.18, 3.0), Vector3(0.7, 0.36, 0.5), "cloth_bag", 0.8],
		[Vector3(3.4, 0.04, -1.0), Vector3(0.36, 0.08, 1.2), "tire", 1.4]]
	for d in debris:
		PropFactory.box(self, d[1], d[0], d[2], d[3], false)
	# marcas de arrasto no chão
	PropFactory.box(self, Vector3(0.5, 0.02, 9.0), Vector3(-0.7, 0.02, -6.5), "dirt", 0.05, false)
	PropFactory.box(self, Vector3(0.5, 0.02, 9.0), Vector3(0.9, 0.02, -6.5), "dirt", -0.04, false)
	# mochila com suprimentos (salva como os outros itens do mapa)
	var bag := PropFactory.pickup(self, Vector3(-1.8, 0.2, 2.2), {"bandage": 1, "water_bottle": 1, "food_can": 1}, false, 0.0, "crash_bag")
	bag.prompt_key = "PROMPT_SEARCH"
	# fogo: luz tremulando + fumaça (poucas partículas, barato no celular)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.omni_range = 7.0
	light.light_energy = 1.6
	light.position = Vector3(0.6, 1.2, 1.6)
	light.shadow_enabled = false
	add_child(light)
	var smoke := CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 3.0
	smoke.position = Vector3(0.6, 1.4, 1.6)
	smoke.direction = Vector3(0.2, 1, 0)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.4
	smoke.gravity = Vector3(0.3, 0.4, 0)
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.3, 0.3, 0.35)
	m.albedo_texture = _soft_dot()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	smoke.mesh = q
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.8))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	smoke.color_ramp = fade
	add_child(smoke)
	var fire := CPUParticles3D.new()
	fire.amount = 10
	fire.lifetime = 0.7
	fire.position = Vector3(0.6, 1.0, 1.6)
	fire.direction = Vector3.UP
	fire.spread = 20.0
	fire.initial_velocity_min = 0.6
	fire.initial_velocity_max = 1.2
	fire.gravity = Vector3.ZERO
	var fq := QuadMesh.new()
	fq.size = Vector2(0.4, 0.5)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.6, 0.15)
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_texture = _soft_dot()
	fq.material = fm
	fire.mesh = fq
	var ff := Gradient.new()
	ff.set_color(0, Color(1, 0.9, 0.4, 1))
	ff.set_color(1, Color(0.8, 0.2, 0.05, 0))
	fire.color_ramp = ff
	add_child(fire)


## Textura redonda e suave para as partículas (sem isso viram quadrados).
static var _dot: GradientTexture2D
static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.width = 32
		_dot.height = 32
	return _dot


func _process(delta: float) -> void:
	_t += delta
	if light:
		light.light_energy = 1.4 + sin(_t * 13.0) * 0.25 + sin(_t * 7.3) * 0.2
