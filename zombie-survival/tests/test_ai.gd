## Integração: máquina de estados dos zumbis, percepção, ataque, especiais, spawn, pool e LOD.
extends TestSuite

const OPEN := Vector3(-72, 0.2, 18)  # RegionDemo.TEST_MEADOW


func before_each() -> void:
	await make_world()


func after_each() -> void:
	await free_world()


func test_sees_and_chases_player() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -10), true)
	face(z, p.global_position)
	await wait_seconds(0.5)
	check_eq(z.state_name(), "CHASE", "persegue ao ver o jogador")
	var d0 := z.global_position.distance_to(p.global_position)
	await wait_seconds(1.5)
	check(z.global_position.distance_to(p.global_position) < d0 - 2.0, "aproximou-se do jogador")


func test_vision_cone_and_line_of_sight() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -10), true)
	z.set_physics_process(false)  # parado: testa só a percepção
	face(z, z.global_position + Vector3(0, 0, -5))  # de costas
	await wait_physics(2)
	check(not z.can_see(p), "não vê pelas costas")
	face(z, p.global_position)
	check(z.can_see(p), "vê de frente")
	var wall := PropFactory.box(world, Vector3(4, 4, 0.4), OPEN + Vector3(0, 2, -5), "concrete")
	await wait_physics(2)
	check(not z.can_see(p), "parede bloqueia a visão")
	wall.queue_free()
	place(p, OPEN + Vector3(0, 0, 10))  # 20 m: além do alcance de visão (15 m)
	await wait_physics(2)
	check(not z.can_see(p), "fora do alcance de visão")
	place(p, OPEN + Vector3(0, 0, -11.5))
	face(z, z.global_position + Vector3(0, 0, -5))
	await wait_physics(2)
	check(z.can_see(p), "percebe quem está muito perto, mesmo pelas costas")


func test_hears_noise_and_investigates() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(25, 0, 0), true)
	face(z, z.global_position + Vector3(10, 0, 0))
	await wait_physics(3)
	Events.noise(OPEN + Vector3(10, 0, 0), 20.0, null)
	await wait_physics(2)
	check_eq(z.state_name(), "INVESTIGATE", "investiga o ruído")
	Events.noise(OPEN + Vector3(-30, 0, 0), 5.0, null)
	await wait_physics(2)
	check_eq(z.state_name(), "INVESTIGATE", "ignora ruído fora do alcance de audição")


func test_attacks_player_in_range() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -1.6), true)
	face(z, p.global_position)
	await wait_seconds(1.5)
	check(p.health.current < p.health.max_health, "jogador recebeu dano (%.0f)" % p.health.current)
	check_eq(p.health.max_health - p.health.current, float(Config.enemy("walker").damage) * roundf((p.health.max_health - p.health.current) / float(Config.enemy("walker").damage)), "dano em múltiplos do dano configurado")


func test_loses_sight_then_searches_then_patrols() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -8), true)
	face(z, p.global_position)
	await wait_seconds(0.4)
	check_eq(z.state_name(), "CHASE", "começou a perseguir")
	# jogador some (vai para longe, fora do alcance de visão)
	place(p, Vector3(8, 0.2, 60))
	var states := {}
	for i in int((Config.enemy("walker").lose_sight_time + 25.0) * 60):
		await get_tree().physics_frame
		states[z.state_name()] = true
		if z.state_name() == "PATROL" and states.has("SEARCH"):
			break
	check(states.has("SEARCH"), "entrou em busca ao perder de vista")
	check_eq(z.state_name(), "PATROL", "voltou a patrulhar")


func test_patrol_moves_around_home() -> void:
	var z := world.spawner.spawn("walker", OPEN + Vector3(10, 0, 0), true)
	place(world.player, Vector3(8, 0.2, 70))
	var start := z.global_position
	var max_d := 0.0
	for i in 60 * 8:
		await get_tree().physics_frame
		max_d = maxf(max_d, z.global_position.distance_to(start))
	check(max_d > 1.5, "patrulha se desloca (%.1f m)" % max_d)
	check(z.global_position.distance_to(z.home) <= z.patrol_radius + 2.0, "permanece perto de casa")


func test_navigation_goes_around_obstacle() -> void:
	# zumbi atrás da casa do subúrbio (e da cerca), jogador na frente: precisa contornar
	var p := world.player
	var r: Rect2 = world.region.suburb_house_rect
	place(p, Vector3(r.get_center().x, 0.2, r.end.y + 4.0))
	var z := world.spawner.spawn("runner", Vector3(r.get_center().x, 0.2, r.position.y - 6.0), true)
	z._last_seen_pos = p.global_position
	z._go_to(p.global_position)
	z._set_state(Zombie.State.CHASE)
	z._since_seen = -999.0  # não desiste durante o teste
	var reached := false
	for i in 60 * 14:
		await get_tree().physics_frame
		z._since_seen = -999.0
		if z.global_position.distance_to(p.global_position) < 3.0:
			reached = true
			break
	check(reached, "contornou a casa via navmesh (dist final %.1f)" % z.global_position.distance_to(p.global_position))


func test_screamer_attracts_other_zombies() -> void:
	var p := world.player
	place(p, OPEN)
	var s := world.spawner.spawn("screamer", OPEN + Vector3(0, 0, -12), true)
	face(s, p.global_position)
	var w := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -35), true)
	face(w, w.global_position + Vector3(0, 0, -5))
	await wait_seconds(0.6)
	check_eq(s.state_name(), "CHASE", "gritador viu o jogador")
	check(w.state_name() in ["INVESTIGATE", "CHASE"], "grito atraiu outro zumbi (%s)" % w.state_name())


func test_boss_charges() -> void:
	var p := world.player
	place(p, OPEN)
	var b := world.spawner.spawn("colossus", OPEN + Vector3(0, 0, -11), true)
	face(b, p.global_position)
	b._charge_cd = 0.0
	var charged := false
	for i in 120:
		await get_tree().physics_frame
		if b.state_name() == "CHARGE":
			charged = true
			break
	check(charged, "chefe faz investida")
	check_eq(b.health.max_health, float(Config.enemy("colossus").health), "vida do chefe configurada")


func test_damage_alerts_zombie() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -8), true)
	face(z, z.global_position + Vector3(0, 0, -5))
	await wait_physics(3)
	z.take_damage(5, p)
	await wait_physics(2)
	check_eq(z.state_name(), "CHASE", "ao ser atingido, persegue")


func test_dynamic_spawning_night_pool_and_lod() -> void:
	var p := world.player
	place(p, Vector3(0, 0.2, 26))
	var sm := world.spawner
	Config.balance.spawning.spawn_interval = 0.05
	sm.set_night(false)
	sm.enabled = true
	await wait_seconds(2.0)
	var day_count := sm.alive_count()
	check_eq(day_count, sm.target_population(), "população diurna atingida")
	sm.set_night(true)
	await wait_seconds(2.0)
	check_eq(sm.alive_count(), sm.target_population(), "população noturna maior (%d)" % sm.alive_count())
	check(sm.alive_count() > day_count, "noite tem mais zumbis")
	for z in sm.active:
		var d := z.global_position.distance_to(p.global_position)
		# margem: os primeiros já andaram até 2 s em direção ao jogador
		check(d >= Config.b("spawning.spawn_min_dist") - 6.0, "surgiu longe do jogador (%.1f)" % d)
	# pool: mata um e espera o corpo sumir
	sm.enabled = false
	Config.balance.spawning.corpse_time = 0.2
	var victim: Zombie = sm.active[0]
	victim.take_damage(9999, p)
	await wait_seconds(0.5)
	check_eq(sm.pooled_count(), 1, "corpo reciclado para o pool")
	var reused := sm.spawn("walker", Vector3(0, 0.2, 0))
	check(reused == victim, "spawn reaproveita objeto do pool")
	check(reused.is_alive() and reused.health.current == reused.health.max_health, "reaproveitado com vida cheia")
	# LOD: avalia logo após a atualização (zumbis se movem entre atualizações)
	await wait_seconds(0.6)
	sm._update_lod_and_despawn()
	for z in sm.active:
		var far: bool = z.global_position.distance_to(p.global_position) > float(Config.b("spawning.ai_far_dist"))
		check_eq(z.ai_tick, float(Config.b("spawning.ai_far_tick") if far else Config.b("spawning.ai_near_tick")), "tick de IA por distância")
	Config.reload()


func test_calm_start_and_varied_zombie_looks() -> void:
	var sm := world.spawner
	check(sm.calm_left > 0.0, "novo jogo começa calmo")
	sm.calm_left = 0.0
	var normal := sm.target_population()
	sm.calm_left = 60.0
	check(sm.target_population() < normal, "início calmo: menos zumbis (%d < %d)" % [sm.target_population(), normal])
	sm.calm_left = 0.0
	check_eq(sm.target_population(), normal, "depois volta ao normal")
	var looks := {}
	for i in 24:
		var z := sm.spawn("walker", OPEN + Vector3(i % 6 * 2.0, 0, -10 - i / 6 * 2.0), true)
		looks[z.sheet_id] = true
	check(looks.size() >= 4, "zumbis comuns com visuais diferentes (%s)" % [looks.keys()])
	for z in sm.active.duplicate():
		sm._recycle(z)


func test_performance_30_zombies_chasing() -> void:
	var p := world.player
	place(p, Vector3(0, 0.2, 26))
	for i in 30:
		var a := TAU * i / 30.0
		var z := world.spawner.spawn(["walker", "runner", "brute"][i % 3], p.global_position + Vector3(cos(a), 0, sin(a)) * 18.0, true)
		z._last_seen_pos = p.global_position
		z._set_state(Zombie.State.CHASE)
	await wait_physics(30)
	var t0 := Time.get_ticks_usec()
	var frames := 180
	await wait_physics(frames)
	var avg_ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	print("        [desempenho] 30 zumbis perseguindo: %.2f ms/quadro de física (CPU do servidor, sem GPU)" % avg_ms)
	check(avg_ms < 16.6, "lógica com 30 zumbis cabe em 60 FPS (%.2f ms)" % avg_ms)
