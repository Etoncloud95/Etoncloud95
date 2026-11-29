## Etapa 8: salvamento automático/manual, persistência após reabrir, versionamento,
## corrupção e backup, funcionamento offline.
extends TestSuite

const OPEN := Vector3(-72, 0.2, 18)  # RegionDemo.TEST_MEADOW


func before_each() -> void:
	SaveSystem.slot = "test"
	_wipe()


func after_each() -> void:
	await free_world()
	_wipe()
	SaveSystem.slot = "main"


func _wipe() -> void:
	var d := DirAccess.open(SaveSystem.DIR)
	if d == null:
		return
	for f in d.get_files():
		if f.begins_with("test"):
			d.remove(f)


func _reopen() -> void:
	# simula fechar e reabrir: descarta o mundo e a sessão, carrega do disco
	await free_world()
	Session.new_game("marcos", "normal")
	var info := SaveSystem.load_game()
	check(info.ok, "carregou (%s)" % info.error)
	world = load("res://scenes/world/demo_region.tscn").instantiate()
	world.autosave = false
	world.dynamic_spawns = false
	world.spawn_fixed = false
	add_child(world)
	if not world.is_built:
		await world.built
	await wait_physics(3)


func test_full_progress_persists_after_reopen() -> void:
	Session.new_game("toro", "normal")
	world = load("res://scenes/world/demo_region.tscn").instantiate()
	world.autosave = false
	world.dynamic_spawns = false
	world.spawn_fixed = false
	add_child(world)
	if not world.is_built:
		await world.built
	await wait_physics(3)
	var p := world.player
	p.inventory.add("scrap", 20)
	p.inventory.add("cloth", 4)
	world.region.base.activate(p)
	world.region.base.transfer(p, "cloth", true)
	p.inventory.add("shotgun")
	p.weapons.equip("shotgun")
	p.inventory.set_weapon_level("knife", 2)
	Session.progression.add_xp(500)
	Session.progression.add_coins(77)
	Session.world_state.discover("base_segura")
	world.missions.start("horde_station")
	world.missions._abort_horde("MSG_FAIL_CORE")
	world.missions.complete("explore_village")
	Session.world_state.unlock_region("industrial")
	place(p, OPEN + Vector3(3, 0, 2))
	p.health.apply_damage(37)
	p.energy.consume(20)
	world.day_night.set_hour(21.5)
	p.take_damage(0)
	await wait_physics(2)
	var coins := Session.progression.coins
	var stored := world.region.base.storage.count("cloth")
	check(stored > 0, "algo guardado no armazém")
	var lvl := Session.progression.level
	var xp := Session.progression.xp
	var hp := p.health.current
	var en := p.energy.current
	var pos := p.global_position
	var crate_taken := false
	for pk in get_tree().get_nodes_in_group("pickups"):
		if pk.pickup_id == "house_crate":
			pk.interact(p)
			crate_taken = true
	check(SaveSystem.save_game("manual"), "salvamento manual")
	await _reopen()
	p = world.player
	check_eq(p.character_id, "toro", "personagem")
	check(p.global_position.distance_to(pos) < 0.6, "posição")
	check_near(p.health.current, hp, 0.5, "vida")
	check_near(p.energy.current, en, 2.0, "energia")
	check(p.inventory.has_weapon("shotgun") and p.inventory.equipped == "shotgun", "equipamento")
	check_eq(p.inventory.weapon_level("knife"), 2, "nível da arma corpo a corpo")
	check_eq(Session.progression.level, lvl, "nível")
	check_eq(Session.progression.xp, xp, "experiência")
	check_eq(Session.progression.coins, coins, "moedas")
	check(world.region.base.is_active(), "base ativada")
	check_eq(world.region.base.storage.count("cloth"), stored, "armazém da base")
	check_eq(world.missions.state("explore_village"), "completed", "missão concluída")
	check_eq(world.missions.state("horde_station"), "available", "missão pendente")
	check(Session.world_state.is_region_unlocked("industrial"), "região desbloqueada")
	check(Session.world_state.is_discovered("base_segura"), "local descoberto")
	check_near(world.day_night.hour, 21.5, 0.2, "horário")
	if crate_taken:
		for pk in get_tree().get_nodes_in_group("pickups"):
			if pk.pickup_id == "house_crate":
				check(not pk.available, "caixa coletada continua vazia")


func test_deposits_persist_after_reopen() -> void:
	await make_world()
	var p := world.player
	p.inventory.add("scrap", 10)
	place(p, OPEN)
	p.take_damage(99999)
	await wait_physics(3)
	world.respawn_player()
	p.inventory.add("cloth", 6)
	place(p, OPEN + Vector3(15, 0, 0))
	p.take_damage(99999)
	await wait_physics(3)
	world.respawn_player()
	check(SaveSystem.save_game("test"), "salvou")
	var before := Session.world_state.deposits.size()
	await _reopen()
	check_eq(get_tree().get_nodes_in_group("deposits").size(), before, "depósitos recriados após reabrir")
	check_eq(before, 2, "dois depósitos")


func test_autosave_runs() -> void:
	await make_world()
	world.autosave = true
	world._autosave_left = 0.1
	await wait_seconds(0.3)
	check(FileAccess.file_exists(SaveSystem.path()), "salvamento automático gravou o arquivo")
	world.autosave = false


func test_autosave_on_key_events() -> void:
	await make_world()
	var reasons := []
	var cb := func(r): reasons.append(r)
	SaveSystem.saved.connect(cb)
	world.player.inventory.add("scrap", 6)
	world.player.inventory.add("cloth", 2)
	world.region.base.activate(world.player)
	world.missions.complete("explore_village")
	SaveSystem.saved.disconnect(cb)
	check(reasons.has("base_activated"), "salva ao ativar base")
	check(reasons.has("mission_completed"), "salva ao concluir missão")


func test_corrupted_save_falls_back_to_backup_and_is_preserved() -> void:
	Session.new_game("marcos", "normal")
	Session.progression.add_coins(11)
	check(SaveSystem.save_game("a"), "save 1")
	Session.progression.add_coins(22)
	check(SaveSystem.save_game("b"), "save 2 (o 1 vira backup)")
	var f := FileAccess.open(SaveSystem.path(), FileAccess.WRITE)
	f.store_string("{\"format\":\"zs-save\",\"version\":1,\"checksum\":\"x\",\"da")  # gravação interrompida
	f.close()
	Session.new_game("marcos", "normal")
	var info := SaveSystem.load_game()
	check(info.ok and info.from_backup, "carregou do backup")
	check_eq(Session.progression.coins, 11, "progresso do backup restaurado")
	var corrupt_kept := false
	for file in DirAccess.get_files_at(SaveSystem.DIR):
		if file.begins_with("test.json.corrupt"):
			corrupt_kept = true
	check(corrupt_kept, "arquivo corrompido preservado, não apagado")


func test_checksum_detects_tampering() -> void:
	Session.new_game("marcos", "normal")
	SaveSystem.save_game("a")
	var text := FileAccess.get_file_as_string(SaveSystem.path())
	text = text.replace("marcos", "clara")
	var f := FileAccess.open(SaveSystem.path(), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	DirAccess.remove_absolute(SaveSystem.path() + ".bak")
	var info := SaveSystem.load_game()
	check(not info.ok and info.error == "checksum_mismatch", "dados alterados detectados (%s)" % info.error)


func test_newer_version_refused_without_touching_file() -> void:
	Session.new_game("marcos", "normal")
	SaveSystem.save_game("a")
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.path()))
	env.version = SaveSystem.VERSION + 1
	var text := JSON.stringify(env)
	var f := FileAccess.open(SaveSystem.path(), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var info := SaveSystem.load_game()
	check(not info.ok and info.error == "newer_version", "save de versão futura recusado")
	check_eq(FileAccess.get_file_as_string(SaveSystem.path()), text, "arquivo intacto")


func test_migration_from_older_version() -> void:
	Session.new_game("marcos", "normal")
	Session.progression.add_coins(5)
	SaveSystem.save_game("a")
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.path()))
	env.version = 0
	var f := FileAccess.open(SaveSystem.path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(env))
	f.close()
	var info := SaveSystem.load_game()
	check(not info.ok, "sem migração registrada, versão antiga não é carregada às cegas")
	SaveSystem.migrations[0] = func(d: Dictionary) -> Dictionary:
		d.progression.coins = int(d.progression.coins) + 1000
		return d
	info = SaveSystem.load_game()
	SaveSystem.migrations.erase(0)
	check(info.ok and info.migrated_from == 0, "migração aplicada")
	check_eq(Session.progression.coins, 1005, "dados migrados")


func test_new_game_archives_previous_save() -> void:
	Session.new_game("marcos", "normal")
	SaveSystem.save_game("a")
	SaveSystem.archive_current()
	check(FileAccess.file_exists(SaveSystem.path() + ".old"), "save anterior arquivado (.old), não apagado")


func test_offline_no_network_code() -> void:
	var forbidden := ["HTTPRequest", "HTTPClient", "StreamPeerTCP", "WebSocketPeer", "ENetMultiplayerPeer", "PacketPeerUDP", "OS.shell_open"]
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir + "/" + sub)
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				var src := FileAccess.get_file_as_string(dir + "/" + file)
				for w in forbidden:
					check(not src.contains(w), "sem rede: %s usa %s" % [file, w])
