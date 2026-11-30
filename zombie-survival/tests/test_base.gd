## Etapas 4-5: locais, área bloqueada, base (ativação, armazém, descanso, loja,
## oficina), progressão (XP, níveis, moedas, bônus, habilidades).
extends TestSuite

const OPEN := Vector3(-72, 0.2, 18)  # RegionDemo.TEST_MEADOW


func before_each() -> void:
	await make_world()


func after_each() -> void:
	await free_world()


func _activate(p: Player) -> Base:
	p.inventory.add("scrap", 6)
	p.inventory.add("cloth", 2)
	var b: Base = world.region.base
	b.activate(p)
	return b


func test_base_activation_requires_resources() -> void:
	var p := world.player
	var b: Base = world.region.base
	check(not b.is_active(), "começa inativa")
	check(not b.activate(p), "sem recursos não ativa")
	check(not b.rest(p) and not b.buy(p, "bandage"), "serviços indisponíveis antes de ativar")
	p.inventory.add("scrap", 6)
	p.inventory.add("cloth", 2)
	check(b.activate(p), "ativa com recursos")
	check(b.is_active() and Session.world_state.base_state("safe_base").active, "estado salvo como ativa")
	check_eq(p.inventory.count("scrap"), 0, "recursos consumidos")
	check(b.safe_radius() > 0.0, "vira zona segura")
	check(world.spawner.in_safe_zone(b.global_position + Vector3(5, 0, 0)), "não surgem zumbis perto da base")


func test_base_interaction_activates_and_opens_menu() -> void:
	var p := world.player
	var b: Base = world.region.base
	p.inventory.add("scrap", 6)
	p.inventory.add("cloth", 2)
	place(p, b.global_position + Vector3(1.5, 0.1, 0))
	await wait_physics(4)
	check(p.get_interaction_target() != null, "gerador interagível")
	var opened := [null]
	var cb := func(x): opened[0] = x
	Events.open_base.connect(cb)
	p.interact()
	Events.open_base.disconnect(cb)
	check(b.is_active(), "interação ativou a base")
	check(opened[0] == b, "abriu o menu da base")


func test_storage_and_rest() -> void:
	var p := world.player
	var b := _activate(p)
	p.inventory.add("bandage", 5)
	var had := p.inventory.count("bandage")
	check(b.transfer(p, "bandage", true), "guardou bandagens")
	check_eq(p.inventory.count("bandage"), 0, "saíram da mochila")
	check_eq(b.storage.count("bandage"), had, "entraram no armazém")
	p.inventory.add("knife")
	check(b.transfer(p, "knife", true), "guardou a faca")
	check(not b.transfer(p, "bat", true) and p.inventory.has_weapon("bat"), "arma inata não vai para o armazém")
	check(not b.transfer(p, "pistol", true), "não guarda a arma equipada")
	check_eq(Session.world_state.base_state("safe_base").storage.items.get("bandage", 0), had, "armazém registrado para o salvamento")
	check(b.transfer(p, "bandage", false), "retirou")
	check(b.transfer(p, "knife", false) and p.inventory.has_weapon("knife"), "retirou a faca")
	p.health.apply_damage(60)
	p.energy.consume(50)
	var h0: float = world.day_night.hour
	check(b.rest(p), "descansou")
	check_eq(p.health.current, p.health.max_health, "vida recuperada")
	check_eq(p.energy.current, p.energy.max_energy, "energia recuperada")
	check(fposmod(world.day_night.hour - h0, 24.0) > 2.0, "tempo avançou")


func test_shop_buy_and_sell() -> void:
	var p := world.player
	var b := _activate(p)
	check(not b.buy(p, "medkit"), "sem moedas não compra")
	Session.progression.add_coins(50)
	var ammo := p.inventory.count("ammo_pistol")
	check(b.buy(p, "ammo_pistol"), "comprou munição")
	check_eq(p.inventory.count("ammo_pistol"), ammo + 12, "recebeu 12 balas")
	check_eq(Session.progression.coins, 35, "pagou 15 moedas")
	p.inventory.add("scrap", 2)
	check(b.sell(p, "scrap"), "vendeu sucata")
	check_eq(Session.progression.coins, 38, "recebeu 3 moedas")
	check(not b.sell(p, "medkit"), "não vende item fora da tabela")


func test_crafting_ammo_and_medicine() -> void:
	var p := world.player
	var b := _activate(p)
	check(not b.craft(p, "craft_bandage"), "sem materiais não fabrica")
	p.inventory.add("cloth", 2)
	var band := p.inventory.count("bandage")
	check(b.craft(p, "craft_bandage"), "fabricou bandagem")
	check_eq(p.inventory.count("bandage"), band + 1, "bandagem criada")
	check_eq(p.inventory.count("cloth"), 0, "tecido consumido")
	p.inventory.add("scrap", 1)
	p.inventory.add("gunpowder", 1)
	var ammo := p.inventory.count("ammo_pistol")
	check(b.craft(p, "craft_ammo_pistol"), "fabricou munição")
	check_eq(p.inventory.count("ammo_pistol"), ammo + 12, "munição criada")
	for rid in Config.recipes:
		check(Config.recipes[rid].category in ["ammo", "medicine"], "só munição e remédios no início")


func test_workshop_melee_upgrade_only() -> void:
	var p := world.player
	var b := _activate(p)
	p.inventory.add("scrap", 3)
	check(b.upgrade_weapon(p, "knife"), "melhorou a faca na oficina")
	check_eq(p.inventory.weapon_level("knife"), 1, "faca nível 2")
	p.inventory.add("scrap", 100)
	check(not b.upgrade_weapon(p, "pistol"), "pistola não pode ser melhorada")


func test_xp_levels_coins_and_stat_bonus() -> void:
	var pr := Session.progression
	check_eq(pr.level, 1, "nível inicial")
	var to_next := pr.xp_to_next()
	pr.add_xp(to_next)
	check_eq(pr.level, 2, "subiu de nível")
	var gained := pr.add_xp(pr.xp_to_next() * 3)
	check(gained >= 1, "vários níveis de uma vez")
	check(pr.stat_mult("health") > 1.0 and pr.stat_mult("damage") > 1.0 and pr.stat_mult("speed") > 1.0 and pr.stat_mult("accuracy") > 1.0, "bônus de vida, dano, velocidade e precisão")
	var p := world.player
	var mh := p.health.max_health
	world._on_level_up(pr.level)
	check(p.health.max_health >= mh, "vida máxima recalculada")


func test_kill_gives_xp_and_coins() -> void:
	var p := world.player
	place(p, OPEN)
	var z := world.spawner.spawn("walker", OPEN + Vector3(0, 0, -3), true)
	z.set_physics_process(false)
	var xp0 := Session.progression.total_xp
	z.take_damage(9999, p)
	await wait_physics(1)
	check_eq(Session.progression.total_xp - xp0, int(Config.enemy("walker").xp), "XP por eliminar zumbi")
	check_eq(Session.progression.coins, int(Config.enemy("walker").coins), "moedas por eliminar zumbi")


func test_discover_location_gives_xp() -> void:
	var p := world.player
	var xp0 := Session.progression.total_xp
	place(p, world.region.pois["lago_horda"] + Vector3(0, 1, 0))
	await wait_physics(6)
	check(Session.world_state.is_discovered("lago_horda"), "zona de horda descoberta")
	check_eq(Session.progression.total_xp - xp0, int(Config.progression.xp.discover_location), "XP por descobrir local")
	place(p, OPEN)
	await wait_physics(2)
	place(p, world.region.pois["lago_horda"] + Vector3(0, 1, 0))
	await wait_physics(6)
	check_eq(Session.progression.total_xp - xp0, int(Config.progression.xp.discover_location), "descoberta só conta uma vez")


func test_skill_unlocks_by_level_and_works() -> void:
	var p := world.player
	check(not p.use_skill(), "habilidade bloqueada no nível 1")
	while Session.progression.level < 3:
		Session.progression.add_xp(Session.progression.xp_to_next())
	check_eq(Session.progression.active_skill(), "adrenaline", "Adrenalina desbloqueada no nível 3")
	place(p, OPEN)
	var spd := p.stat("speed")
	var en := p.energy.current
	check(p.use_skill(), "usou a habilidade")
	check(p.energy.current < en, "habilidade gasta energia")
	check(p.stat("speed") > spd, "habilidade aumenta velocidade")
	check(not p.use_skill(), "recarga impede uso imediato")
	while Session.progression.level < 5:
		Session.progression.add_xp(Session.progression.xp_to_next())
	check(Session.progression.is_skill_unlocked("eagle_eye"), "Olho de Águia (passiva) no nível 5")


func test_locked_area_opens_with_region_unlock() -> void:
	var bar: Barricade = world.region.barricade
	check(is_instance_valid(bar), "barricada existe")
	var p := world.player
	place(p, bar.global_position + Vector3(0, 0.1, -2.0))
	await wait_physics(4)
	check(p.get_interaction_target() != null and p.get_interaction_target().get_prompt().contains(tr("REG_INDUSTRIAL")), "aviso de área bloqueada")
	Session.world_state.unlock_region("industrial")
	Events.region_unlocked.emit("industrial")
	await wait_physics(2)
	check(not is_instance_valid(bar), "barricada removida ao desbloquear")


func test_view_distance_quality_profile() -> void:
	# sombras desligadas no perfil baixo (otimização de iluminação)
	var sun: DirectionalLight3D = world.get_node("Sun")
	check_eq(sun.shadow_enabled, Settings.get_value("quality") != "low", "sombras conforme perfil de qualidade")
	check(world.camera_rig.camera.far <= 450.0 and world.world_env.environment.fog_enabled, "distância de visão limitada (neblina + far)")
	var culled := 0
	for gi in world.find_children("*", "GeometryInstance3D", true, false):
		if gi.visibility_range_end > 0.0:
			culled += 1
	check(culled >= 8, "lotes de vegetação/objetos com distância de desenho (%d)" % culled)


func test_mobile_optimizations() -> void:
	# geometria estática agrupada: poucas malhas para desenhar
	var meshes := world.nav_region.find_children("*", "MeshInstance3D", true, false).size()
	check(world.batch_stats[0] > 500 and world.batch_stats[1] < 150, "malhas agrupadas (%s)" % [world.batch_stats])
	# os coletáveis (~70, com anel de destaque) não podem ser agrupados: somem ao coletar
	var pickup_meshes := 0
	for pk in world.get_tree().get_nodes_in_group("pickups"):
		pickup_meshes += pk.find_children("*", "MeshInstance3D", true, false).size()
	check(meshes - pickup_meshes < 220, "poucas MeshInstance3D fixas no cenário (%d, + %d de coletáveis)" % [meshes - pickup_meshes, pickup_meshes])
	var mmis := world.region.vegetation.find_children("*", "MultiMeshInstance3D", true, false).size()
	check(mmis <= 40, "vegetação em poucos lotes (%d)" % mmis)
	# navmesh pré-calculado em uso e equivalente a um cálculo novo
	check(world.navmesh_prebaked, "navmesh pré-calculado carregado")
	var pre: int = world.nav_region.navigation_mesh.get_polygon_count()
	var fresh := NavigationMesh.new()
	fresh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	fresh.geometry_collision_mask = 1
	fresh.agent_radius = 0.5
	fresh.agent_height = 1.75
	fresh.agent_max_climb = 0.5
	fresh.agent_max_slope = 35.0
	var b := RegionDemo.BOUNDS
	fresh.filter_baking_aabb = AABB(Vector3(b.position.x, -4, b.position.y), Vector3(b.size.x, 14, b.size.y))
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(fresh, src, world.nav_region)
	NavigationServer3D.bake_from_source_geometry_data(fresh, src)
	check(absi(fresh.get_polygon_count() - pre) <= pre / 50, "navmesh pré-calculado atualizado (%d × %d); rode tools/bake_navmesh" % [pre, fresh.get_polygon_count()])
	# áudio pré-gravado (sem síntese ao abrir)
	check(ResourceLoader.exists("res://assets/sounds/placeholder/shot_pistol.wav"), "sons provisórios pré-gravados")


func test_quality_auto_and_safe_mode() -> void:
	var old: String = Settings.values.quality
	Settings.values.quality = "auto"
	check_eq(Settings.quality(), "low" if OS.has_feature("mobile") else "medium", "qualidade automática por plataforma")
	Settings.values.quality = old
	# modo seguro: marca de execução presente na abertura = fechamento inesperado
	check(FileAccess.file_exists(Settings.RUN_FLAG), "marca de execução gravada enquanto o jogo roda")
	Settings._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not FileAccess.file_exists(Settings.RUN_FLAG), "marca removida ao ir para segundo plano")
	Settings._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(FileAccess.file_exists(Settings.RUN_FLAG), "marca recriada ao voltar")
