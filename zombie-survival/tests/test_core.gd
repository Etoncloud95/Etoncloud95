## Testes unitários: dados, localização, componentes, inventário, ciclo dia/noite, sprites.
extends TestSuite


func test_config_loads_all_data() -> void:
	check(Config.load_errors.is_empty(), "erros ao carregar dados: %s" % [Config.load_errors])
	check_eq(Config.characters.size(), 3, "três personagens jogáveis")
	var firearms := 0
	var melee := 0
	for id in Config.weapons:
		if Config.weapons[id].get("innate", false):
			continue
		match Config.weapons[id].kind:
			"firearm": firearms += 1
			"melee": melee += 1
	check_eq(firearms, 3, "três armas de fogo no MVP")
	check_eq(melee, 2, "duas armas corpo a corpo no MVP")
	# armas inatas: cada personagem tem uma corpo a corpo e uma à distância infinita
	for cid in Config.characters:
		var innate: Array = Config.characters[cid].get("innate_weapons", [])
		check_eq(innate.size(), 2, "%s tem 2 armas inatas" % cid)
		check(Config.weapon(innate[0]).kind == "melee" and Config.weapon(innate[0]).innate, "%s: corpo a corpo inata" % cid)
		var r: Dictionary = Config.weapon(innate[1])
		check(r.get("infinite_ammo", false) and r.innate, "%s: arma à distância infinita" % cid)
		check(float(r.damage) < float(Config.weapon("pistol").damage), "%s: arma infinita mais fraca que a pistola" % cid)
		check(float(Config.weapon(innate[0]).damage) < float(Config.weapon("knife").damage), "%s: corpo a corpo inata mais fraca que a faca" % cid)
	var cats := {}
	for id in Config.enemies:
		var c: String = Config.enemies[id].category
		cats[c] = cats.get(c, 0) + 1
	check_eq(cats.get("common", 0), 3, "três zumbis comuns")
	check_eq(cats.get("special", 0), 1, "um inimigo especial")
	check_eq(cats.get("boss", 0), 1, "um chefe")


func test_enemy_parameters_configurable() -> void:
	for id in Config.enemies:
		for k in ["health", "damage", "chase_speed", "vision_range", "attack_range", "attack_interval", "hearing_mult"]:
			check(Config.enemies[id].has(k), "%s sem parâmetro %s" % [id, k])


func test_firearms_have_no_random_or_rarity_fields() -> void:
	for id in Config.weapons:
		var w: Dictionary = Config.weapons[id]
		for bad in ["rarity", "damage_min", "damage_max", "random", "variance"]:
			check(not w.has(bad), "%s tem campo proibido %s" % [id, bad])
		if w.kind == "firearm":
			check(not w.has("damage_per_level") and not w.has("max_level"), "arma de fogo %s não pode ter melhorias" % id)


func test_localization_complete_and_used_keys_exist() -> void:
	var f := FileAccess.open("res://localization/strings.csv", FileAccess.READ)
	var header := f.get_csv_line()
	check_eq(Array(header), ["keys", "en", "pt_BR"], "cabeçalho do CSV")
	var keys := {}
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3 or row[0] == "":
			continue
		keys[row[0]] = true
		check(row[1].strip_edges() != "" and row[2].strip_edges() != "", "tradução vazia: " + row[0])
	# chaves referenciadas nos dados
	for dict in [Config.characters, Config.weapons, Config.enemies, Config.items]:
		for id in dict:
			for field in ["name_key", "desc_key"]:
				if dict[id].has(field):
					check(keys.has(dict[id][field]), "chave ausente no CSV: " + dict[id][field])
	# chaves referenciadas no código: tr("X") e message("X")
	var re := RegEx.create_from_string("(?:tr|message)\\(\"([A-Z][A-Z0-9_]+)\"")
	for path in _scripts("res://scripts"):
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var k := m.get_string(1)
			if k.ends_with("_"):
				continue  # prefixo dinâmico (ex.: "LANG_" + id), verificado abaixo
			check(keys.has(k), "chave ausente no CSV: %s (%s)" % [k, path])
	for k in ["LANG_AUTO", "LANG_PT_BR", "LANG_EN", "QUALITY_LOW", "QUALITY_MEDIUM", "QUALITY_HIGH"]:
		check(keys.has(k), "chave dinâmica ausente: " + k)
	# idiomas realmente carregados
	TranslationServer.set_locale("pt_BR")
	check_eq(tr("BTN_PLAY"), "Jogar", "português ativo")
	TranslationServer.set_locale("en")
	check_eq(tr("BTN_PLAY"), "Play", "inglês ativo")
	Settings.apply()


func _scripts(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var d := DirAccess.open(dir)
	for file in d.get_files():
		if file.ends_with(".gd"):
			out.append(dir + "/" + file)
	for sub in d.get_directories():
		out += _scripts(dir + "/" + sub)
	return out


func test_health_component() -> void:
	var h := HealthComponent.new()
	add_child(h)
	h.setup(50)
	var deaths := [0]
	h.died.connect(func(_s): deaths[0] += 1)
	check_eq(h.apply_damage(20), 20.0, "dano aplicado")
	h.invulnerable = true
	check_eq(h.apply_damage(20), 0.0, "invulnerável não recebe dano")
	h.invulnerable = false
	check_eq(h.heal(100), 20.0, "cura limitada ao máximo")
	check_eq(h.apply_damage(999), 50.0, "dano limitado à vida restante")
	h.apply_damage(10)
	check_eq(deaths[0], 1, "sinal de morte emitido uma única vez")
	check(h.is_dead(), "morto")
	check_eq(h.heal(10), 0.0, "morto não cura")
	h.queue_free()


func test_energy_component() -> void:
	var e := EnergyComponent.new()
	add_child(e)
	e.set_process(false)
	e.setup(100, 10, 1.0)
	check(e.consume(30), "consumo com energia suficiente")
	check(not e.consume(80), "consumo recusado sem energia suficiente")
	check_eq(e.current, 70.0, "energia após consumo")
	e.tick(0.5)
	check_eq(e.current, 70.0, "não recupera antes do atraso")
	e.tick(0.6)
	e.tick(1.0)
	check(e.current > 70.0, "recupera depois do atraso")
	check(not e.drain(1000, 1.0), "drenagem até zerar retorna false")
	check_eq(e.current, 0.0, "energia zerada")
	e.queue_free()


func test_inventory_basic_and_serialization() -> void:
	var inv := Inventory.new()
	inv.apply_loadout(Config.starting_loadout)
	check(inv.has_weapon("pistol"), "equipamento inicial")
	check_eq(inv.equipped, "pistol", "arma equipada inicial")
	check_eq(int(inv.magazines.pistol), int(Config.weapon("pistol").magazine), "pistola começa carregada")
	inv.add("scrap", 5)
	check_eq(inv.remove("scrap", 3), 3, "remove 3")
	check_eq(inv.remove("scrap", 9), 2, "remove só o que existe")
	check(not inv.items.has("scrap"), "item zerado sai da lista")
	inv.add("shotgun", 1)
	check(inv.has_weapon("shotgun"), "item do tipo arma vira arma")
	var copy := Inventory.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	check_eq(copy.to_dict().weapons, inv.to_dict().weapons, "serialização das armas")
	check_eq(copy.count("ammo_pistol"), inv.count("ammo_pistol"), "serialização dos itens")


func test_day_night_cycle() -> void:
	var dn := DayNightCycle.new()
	add_child(dn)
	dn.set_process(false)
	dn.hour = 12.0
	check(not dn.is_night(), "meio-dia é dia")
	check_near(dn.daylight(), 1.0, 0.001, "luz total ao meio-dia")
	dn.hour = 23.0
	check(dn.is_night(), "23h é noite")
	check_near(dn.daylight(), 0.0, 0.001, "sem sol à noite")
	dn.hour = 3.0
	check(dn.is_night(), "3h é noite")
	dn.hour = 6.5
	check(dn.daylight() > 0.0 and dn.daylight() < 1.0, "amanhecer com transição")
	dn.queue_free()


func test_spawn_population_day_vs_night() -> void:
	var sm := SpawnManager.new()
	add_child(sm)
	sm.set_night(false)
	var day := sm.target_population()
	sm.set_night(true)
	var night := sm.target_population()
	check(night > day, "noite tem mais zumbis (%d > %d)" % [night, day])
	check(night <= int(Config.b("spawning.hard_cap")), "respeita o limite máximo")
	check(night >= 20 or Config.b("spawning.max_night") < 20, "meta noturna próxima de 20-40")
	sm.queue_free()


func test_pixel_sprites_have_all_animations() -> void:
	var sheets := []
	var zombie_sheets := {}
	for id in Config.characters:
		sheets.append(Config.characters[id].sheet)
	for id in Config.enemies:
		zombie_sheets[Config.enemies[id].sheet] = true
		for v in Config.enemies[id].get("variants", []):
			zombie_sheets[v] = true
	var new_looks := zombie_sheets.size() - Config.enemies.size()
	check(new_looks >= 10, "pelo menos 10 visuais extras de zumbi (%d)" % new_looks)
	sheets.append_array(zombie_sheets.keys())
	for sheet in sheets:
		var frames := PixelSpriteFactory.get_frames(sheet)
		var anims := ["idle", "walk", "run", "attack", "hurt", "death"]
		if not zombie_sheets.has(sheet):
			anims.append_array(["climb", "swim", "wake"])  # zumbis não escalam nem nadam
		for anim in anims:
			for view in ["front", "back", "side"]:
				var n := "%s_%s" % [anim, view]
				check(frames.has_animation(n) and frames.get_frame_count(n) > 0, "animação %s/%s" % [sheet, n])
		check(PixelSpriteFactory.pixel_size(sheet) > 0.005 and PixelSpriteFactory.pixel_size(sheet) < 0.05, "escala do sprite %s" % sheet)
		check(PixelSpriteFactory.portrait(sheet) != null, "retrato de %s" % sheet)
	check(PixelSpriteFactory.get_frames("marcos") == PixelSpriteFactory.get_frames("marcos"), "SpriteFrames reaproveitado (cache)")
	for t in ["grass", "dirt", "sand", "road", "brick", "wood", "roof_red", "palisade", "water"]:
		check(Materials.texture(t) != null and Materials.texture(t).get_width() == 64, "textura pixel art 64 px: " + t)


func test_audio_placeholders_registered() -> void:
	for id in ["step", "shot_pistol", "shot_shotgun", "shot_rifle", "reload", "zombie_growl", "pickup", "music_day", "music_night", "swing_light", "scream"]:
		check(Audio.streams.has(id), "som registrado: " + id)
		check(Audio.is_placeholder(id), "som provisório identificado: " + id)
	check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "barramentos de música e efeitos separados")
