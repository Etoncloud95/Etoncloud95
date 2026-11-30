## Integração de interface: telas, HUD, controles de toque, inventário, pausa, morte.
extends TestSuite


func after_each() -> void:
	await free_world()


func test_title_and_character_select_build() -> void:
	for path in ["res://scenes/ui/title_screen.tscn", "res://scenes/ui/character_select.tscn"]:
		var s: Control = load(path).instantiate()
		add_child(s)
		await get_tree().process_frame
		check(s.get_child_count() > 0, "tela construída: " + path)
		s.queue_free()
	var sel: Control = load("res://scenes/ui/character_select.tscn").instantiate()
	add_child(sel)
	await get_tree().process_frame
	var buttons := sel.find_children("*", "Button", true, false)
	check(buttons.size() >= 4, "três botões 'Escolher' + Voltar")
	sel.queue_free()


func test_character_choice_reaches_player() -> void:
	Session.new_game("clara", "normal")
	world = load("res://scenes/world/demo_region.tscn").instantiate()
	world.autosave = false
	world.with_ui = false
	world.dynamic_spawns = false
	world.spawn_fixed = false
	add_child(world)
	if not world.is_built:
		await world.built
	await wait_physics(2)
	check_eq(world.player.character_id, "clara", "personagem escolhido é o jogado")


func test_opening_new_game_and_random_start() -> void:
	var saved_last: Variant = Settings.get_value("last_start")
	var saved_hist: Variant = Settings.get_value("start_history")
	Settings.values.last_start = [8.0, 26.0]
	Settings.values.start_history = []
	Session.new_game("toro", "normal")
	world = load("res://scenes/world/demo_region.tscn").instantiate()
	world.autosave = false
	world.dynamic_spawns = false
	world.spawn_fixed = false
	add_child(world)
	if not world.is_built:
		await world.built
	var p: Player = world.player
	check(world.crash_site != null, "local do acidente criado")
	var cs: Vector3 = world.crash_site.global_position
	check(p.global_position.distance_to(cs) < 6.0, "jogador começa ao lado dos destroços (%.1f m)" % p.global_position.distance_to(cs))
	check(Vector2(cs.x, cs.z).distance_to(Vector2(8, 26)) >= RegionDemo.START_MIN_DIST, "longe do início anterior")
	check_eq(Session.world_state.start.size(), 3, "início salvo no mundo")
	var ls: Array = Settings.get_value("last_start")
	check(ls.size() == 2 and is_equal_approx(float(ls[0]), cs.x), "início lembrado para o próximo jogo")
	check(world.opening_seq != null and not world.hud.visible, "abertura em andamento, interface escondida")
	var obj := Session.world_state.objective
	check(RegionDemo.OBJECTIVES.has(obj) and world.final_objective != null, "objetivo final sorteado e colocado (%s)" % obj)
	check(Vector2(world.final_objective.global_position.x, world.final_objective.global_position.z).distance_to(Vector2(cs.x, cs.z)) >= RegionDemo.OBJECTIVE_MIN_DIST, "objetivo longe do início")
	check(world.objective_position() is Vector3, "objetivo aparece no mapa")
	for i in 10:
		check(RegionDemo.choose_objective(Vector2(cs.x, cs.z), obj) != obj, "próximo jogo tem outro objetivo")
	check(p.input_override is Dictionary and p.health.invulnerable, "sem controle e invulnerável na abertura")
	await wait_seconds(OpeningSequence.HOLD + OpeningSequence.GLIDE + 0.3)
	check_eq(p.visual.state, "wake", "personagem se levantando")
	await wait_seconds(OpeningSequence.WAKE + 0.3)
	check(not is_instance_valid(world.opening_seq), "abertura terminou")
	check(p.input_override == null and not p.health.invulnerable, "controle devolvido")
	check(world.hud.visible and world.camera_rig.camera.current, "interface e câmera do jogo de volta")
	# chegar ao objetivo final = vitória
	place(p, world.final_objective.global_position + Vector3(0, 0.3, 0))
	await wait_physics(4)
	check(Session.world_state.won, "chegou ao objetivo: jogo zerado")
	await get_tree().process_frame
	check(world.hud._won_panel != null and get_tree().paused, "tela de vitória")
	get_tree().paused = false
	# próximos jogos: área diferente das últimas e longe do anterior
	var hist: Array = []
	var prev := Vector2(cs.x, cs.z)
	for i in 14:
		var st := RegionDemo.choose_start(hist, prev)
		check(not hist.slice(maxi(0, hist.size() - RegionDemo.START_HISTORY)).has(st.area), "área nova (%s, últimas %s)" % [st.area, hist])
		check((st.pos as Vector2).distance_to(prev) >= 40.0, "novo início longe do anterior (%.0f m)" % (st.pos as Vector2).distance_to(prev))
		hist.append(st.area)
		prev = st.pos
	# 7 jogos seguidos: 7 áreas diferentes (só repete depois de passar por todas)
	var seen := {}
	var h2: Array = []
	for i in RegionDemo.START_AREAS.size():
		var st2 := RegionDemo.choose_start(h2)
		seen[st2.area] = true
		h2.append(st2.area)
	check_eq(seen.size(), RegionDemo.START_AREAS.size(), "passa por todas as áreas antes de repetir")
	var bad := []
	for a in RegionDemo.START_AREAS:
		for sp in RegionDemo.START_AREAS[a]:
			if not world.region._free(Vector3(sp.x, 0, sp.y), 4.0):
				bad.append(sp)
	check(bad.is_empty(), "todos os pontos de início são livres (construções, rio, base): bloqueados %s" % [bad])
	Settings.values.last_start = saved_last
	Settings.values.start_history = saved_hist
	Settings.save_settings()


func test_intro_cutscene_and_menu_music() -> void:
	check(Audio.streams.has("music_menu"), "música do menu existe")
	var intro: Control = load("res://scenes/ui/intro.tscn").instantiate()
	add_child(intro)
	await get_tree().process_frame
	await get_tree().process_frame
	check_eq(intro._text.text, tr("INTRO_1"), "primeira frase da abertura")
	var fit: Rect2 = intro._fit()
	check(intro._map.size.distance_to(fit.size) < 1.0, "mostra o mapa inteiro durante a história")
	intro._t = intro.LINES.size() * intro.LINE_TIME + intro.ZOOM_TIME
	await get_tree().process_frame
	check(intro._map.size.x > fit.size.x * 3.0, "zoom no fim")
	check(intro.marker_pos().distance_to(intro.size / 2.0) < 4.0, "local de início no centro da tela")
	intro.set_process(false)
	check_eq(Audio._music.stream, Audio.streams["music_menu"], "música do menu tocando")
	intro.queue_free()
	await get_tree().process_frame


func test_hud_updates_and_touch_buttons() -> void:
	await make_world(true)
	var hud: Hud = world.hud
	check(hud.touch.visible, "controles de toque visíveis")
	world.player.health.apply_damage(30)
	await get_tree().process_frame
	check(hud._health_text.text.begins_with("70"), "barra de vida atualizada (%s)" % hud._health_text.text)
	check(hud._ammo_label.text.begins_with("12"), "munição exibida (%s)" % hud._ammo_label.text)
	# Toque no botão ATACAR. Obs.: no modo headless o Godot não entrega eventos de
	# toque injetados à janela, então chamamos o mesmo tratador que _input() usa.
	var tc := hud.touch
	var b: Array = TouchControls.BUTTONS[0]
	tc._touch(3, tc.button_center(b), true)
	await get_tree().process_frame
	check(Input.is_action_pressed("attack"), "botão de toque ATACAR pressiona a ação")
	tc._touch(3, tc.button_center(b), false)
	check(not Input.is_action_pressed("attack"), "soltar o botão libera a ação")
	# joystick flutuante (metade esquerda)
	var base := Vector2(200, tc.get_viewport_rect().size.y - 200)
	tc._touch(4, base, true)
	tc._drag(4, base + Vector2(0, -50), Vector2(0, -50))
	tc._drag(4, base + Vector2(0, -120), Vector2(0, -70))
	check(Input.get_action_strength("move_forward") > 0.8, "joystick move para frente")
	tc._touch(4, base, false)
	check(Input.get_action_strength("move_forward") == 0.0, "soltar joystick para")
	# controles enxutos: sem mirar/correr/recarregar; USAR só com algo por perto
	check(TouchControls.button_def("aim").is_empty() and TouchControls.button_def("reload").is_empty(), "sem botões de mirar e recarregar")
	var runb: Array = TouchControls.button_def("run")
	check(not runb.is_empty(), "botão CORRER próprio")
	tc._touch(7, tc.button_center(runb), true)
	tc._touch(7, tc.button_center(runb), false)
	world.player.input_override = null
	await wait_physics(2)
	check(world.player.running, "CORRER liga a corrida")
	tc._touch(7, tc.button_center(runb), true)
	tc._touch(7, tc.button_center(runb), false)
	await wait_physics(2)
	check(not world.player.running, "CORRER de novo desliga")
	check(not tc.is_shown("interact") and not tc.is_shown("skill"), "USAR e HABIL. escondidos sem uso")
	tc.highlight["interact"] = true
	check(tc.is_shown("interact"), "USAR aparece perto de algo interagível")
	tc.highlight["interact"] = false
	# arrasto à direita gira a câmera
	var yaw0 := world.camera_rig.yaw
	tc._touch(5, Vector2(tc.get_viewport_rect().size.x * 0.6, 200), true)
	tc._drag(5, Vector2(tc.get_viewport_rect().size.x * 0.6 + 80, 200), Vector2(80, 0))
	tc._touch(5, Vector2.ZERO, false)
	check(absf(world.camera_rig.yaw - yaw0) > 0.1, "arrasto à direita gira a câmera")
	# habilidade bloqueada não aciona a ação
	var skill: Array = TouchControls.button_def("skill")
	tc._touch(6, tc.button_center(skill), true)
	check(not Input.is_action_pressed("skill"), "habilidade bloqueada não dispara")
	tc._touch(6, tc.button_center(skill), false)


func test_guide_tips_and_damage_direction() -> void:
	await make_world(true)
	var hud: Hud = world.hud
	var b: Base = world.region.base
	place(world.player, Vector3(-72, 0.2, 18))
	await wait_physics(2)
	await get_tree().process_frame
	check(hud.guide_visible, "seta até a Base Segura com a base inativa e longe")
	place(world.player, b.global_position + Vector3(3, 0, 3))
	await get_tree().process_frame
	check(not hud.guide_visible, "seta some perto da base")
	Session.world_state.tips_done = false
	hud.start_tips()
	await wait_seconds(1.0)
	check(hud._tip_panel.visible and hud._tip_label.text == tr("TIP_MOVE"), "primeira dica aparece")
	# dano vindo da direita da câmera: indicador à direita
	var cam := get_viewport().get_camera_3d()
	var right := cam.global_transform.basis.x
	Events.player_hit_from.emit(world.player.global_position + right * 5.0)
	await get_tree().process_frame
	check(hud._hits.size() == 1 and absf(hud._hits[0][0] - PI / 2.0) < 0.3, "indicador de dano aponta para a direita (%s)" % [hud._hits])
	check(UiIcons.get_icon("btn_attack") != null and UiIcons.item("ammo_pistol") != null, "ícones carregam")
	for id in Config.weapons:
		check(UiIcons.get_icon(id) != null, "ícone da arma " + id)
	for id in Config.items:
		check(UiIcons.item(id) != null, "ícone do item " + id)


func test_inventory_pause_and_settings_menus() -> void:
	await make_world(true)
	var hud: Hud = world.hud
	hud.open_inventory()
	await get_tree().process_frame
	check(get_tree().paused, "inventário pausa o jogo")
	var inv: InventoryPanel = hud._overlay
	check(inv._list.get_child_count() >= 4, "itens listados")
	inv._show("bandage")
	check(inv._desc.text != "", "descrição exibida")
	world.player.health.apply_damage(30)
	var hp := world.player.health.current
	(inv._actions.get_child(0) as Button).pressed.emit()
	check(world.player.health.current > hp, "botão Usar consome bandagem")
	world.player.inventory.add("knife")
	inv._show("knife")
	await get_tree().process_frame
	var equip := inv._actions.get_child(inv._actions.get_child_count() - 1) as Button
	equip.pressed.emit()
	check_eq(world.player.weapons.current_id(), "knife", "botão Equipar troca arma")
	hud.close_overlay()
	check(not get_tree().paused, "fechar despausa")
	hud.open_pause()
	check(get_tree().paused, "pausa")
	hud.open_settings()
	await get_tree().process_frame
	check(hud._overlay is SettingsPanel, "painel de configurações abre")
	var old_lang: String = Settings.get_value("language")
	Settings.set_value("language", "en")
	check_eq(tr("BTN_PLAY"), "Play", "idioma alterado para inglês")
	Settings.set_value("language", old_lang)
	hud.close_overlay()


func test_interaction_prompt_and_death_screen() -> void:
	await make_world(true)
	var hud: Hud = world.hud
	var crate: Pickup
	for n in get_tree().get_nodes_in_group("pickups"):
		if n.pickup_id == "house_crate":
			crate = n
	place(world.player, crate.global_position + Vector3(1.0, 0.1, 0))
	await wait_physics(5)
	check(hud._prompt.text.contains(tr("PROMPT_SEARCH")), "aviso de interação (%s)" % hud._prompt.text)
	world.player.take_damage(9999)
	await wait_seconds(2.0)
	check(hud._death != null, "tela de morte exibida")
	check(not hud.touch.visible, "controles ocultos na morte")


func test_reposition_touch_buttons() -> void:
	await make_world(true)
	var hud: Hud = world.hud
	var tc := hud.touch
	var b: Array = TouchControls.BUTTONS[0]
	var old := tc.button_center(b)
	hud.start_controls_edit()
	check(tc.edit_mode and get_tree().paused, "modo de edição ativo")
	tc._touch(1, old, true)
	tc._drag(1, old + Vector2(-300, -100), Vector2(-300, -100))
	tc._touch(1, old + Vector2(-300, -100), false)
	check(tc.button_center(b).distance_to(old + Vector2(-300, -100)) < 2.0, "botão movido")
	check(not Input.is_action_pressed("attack"), "editar não dispara a ação")
	check(Settings.get_value("button_offsets").has("attack"), "posição salva nas configurações")
	tc.reset_layout()
	check(tc.button_center(b).distance_to(old) < 2.0, "restaurar posições padrão")
	tc.edit_mode = false
	get_tree().paused = false
