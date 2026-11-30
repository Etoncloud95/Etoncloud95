## Etapa 3: regras de morte, depósitos múltiplos, recuperação, mortes sucessivas, modo Sobreviva.
extends TestSuite

const OPEN := Vector3(-72, 0.2, 18)  # RegionDemo.TEST_MEADOW


func after_each() -> void:
	await free_world()


func _inv() -> Inventory:
	var inv := Inventory.new()
	inv.add_weapon("pistol")
	inv.add_weapon("knife")
	inv.add_weapon("axe")
	inv.add_weapon("shotgun")
	inv.equipped = "pistol"
	inv.add("ammo_pistol", 20)
	inv.add("bandage", 4)
	inv.add("scrap", 7)
	inv.add("water_bottle", 1)
	return inv


func _units(inv: Inventory) -> int:
	var n := inv.weapons.size()
	for id in inv.items:
		n += inv.count(id)
	return n


func test_split_per_unit_keeps_half_and_conserves_items() -> void:
	for sd in 10:
		var inv := _inv()
		var before := _units(inv)
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var lost := DeathRules.apply(inv, {"mode": "split", "split_strategy": "per_unit", "keep_fraction": 0.5, "include_equipped": false}, rng)
		var lost_n := DeathRules.count_units(lost)
		check_eq(_units(inv) + lost_n, before, "nenhum item some (semente %d)" % sd)
		check_eq(inv.count("ammo_pistol") + int(lost.items.get("ammo_pistol", 0)), 20, "munição conservada")
		check_eq(int(lost.items.get("ammo_pistol", 0)), 10, "metade exata de pilha par")
		check(int(lost.items.get("scrap", 0)) in [3, 4], "pilha ímpar: 3 ou 4 de 7")
		check(inv.has_weapon("pistol"), "arma equipada protegida (include_equipped=false)")
		check(not Array(lost.weapons).has("pistol"), "equipada não vai para o depósito")
		check(Array(lost.weapons).size() in [1, 2], "metade das outras 3 armas")


func test_split_is_random_between_deaths() -> void:
	var outcomes := {}
	for sd in 12:
		var inv := _inv()
		var rng := RandomNumberGenerator.new()
		rng.seed = sd * 7919
		var lost := DeathRules.apply(inv, {"mode": "split", "split_strategy": "per_unit", "keep_fraction": 0.5}, rng)
		outcomes[str(lost.weapons) + str(lost.items.get("scrap", 0))] = true
	check(outcomes.size() > 2, "metade sorteada varia entre mortes (%d resultados)" % outcomes.size())


func test_split_per_stack_and_per_type() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var inv := _inv()
	var lost := DeathRules.apply(inv, {"mode": "split", "split_strategy": "per_stack", "keep_fraction": 0.5}, rng)
	for id in lost.items:
		check_eq(inv.count(id), 0, "per_stack perde pilhas inteiras (%s)" % id)
	var stacks_lost: int = lost.items.size() + lost.weapons.size()
	check(stacks_lost in [3, 4], "metade das 7 pilhas (%d)" % stacks_lost)
	inv = _inv()
	lost = DeathRules.apply(inv, {"mode": "split", "split_strategy": "per_type", "keep_fraction": 0.5}, rng)
	var types := {}
	for id in lost.items:
		types[Config.item(id).type] = true
		for other in inv.items:
			check(Config.item(other).type != Config.item(id).type, "per_type perde a categoria inteira")
	if lost.weapons.size() > 0:
		types["weapon"] = true
	check_eq(types.size(), 2, "metade das 4 categorias")


func test_include_equipped_option() -> void:
	var lost_equipped := 0
	for sd in 20:
		var inv := _inv()
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var lost := DeathRules.apply(inv, {"mode": "split", "split_strategy": "per_unit", "keep_fraction": 0.5, "include_equipped": true}, rng)
		if Array(lost.weapons).has("pistol"):
			lost_equipped += 1
			check(inv.equipped != "pistol", "ao perder a equipada, outra arma é equipada")
	check(lost_equipped > 0, "com include_equipped=true a equipada pode ser perdida")


func test_survive_mode_loses_everything() -> void:
	var inv := _inv()
	var lost := DeathRules.apply(inv, Config.rules.survive.death, RandomNumberGenerator.new())
	check_eq(_units(inv), 0, "modo Sobreviva: perda total")
	check_eq(DeathRules.count_units(lost), 4 + 32, "tudo contabilizado como perdido")
	check(Config.rules.survive.death.get("create_deposit") == false, "Sobreviva não cria depósito")
	check(Config.rules.normal.death.mode != Config.rules.survive.death.mode, "regras das modalidades são separadas")


func _die(p: Player) -> void:
	p.take_damage(99999)
	await wait_physics(3)


func test_successive_deaths_keep_previous_deposits() -> void:
	await make_world()
	var p := world.player
	p.inventory.add("scrap", 10)
	p.inventory.add("bandage", 6)
	var positions := []
	for i in 3:
		place(p, OPEN + Vector3(i * 8, 0, 0))
		positions.append(p.global_position)
		p.inventory.add("cloth", 4)  # algo novo para perder a cada morte
		await _die(p)
		check_eq(p.move_state, Player.MoveState.DEAD, "morreu (%d)" % (i + 1))
		world.respawn_player()
		await wait_physics(2)
		check(p.is_alive(), "renasceu (%d)" % (i + 1))
	var deps := get_tree().get_nodes_in_group("deposits")
	check_eq(deps.size(), 3, "três mortes = três depósitos no mundo")
	check_eq(Session.world_state.deposits.size(), 3, "três depósitos registrados no estado do mundo")
	var nums := []
	for d in deps:
		nums.append(d.death_number)
		var near := false
		for pos in positions:
			if d.global_position.distance_to(pos) < 1.5:
				near = true
		check(near, "depósito no local da morte")
	nums.sort()
	check_eq(nums, [1, 2, 3], "numeração das mortes preservada")


func test_recover_items_from_deposit() -> void:
	await make_world()
	var p := world.player
	p.inventory.add("scrap", 10)
	place(p, OPEN)
	var before := _units(p.inventory)
	await _die(p)
	world.respawn_player()
	await wait_physics(2)
	var dep: DeathDeposit = get_tree().get_nodes_in_group("deposits")[0]
	var lost_n := DeathRules.count_units(dep.contents)
	check(lost_n > 0, "algo foi deixado no depósito")
	check_eq(_units(p.inventory) + lost_n, before, "mochila + depósito = antes da morte")
	# volta até o depósito e interage
	place(p, dep.global_position + Vector3(1, 0.1, 0))
	await wait_physics(4)
	check(p.get_interaction_target() == dep, "depósito interagível")
	var opened := [null]
	var cb := func(d): opened[0] = d
	Events.open_recovery.connect(cb)
	p.interact()
	Events.open_recovery.disconnect(cb)
	check(opened[0] == dep, "abre a tela de recuperação")
	var e: Array = dep.entries()[0]
	dep.take(p, e[0], e[1])
	check(DeathRules.count_units(dep.contents) < lost_n, "recuperação item a item")
	dep.take_all(p)
	await wait_physics(2)
	check_eq(_units(p.inventory), before, "todos os itens recuperados")
	check_eq(Session.world_state.deposits.size(), 0, "depósito vazio sai do registro")
	check_eq(get_tree().get_nodes_in_group("deposits").size(), 0, "depósito vazio sai do mundo")


func test_recover_old_deposit_after_new_death() -> void:
	await make_world()
	var p := world.player
	p.inventory.add("scrap", 10)
	place(p, OPEN)
	await _die(p)
	world.respawn_player()
	p.inventory.add("cloth", 8)
	place(p, OPEN + Vector3(20, 0, 0))
	await _die(p)
	world.respawn_player()
	await wait_physics(2)
	var first: DeathDeposit
	for d in get_tree().get_nodes_in_group("deposits"):
		if d.death_number == 1:
			first = d
	check(first != null, "depósito da 1ª morte continua existindo após a 2ª")
	first.take_all(p)
	await wait_physics(2)
	check_eq(get_tree().get_nodes_in_group("deposits").size(), 1, "o da 2ª morte permanece")


func test_respawn_at_active_base_and_survive_mode_loadout() -> void:
	await make_world()
	var p := world.player
	var base: Base = world.region.base
	p.inventory.add("scrap", 6)
	p.inventory.add("cloth", 2)
	check(base.activate(p), "base ativada")
	place(p, OPEN)
	await _die(p)
	world.respawn_player()
	await wait_physics(2)
	check(p.global_position.distance_to(base.global_position) < 5.0, "renasceu na base ativa")
	check_eq(p.health.current, p.health.max_health, "vida cheia ao renascer")
	# modo Sobreviva
	await free_world()
	Session.new_game("marcos", "survive")
	world = load("res://scenes/world/demo_region.tscn").instantiate()
	world.random_start = false
	world.opening = false
	world.autosave = false
	world.dynamic_spawns = false
	world.spawn_fixed = false
	add_child(world)
	if not world.is_built:
		await world.built
	await wait_physics(3)
	p = world.player
	p.inventory.add("scrap", 9)
	await _die(p)
	check_eq(get_tree().get_nodes_in_group("deposits").size(), 0, "Sobreviva não deixa depósito")
	check_eq(p.inventory.count("scrap"), 0, "Sobreviva perde tudo")
	world.respawn_player()
	check(p.inventory.has_weapon("pistol"), "renasce com o equipamento inicial (provisório D-10)")
	Session.new_game("marcos", "normal")


func test_dead_player_ignores_further_damage_and_death_once() -> void:
	await make_world()
	var p := world.player
	var reports := [0]
	world.death_system.death_processed.connect(func(_r): reports[0] += 1)
	await _die(p)
	p.take_damage(100)
	await wait_physics(3)
	check_eq(reports[0], 1, "uma morte processada uma única vez")
