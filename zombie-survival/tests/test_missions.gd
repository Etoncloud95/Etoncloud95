## Etapa 6: missões de exploração, combate e horda; recompensas; desbloqueio de região.
extends TestSuite


func before_each() -> void:
	await make_world()


func after_each() -> void:
	await free_world()


func _activate_base() -> Base:
	var p := world.player
	p.inventory.add("scrap", 6)
	p.inventory.add("cloth", 2)
	var b: Base = world.region.base
	b.activate(p)
	return b


func test_mission_availability() -> void:
	var ms := world.missions
	check_eq(ms.state("explore_village"), "active", "exploração começa ativa")
	check_eq(ms.state("hunt_colossus"), "locked", "combate exige base")
	check_eq(ms.state("horde_station"), "locked", "horda exige base")
	_activate_base()
	await wait_physics(1)
	check_eq(ms.state("hunt_colossus"), "available", "combate liberado com base ativa")
	check_eq(ms.state("horde_station"), "available", "horda liberada com base ativa")


func test_exploration_mission_completes_with_rewards() -> void:
	var ms := world.missions
	var p := world.player
	var coins0 := Session.progression.coins
	for poi in Config.missions.explore_village.objectives.discover:
		place(p, world.region.pois[poi] + Vector3(0, 0.6, 0))
		await wait_physics(4)
	check_eq(ms.state("explore_village"), "completed", "exploração concluída")
	check(Session.progression.coins >= coins0 + int(Config.missions.explore_village.rewards.coins), "moedas recebidas")
	check(p.inventory.count("food_can") >= 1, "itens de recompensa recebidos")


func test_combat_mission_kill_boss_unlocks_region() -> void:
	var ms := world.missions
	_activate_base()
	await wait_physics(1)
	check(ms.start("hunt_colossus"), "missão iniciada")
	var boss: Zombie = world.ensure_boss()
	check(boss != null and boss.is_alive(), "chefe presente na arena")
	check(ms.objective_text("hunt_colossus").contains("0/1"), "objetivo exibido")
	boss.take_damage(99999, world.player)
	await wait_physics(1)
	check_eq(ms.state("hunt_colossus"), "active", "ainda falta abater zumbis")
	for i in 8:
		var z := world.spawner.spawn("walker", Vector3(-60, 0.2, -5 + i), true)
		z.take_damage(9999, world.player)
	await wait_physics(2)
	check_eq(ms.state("hunt_colossus"), "completed", "missão de combate concluída")
	check(Session.world_state.is_region_unlocked("industrial"), "região leste desbloqueada")
	await wait_physics(2)
	check(not is_instance_valid(world.region.barricade), "barricada aberta")


func test_horde_mission_full_flow() -> void:
	var ms := world.missions
	var b := _activate_base()
	await wait_physics(1)
	Config.missions.horde_station.prep_time = 2.0
	Config.missions.horde_station.wave_break = 1.0
	var warned := [0.0]
	var cb := func(s): warned[0] = s
	Events.horde_warning.connect(cb)
	check(ms.start("horde_station"), "horda iniciada")
	Events.horde_warning.disconnect(cb)
	check_eq(warned[0], 2.0, "aviso claro com o tempo de preparação")
	check_eq(String(ms.horde.phase), "prep", "fase de preparação")
	var p := world.player
	place(p, b.global_position + Vector3(0, 0.1, 3))
	p.health.invulnerable = true
	var waves_seen := {}
	var max_alive := 0
	for i in 60 * 180:  # mapa grande: zumbis contornam a paliçada até os portões
		await get_tree().physics_frame
		if ms.horde.is_empty():
			break
		if ms.horde.phase == "wave":
			waves_seen[ms.horde.wave] = true
			# "defensor automático": elimina zumbis da horda que chegam perto
			for z in ms.horde.alive:
				if is_instance_valid(z) and z.is_alive():
					max_alive = maxi(max_alive, ms._horde_alive())
					if z.global_position.distance_to(b.global_position) < 12.0:
						z.take_damage(9999, p)
	check_eq(waves_seen.size(), Config.missions.horde_station.waves.size(), "todas as ondas ocorreram")
	check(max_alive > 0, "zumbis da horda surgiram")
	check_eq(ms.state("horde_station"), "completed", "horda concluída")
	check(b.is_alive(), "gerador sobreviveu")
	Config.reload()


func test_horde_zombies_target_generator_and_failure() -> void:
	var ms := world.missions
	var b := _activate_base()
	await wait_physics(1)
	Config.missions.horde_station.prep_time = 0.5
	Config.missions.horde_station.core_health = 30
	ms.start("horde_station")
	place(world.player, Vector3(8, 0.2, 80))  # jogador longe: zumbis vão para o gerador
	var hit := false
	for i in 60 * 40:
		await get_tree().physics_frame
		if b.core_health.current < b.core_health.max_health:
			hit = true
		if ms.state("horde_station") != "active":
			break
	check(hit, "zumbis da horda atacaram o gerador")
	check_eq(ms.state("horde_station"), "available", "missão falhou e pode ser repetida")
	check(ms.horde.is_empty(), "horda encerrada")
	Config.reload()


func test_rewards_are_shared_with_normal_world() -> void:
	var ms := world.missions
	_activate_base()
	await wait_physics(1)
	var inv := world.player.inventory
	ms.start("horde_station")
	ms.horde = {}
	ms.complete("horde_station")
	check(inv.has_weapon("shotgun"), "arma de recompensa no inventário do mesmo personagem")
	check(Session.progression.total_xp >= int(Config.missions.horde_station.rewards.xp), "XP de missão")
