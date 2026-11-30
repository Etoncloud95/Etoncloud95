## Integração: armas de fogo, munição, recarga, mira automática, corpo a corpo, melhorias.
extends TestSuite

const OPEN := Vector3(-72, 0.2, 18)  # RegionDemo.TEST_MEADOW


func before_each() -> void:
	await make_world()
	Settings.values.auto_aim_strength = 1.0


func after_each() -> void:
	await free_world()


func _zombie(type: String, pos: Vector3) -> Zombie:
	var z := world.spawner.spawn(type, pos, true)
	z.set_physics_process(false)  # alvo parado
	return z


func _fire_until(p: Player, cond: Callable, max_frames := 300) -> int:
	var shots := [0]  # array: lambdas capturam variáveis locais por valor
	var counter := func(_id): shots[0] += 1
	p.weapons.attacked.connect(counter)
	for i in max_frames:
		if cond.call():
			break
		p.weapons.try_attack()
		await get_tree().physics_frame
	p.weapons.attacked.disconnect(counter)
	return shots[0]


func test_pistol_kills_walker_with_fixed_damage() -> void:
	var p := world.player
	place(p, OPEN)
	var z := _zombie("walker", OPEN + Vector3(0, 0, -6))
	await wait_physics(3)
	check(p.weapons.current_target == z, "mira automática escolheu o zumbi")
	var mag0 := p.weapons.magazine()
	var hp0 := z.health.current
	p.weapons.try_attack()
	await wait_physics(1)
	check_eq(hp0 - z.health.current, float(Config.weapon("pistol").damage), "dano fixo da pistola")
	check_eq(p.weapons.magazine(), mag0 - 1, "consumiu uma bala")
	var shots := 1 + await _fire_until(p, func(): return not z.is_alive())
	check(not z.is_alive(), "zumbi morreu")
	var needed := ceili(float(Config.enemy("walker").health) / float(Config.weapon("pistol").damage))
	check_eq(shots, needed, "tiros necessários = vida/dano")
	check_eq(z.state, Zombie.State.DEAD, "estado DEAD")


func test_same_weapon_same_damage_no_randomness() -> void:
	var p := world.player
	p.inventory.add("shotgun")
	p.inventory.add("ammo_shells", 20)
	p.inventory.magazines.shotgun = 6
	p.weapons.equip("shotgun")
	var results := []
	for i in 3:
		place(p, OPEN)
		var z := _zombie("brute", OPEN + Vector3(0, 0, -3.5))
		await wait_physics(3)
		var hp := z.health.current
		p.weapons._cooldown = 0.0
		p.weapons.try_attack()
		await wait_physics(1)
		results.append(hp - z.health.current)
		world.spawner._recycle(z)
	check(results[0] > float(Config.weapon("shotgun").damage), "vários chumbos acertaram (%s)" % [results])
	check(results[0] == results[1] and results[1] == results[2], "dano idêntico em disparos idênticos: %s" % [results])


func test_reload_and_ammo_reserve() -> void:
	var p := world.player
	place(p, OPEN)
	var w := p.weapons
	var reserve0 := w.reserve()
	var reloads := [0]
	w.reload_finished.connect(func(): reloads[0] += 1)
	for i in int(Config.weapon("pistol").magazine):
		w._cooldown = 0.0
		w.try_attack()
	check_eq(w.magazine(), 0, "carregador vazio")
	check(w.is_reloading(), "recarga automática iniciada ao esvaziar")
	await wait_seconds(Config.weapon("pistol").reload_time + 0.2)
	check_eq(reloads[0], 1, "recarga concluída")
	check_eq(w.magazine(), int(Config.weapon("pistol").magazine), "carregador cheio")
	check_eq(w.reserve(), reserve0 - int(Config.weapon("pistol").magazine), "munição saiu da reserva")
	# sem munição alguma
	p.inventory.remove("ammo_pistol", 999)
	p.inventory.magazines.pistol = 0
	w._cooldown = 0.0
	check(not w.try_attack(), "não dispara sem munição")
	check(not w.is_reloading(), "não recarrega sem reserva")


func test_auto_aim_respects_line_of_sight_and_cone() -> void:
	var p := world.player
	place(p, OPEN, 0.0)  # olhando para -Z
	var behind := _zombie("walker", OPEN + Vector3(0, 0, 6))
	var hidden := _zombie("walker", OPEN + Vector3(3, 0, -8))
	var wall := PropFactory.box(world, Vector3(4, 4, 0.4), OPEN + Vector3(3, 2, -5), "concrete")
	var visible_z := _zombie("walker", OPEN + Vector3(-2, 0, -10))
	await wait_physics(4)
	check(p.weapons.current_target == visible_z, "escolheu o zumbi visível dentro do cone")
	check(p.weapons.current_target != behind, "ignora zumbi atrás")
	check(p.weapons.current_target != hidden, "ignora zumbi atrás da parede")
	wall.queue_free()


func test_manual_aim_adjustment() -> void:
	var p := world.player
	place(p, OPEN, 0.0)
	var left := _zombie("walker", OPEN + Vector3(-7, 0, -7))
	var right := _zombie("walker", OPEN + Vector3(7, 0, -7))
	world.camera_rig.yaw = 0.0
	world.camera_rig._manual_hold = 99.0
	p.input_override = {"aim": true}
	await wait_physics(3)
	p.weapons.adjust_aim(150)  # arrasto para a direita (dx positivo)
	await wait_physics(3)
	check(p.weapons.current_target == right, "ajuste para a direita seleciona alvo da direita")
	p.weapons.adjust_aim(-300)
	await wait_physics(3)
	check(p.weapons.current_target == left, "ajuste para a esquerda seleciona alvo da esquerda")
	check(absf(p.weapons.manual_offset_deg) <= Config.b("aim.max_manual_adjust_deg"), "ajuste limitado")
	# sem assistência: mira manual pura
	Settings.values.auto_aim_strength = 0.0
	await wait_physics(2)
	check(p.weapons.current_target == null, "assistência desligada não trava alvo")
	Settings.values.auto_aim_strength = 1.0


func test_melee_knife_and_upgrade() -> void:
	var p := world.player
	place(p, OPEN, 0.0)
	p.inventory.add("knife")
	p.weapons.equip("knife")
	var z := _zombie("brute", OPEN + Vector3(0, 0, -1.6))
	await wait_physics(3)
	var hp := z.health.current
	var en := p.energy.current
	check(p.weapons.try_attack(), "golpe de faca")
	check_eq(hp - z.health.current, float(Config.weapon("knife").damage), "dano base da faca")
	check(p.energy.current < en, "golpe gasta energia")
	p.inventory.add("scrap", 10)
	check(p.weapons.upgrade("knife"), "melhoria da faca")
	check_eq(p.inventory.weapon_level("knife"), 1, "nível 1")
	check_eq(p.weapons.melee_damage("knife"), float(Config.weapon("knife").damage + Config.weapon("knife").damage_per_level), "dano melhorado")
	check(not p.weapons.upgrade("pistol"), "arma de fogo não recebe melhoria")


func test_axe_hits_multiple_targets() -> void:
	var p := world.player
	place(p, OPEN, 0.0)
	p.inventory.add("axe")
	p.weapons.equip("axe")
	var zs := [_zombie("walker", OPEN + Vector3(-0.8, 0, -1.5)), _zombie("walker", OPEN + Vector3(0.8, 0, -1.5)), _zombie("walker", OPEN + Vector3(0, 0, 4))]
	await wait_physics(3)
	p.weapons.try_attack()
	check(zs[0].health.current < zs[0].health.max_health and zs[1].health.current < zs[1].health.max_health, "machado atingiu os dois à frente")
	check_eq(zs[2].health.current, zs[2].health.max_health, "não atinge quem está atrás")


func test_innate_weapons_infinite_and_never_lost() -> void:
	var p := world.player
	place(p, OPEN, 0.0)
	check(p.inventory.is_innate("bat") and p.inventory.is_innate("bow"), "Marcos começa com taco e arco")
	check(not p.inventory.weapons.has("bow"), "inatas não ocupam o inventário")
	check(p.weapons.equip("bow"), "equipa o arco")
	check(p.weapons.is_infinite(), "arco é infinito")
	var z := _zombie("brute", OPEN + Vector3(0, 0, -6))
	await wait_physics(3)
	var hp := z.health.current
	check(p.weapons.try_attack(), "primeira flecha")
	check_eq(z.health.current, hp, "flecha ainda voando: dano só ao chegar")
	var arrows := world.find_children("*", "Projectile", true, false)
	check(arrows.size() == 1, "flecha visível no ar")
	await wait_physics(30)
	check(z.health.current < hp, "flecha chegou e causou dano")
	check(world.find_children("*", "Projectile", true, false).is_empty(), "flecha some ao acertar")
	hp = z.health.current
	await wait_physics(int(ceil(Config.weapon("bow").fire_interval * 60.0)) + 1)
	var shots := 0
	for i in 12:
		if p.weapons.try_attack():
			shots += 1
		await wait_physics(int(ceil(Config.weapon("bow").fire_interval * 60.0)) + 1)
	check_eq(shots, 12, "12 flechas sem munição nem recarga")
	check(not p.weapons.is_reloading(), "nunca recarrega")
	check(z.health.current < hp, "flechas causam dano")
	# morte no modo Sobreviva (perde tudo): inatas continuam
	var rng := RandomNumberGenerator.new()
	var lost := DeathRules.apply(p.inventory, {"mode": "lose_all"}, rng)
	check(not Array(lost.weapons).has("bow") and not Array(lost.weapons).has("bat"), "inatas não vão para o depósito")
	check(p.inventory.has_weapon("bow") and p.inventory.has_weapon("bat"), "inatas continuam após a morte")
	check(p.inventory.has_weapon(p.inventory.equipped), "arma equipada válida após perder o resto")


func test_boss_dies_with_15_pistol_shots() -> void:
	var p := world.player
	place(p, OPEN, 0.0)
	var b := _zombie("colossus", OPEN + Vector3(0, 0, -6))
	await wait_physics(3)
	p.weapons.equip("pistol")
	p.inventory.add("ammo_pistol", 50)
	var shots := 0
	for i in 20:
		if not b.is_alive():
			break
		if p.weapons.magazine() == 0:
			p.weapons._finish_reload()
		p.weapons._cooldown = 0.0
		if p.weapons.try_attack():
			shots += 1
		await wait_physics(2)
	check(not b.is_alive(), "chefe derrotado")
	check_eq(shots, 15, "chefe cai com 15 tiros de pistola")


func test_weapon_switch_cycles() -> void:
	var p := world.player
	var first := p.weapons.current_id()
	var n := p.inventory.all_weapons().size()
	check_eq(n, 3, "pistola + 2 armas inatas")
	p.weapons.cycle()
	check(p.weapons.current_id() != first, "trocou de arma")
	for i in n - 1:
		p.weapons.cycle()
	check_eq(p.weapons.current_id(), first, "ciclo volta à primeira")


func test_gunshot_alerts_zombies_by_noise() -> void:
	var p := world.player
	place(p, OPEN, 0.0)
	var z := world.spawner.spawn("walker", OPEN + Vector3(20, 0, 0), true)
	face(z, z.global_position + Vector3(10, 0, 0))  # de costas para o jogador
	await wait_physics(3)
	p.weapons.try_attack()
	await wait_physics(10)
	check(z.state in [Zombie.State.INVESTIGATE, Zombie.State.CHASE], "tiro atraiu o zumbi (%s)" % z.state_name())
