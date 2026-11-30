## Integração: movimento, câmera, energia, escalada, natação, interação, consumíveis, morte.
extends TestSuite

const OPEN := Vector3(-72, 0.2, 18)  # RegionDemo.TEST_MEADOW  # trecho aberto da estrada (sem obstáculos)


func before_each() -> void:
	await make_world()


func after_each() -> void:
	await free_world()


func _player() -> Player:
	return world.player


func test_moves_relative_to_camera() -> void:
	var p := _player()
	place(p, OPEN)
	world.camera_rig.yaw = PI / 2  # câmera olhando para -X
	world.camera_rig._manual_hold = 99.0  # congela o giro automático para medir
	await wait_physics(5)
	var start := p.global_position
	p.input_override = {"move": Vector2(0, -1)}  # joystick para frente
	await wait_seconds(1.0)
	var moved := p.global_position - start
	check(moved.x < -3.0, "andou para a frente da câmera (-X): %s" % moved)
	check(absf(moved.z) < 0.5, "sem desvio lateral: %s" % moved)
	check_near(Vector2(p.velocity.x, p.velocity.z).length(), Config.b("player.walk_speed"), 0.3, "velocidade de caminhada")


func test_360_movement_and_facing() -> void:
	var p := _player()
	place(p, OPEN)
	world.camera_rig._manual_hold = 99.0
	for v in [Vector2(1, 0), Vector2(-0.7, 0.7), Vector2(0, 1)]:
		p.input_override = {"move": v}
		await wait_seconds(0.6)
		var dir := Vector2(p.velocity.x, p.velocity.z).normalized()
		var want := Vector2(v.x, v.y).rotated(-world.camera_rig.yaw).normalized()
		check(dir.dot(want) > 0.95, "direção %s seguida (%s vs %s)" % [v, dir, want])
		var fwd := -p.global_transform.basis.z
		check(Vector2(fwd.x, fwd.z).dot(want) > 0.9, "personagem vira para a direção do movimento %s" % v)


func test_camera_auto_rotates_behind_player() -> void:
	var p := _player()
	place(p, OPEN)
	world.camera_rig.yaw = 0.0
	# vira para a direita e depois segue em frente: a câmera deve se realinhar atrás
	p.input_override = {"move": Vector2(1, 0)}
	await wait_seconds(0.6)
	p.input_override = {"move": Vector2(0, -1)}
	await wait_seconds(2.5)
	check(absf(angle_difference(world.camera_rig.yaw, 0.0)) > deg_to_rad(20.0), "câmera girou sozinha com o movimento")
	var cam := world.camera_rig.camera.global_position
	var behind := (cam - p.global_position)
	behind.y = 0.0
	var fwd := -p.global_transform.basis.z
	check(behind.normalized().dot(Vector3(fwd.x, 0, fwd.z).normalized()) < -0.7, "câmera atrás do personagem")
	check(cam.y > p.global_position.y + 1.0, "câmera acima do personagem")


func test_camera_does_not_pass_through_walls() -> void:
	var p := _player()
	var r: Rect2 = world.region.safehouse_rect
	# dentro da casa segura, de costas para a parede norte, olhando para o sul
	place(p, Vector3(r.get_center().x, 0.6, r.position.y + 1.3), PI)
	world.camera_rig.attach(p)
	world.camera_rig.yaw = PI
	world.camera_rig._manual_hold = 99.0
	await wait_physics(30)
	var cam := world.camera_rig.camera.global_position
	check(cam.z > r.position.y + 0.1, "câmera não atravessou a parede (z=%.2f, parede %.2f)" % [cam.z, r.position.y])
	var dist := cam.distance_to(p.global_position + Vector3.UP * Config.b("camera.height"))
	check(dist < float(Config.b("camera.distance")) - 1.0, "braço de câmera encurtou (%.2f)" % dist)


func test_run_uses_energy_and_regenerates() -> void:
	var p := _player()
	place(p, OPEN)
	p.input_override = {"move": Vector2(0, -1), "run": true}
	await wait_seconds(1.0)
	check_near(Vector2(p.velocity.x, p.velocity.z).length(), Config.b("player.run_speed"), 0.4, "velocidade de corrida")
	var spent := p.energy.current
	check(spent < 95.0, "corrida gasta energia (%.1f)" % spent)
	p.input_override = {"move": Vector2.ZERO}
	await wait_seconds(Config.b("player.energy_regen_delay") + 1.0)
	check(p.energy.current > spent, "energia recupera ao parar")
	# sem energia não corre
	p.energy.current = 0.0
	p.input_override = {"move": Vector2(0, -1), "run": true}
	await wait_seconds(0.5)
	check(Vector2(p.velocity.x, p.velocity.z).length() < Config.b("player.walk_speed") + 0.3, "sem energia volta a andar")


func test_climb_ladder_to_roof() -> void:
	var p := _player()
	var ladder := world.region.ladder_area
	var n := ladder.get_climb_normal()
	place(p, ladder.global_position + n * 0.7 + Vector3(0, 0.1, 0))
	world.camera_rig.yaw = atan2(n.x, n.z)  # câmera de frente para a parede
	world.camera_rig._manual_hold = 99.0
	p.input_override = {"move": Vector2(0, -1)}
	var climbed := false
	for i in 300:
		await get_tree().physics_frame
		if p.move_state == Player.MoveState.CLIMB:
			climbed = true
		if p.global_position.y > 3.3 and p.move_state == Player.MoveState.GROUND and p.is_on_floor():
			break
	check(climbed, "entrou no estado de escalada")
	check(p.global_position.y > 3.3, "chegou ao telhado (y=%.2f)" % p.global_position.y)
	check(p.move_state == Player.MoveState.GROUND, "terminou em pé no telhado")


func test_climb_container_wall() -> void:
	var p := _player()
	var area := world.region.container_area
	var n := area.get_climb_normal()
	place(p, area.global_position + n * 0.3 + Vector3(0, 0.1, 0))
	world.camera_rig.yaw = atan2(n.x, n.z)
	world.camera_rig._manual_hold = 99.0
	p.input_override = {"move": Vector2(0, -1)}
	var top := false
	for i in 300:
		await get_tree().physics_frame
		if p.global_position.y > 2.6 and not top:
			top = true
			p.input_override = {"move": Vector2.ZERO}  # chegou no alto: para (o contêiner é estreito)
		if top and p.is_on_floor():
			break
	check(p.global_position.y > 2.5, "subiu no contêiner (y=%.2f)" % p.global_position.y)


func test_swimming() -> void:
	var p := _player()
	var w := world.region.water
	place(p, Vector3(w.global_position.x, 0.5, w.global_position.z))
	p.input_override = {"move": Vector2.ZERO}
	await wait_seconds(2.0)
	check_eq(p.move_state, Player.MoveState.SWIM, "estado de natação")
	check_near(p.global_position.y, w.surface_y - Config.b("player.swim_chest_depth"), 0.3, "flutua na superfície")
	var e0 := p.energy.current
	p.input_override = {"move": Vector2(1, 0)}
	await wait_seconds(1.0)
	check(p.energy.current < e0, "nadar gasta energia")
	check_near(Vector2(p.velocity.x, p.velocity.z).length(), Config.b("player.swim_speed"), 0.4, "velocidade de nado")
	# sem energia, parado na água: afoga lentamente
	p.energy.current = 0.0
	p.input_override = {"move": Vector2.ZERO}
	var hp := p.health.current
	await wait_seconds(1.0)
	check(p.health.current < hp, "sem energia na água perde vida")


func test_exit_water_by_ramp() -> void:
	var p := _player()
	var c := world.region.water.global_position
	place(p, Vector3(c.x - 3, 0.5, c.z))
	await wait_seconds(1.0)
	world.camera_rig.yaw = PI / 2  # câmera olhando para -X (margem oeste, rasa)
	world.camera_rig._manual_hold = 99.0
	p.input_override = {"move": Vector2(0, -1)}
	for i in 600:
		await get_tree().physics_frame
		if p.global_position.y > -0.1 and p.move_state == Player.MoveState.GROUND:
			break
	check_eq(p.move_state, Player.MoveState.GROUND, "saiu da água pela rampa")
	check(p.global_position.y > -0.2, "voltou ao nível do chão (y=%.2f)" % p.global_position.y)


func test_dodge_is_invulnerable_and_costs_energy() -> void:
	var p := _player()
	place(p, OPEN)
	await wait_physics(3)
	p.input_override = {"move": Vector2(0, -1), "dodge_just": true}
	await wait_physics(2)
	p.input_override = {"move": Vector2(0, -1)}
	check(p.health.invulnerable, "invulnerável durante a esquiva")
	check(p.energy.current <= 100.0 - Config.b("player.dodge_energy") + 1.0, "esquiva gasta energia")
	check_eq(p.take_damage(50), 0.0, "sem dano durante esquiva")
	await wait_seconds(0.5)
	check(not p.health.invulnerable, "invulnerabilidade termina")


func test_interact_with_pickup() -> void:
	var p := _player()
	var crate: Pickup = null
	for n in get_tree().get_nodes_in_group("pickups"):
		if n.pickup_id == "house_crate":
			crate = n
	check(crate != null, "caixa da casa existe")
	place(p, crate.global_position + Vector3(1.0, 0.1, 0))
	await wait_physics(5)
	check(p.get_interaction_target() == crate, "caixa detectada para interação")
	p.input_override = {"interact_just": true}
	await wait_physics(1)
	p.input_override = {}
	check(p.inventory.has_weapon("shotgun"), "coletou a escopeta")
	check_eq(p.inventory.count("ammo_shells"), 50, "munição encontrada vem com 50")
	check(not crate.available, "caixa esvaziada (recurso limitado)")
	await wait_physics(2)
	check(p.get_interaction_target() != crate, "caixa vazia não é mais interagível")


func test_loot_crates_and_zombie_drops() -> void:
	var p := _player()
	var expected := 0
	for t in Config.loot.containers.values():
		expected += int(t.count)
	check_eq(world.region.loot_spots.size(), expected, "caixas de saque espalhadas")
	var crates := {}
	for n in get_tree().get_nodes_in_group("pickups"):
		if n.loot_table != "":
			crates[n.loot_table] = crates.get(n.loot_table, 0) + 1
	check(crates.get("supplies", 0) > 0 and crates.get("equipment", 0) > 0 and crates.get("medical", 0) > 0, "três tipos de caixa (%s)" % crates)
	# abrir uma caixa sorteia o conteúdo e a esvazia até reaparecer
	var crate: Pickup = null
	for n in get_tree().get_nodes_in_group("pickups"):
		if n.loot_table == "supplies":
			crate = n
			break
	var before := 0
	for id in p.inventory.items:
		before += p.inventory.count(id)
	crate.interact(p)
	var after := 0
	for id in p.inventory.items:
		after += p.inventory.count(id)
	check(after > before, "caixa deu itens (%d -> %d)" % [before, after])
	check(not crate.available and crate.respawn_time > 0.0, "caixa vazia reaparece depois")
	# sorteio não repete arma que o jogador já tem
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	p.inventory.add("knife")
	p.inventory.add("axe")
	p.inventory.add("shotgun")
	for i in 60:
		var got := LootTables.roll("equipment", p.inventory, rng)
		check(not got.has("knife") and not got.has("axe") and not got.has("pistol") and not got.has("shotgun"), "não sorteia arma repetida")
	# zumbis: chefe sempre deixa algo; comuns às vezes
	var drops := 0
	for i in 200:
		if not LootTables.zombie_drop(false, rng).is_empty():
			drops += 1
	check(drops > 30 and drops < 100, "zumbi comum deixa item ~30%% das vezes (%d/200)" % drops)
	check(not LootTables.zombie_drop(true, rng).is_empty(), "chefe sempre deixa item")
	# item deixado no chão some sozinho
	var n0 := get_tree().get_nodes_in_group("pickups").size()
	var drop := PropFactory.pickup(world, p.global_position + Vector3(3, 0, 0), {"scrap": 1}, false, 0.0, "")
	drop.lifetime = 0.2
	await wait_physics(20)
	check(not is_instance_valid(drop), "item deixado some depois do tempo")
	check(get_tree().get_nodes_in_group("pickups").size() <= n0, "sem itens acumulando")


func test_movement_speeds_free_dodge_and_start_ammo() -> void:
	var p := _player()
	var cfg: Dictionary = Config.balance.player
	check(float(cfg.walk_speed) >= 7.0, "andar = velocidade da antiga corrida (7 m/s)")
	check(float(cfg.run_speed) > float(cfg.walk_speed), "correr é mais rápido que andar")
	check(float(cfg.run_energy_per_sec) < 12.0, "correr gasta fôlego mais devagar que antes (12/s)")
	place(p, OPEN)
	p.input_override = {"move": Vector2(0, -1)}
	await wait_seconds(0.6)
	var walk_v := Vector2(p.velocity.x, p.velocity.z).length()
	p.input_override = {"move": Vector2(0, -1), "run": true}
	await wait_seconds(0.6)
	var run_v := Vector2(p.velocity.x, p.velocity.z).length()
	check(walk_v > 6.5 and run_v > walk_v + 2.0, "andar %.1f m/s, correr %.1f m/s" % [walk_v, run_v])
	p.input_override = {}
	await wait_physics(2)
	var en := p.energy.current
	check(p.try_dodge(Vector3.FORWARD), "esquivou")
	check_eq(p.energy.current, en, "esquiva não gasta fôlego")
	var inv := Inventory.new()
	inv.apply_loadout(Config.starting_loadout)
	check_eq(inv.count("ammo_pistol") + int(inv.magazines.get("pistol", 0)), 100, "começa com 100 balas")


func test_every_house_can_be_entered() -> void:
	var p := _player()
	var hs: Array = PropFactory.houses.filter(func(h): return is_instance_valid(h.root))
	check(hs.size() >= 8, "casas no mapa (%d)" % hs.size())
	var entered := 0
	for h in hs:
		var root: Node3D = h.root
		var fwd: Vector3 = root.global_transform.basis.z  # a porta fica no +Z local
		var outside: Vector3 = root.global_position + fwd * (h.d / 2.0 + 2.2) + Vector3(0, 0.3, 0)
		place(p, outside)
		var target := root.global_position
		p.rotation.y = atan2(fwd.x, fwd.z)
		world.camera_rig.yaw = p.rotation.y
		world.camera_rig._manual_hold = 99.0
		p.input_override = {"move": Vector2(0, -1)}
		for i in 90:
			await get_tree().physics_frame
			if p.global_position.distance_to(target) < h.d / 2.0 - 1.0:
				break
		p.input_override = {}
		if Vector2(p.global_position.x - target.x, p.global_position.z - target.z).length() < h.d / 2.0 - 0.8:
			entered += 1
		else:
			failures.append("%s: não entrou na casa em %s (parou em %s)" % [current, target.round(), p.global_position.round()])
	check_eq(entered, hs.size(), "entrou em todas as casas")


func test_respawning_resource() -> void:
	var p := _player()
	var bandage: Pickup = null
	for n in get_tree().get_nodes_in_group("pickups"):
		if n.pickup_id == "house_bandage":
			bandage = n
	bandage.respawn_time = 1.0
	bandage.interact(p)
	check(not bandage.available, "coletado")
	await wait_seconds(1.3)
	check(bandage.available, "recurso renovável reapareceu")


func test_consumables() -> void:
	var p := _player()
	p.health.apply_damage(40)
	var hp := p.health.current
	check(p.use_consumable("bandage"), "usou bandagem")
	check_eq(p.health.current, hp + Config.b("consumables.bandage.heal"), "bandagem cura")
	p.energy.consume(60)
	var en := p.energy.current
	check(p.use_consumable("water_bottle"), "bebeu água")
	check(p.energy.current > en, "água recupera energia")
	p.health.heal(999)
	p.energy.restore(999)
	check(not p.use_consumable("bandage"), "não usa com vida cheia")


func test_player_death() -> void:
	var p := _player()
	var died := [false]
	p.died.connect(func(): died[0] = true)
	p.take_damage(9999)
	await wait_physics(2)
	check(died[0], "sinal de morte")
	check_eq(p.move_state, Player.MoveState.DEAD, "estado morto")
	check_eq(p.visual.state, "death", "animação de morte")
