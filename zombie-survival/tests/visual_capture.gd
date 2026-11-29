## Gera capturas de tela para validação visual (requer display: xvfb-run).
## Uso: godot --path . res://scenes/tests/visual_capture.tscn -- <pasta_saida>
extends Node

var out_dir := "user://captures"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Settings.values.language = "pt_BR"
	Settings.apply()
	await _menus()
	await _world()
	get_tree().quit()


func _shot(name: String, frames := 8) -> void:
	for i in frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("captura: ", name)


func _menus() -> void:
	var t: Node = load("res://scenes/ui/title_screen.tscn").instantiate()
	add_child(t)
	await _shot("01_titulo")
	t.queue_free()
	var c: Node = load("res://scenes/ui/character_select.tscn").instantiate()
	add_child(c)
	await _shot("02_selecao")
	c.queue_free()


func _world() -> void:
	Game.selected_character = "rafa"
	var w: GameWorld = load("res://scenes/world/demo_region.tscn").instantiate()
	w.dynamic_spawns = false
	add_child(w)
	await get_tree().process_frame
	w.day_night.paused = true
	var p := w.player
	# cena demonstrativa: personagem, zumbi, ambiente externo, estrutura acessível
	p.global_position = Vector3(-8, 0.1, 22)
	p.rotation.y = 0.0
	var z := w.spawner.spawn("walker", Vector3(-6.5, 0.1, 15.5), true)
	z.set_physics_process(false)
	z.rotation.y = PI
	var z2 := w.spawner.spawn("brute", Vector3(-11, 0.1, 15), true)
	z2.set_physics_process(false)
	z2.rotation.y = PI * 0.8
	w.camera_rig.yaw = 0.0
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	w.day_night.set_hour(10.0)
	await _shot("03_dia_casa", 20)
	w.day_night.set_hour(17.8)
	await _shot("04_entardecer", 8)
	w.day_night.set_hour(22.0)
	Events.night_state_changed.emit(true)
	await _shot("05_noite", 8)
	# lado: zumbis e personagem de perfil / frente
	w.day_night.set_hour(11.0)
	Events.night_state_changed.emit(false)
	p.global_position = Vector3(2, 0.1, 12)
	p.rotation.y = -PI / 2
	var z3 := w.spawner.spawn("runner", Vector3(5, 0.1, 9), true)
	z3.set_physics_process(false)
	var z4 := w.spawner.spawn("screamer", Vector3(-1, 0.1, 8), true)
	z4.set_physics_process(false)
	z4.rotation.y = PI / 2
	w.camera_rig.yaw = 0.35
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	await _shot("06_contêiner_zumbis", 20)
	# lago e chefe
	p.global_position = Vector3(22, 0.1, 34)
	w.camera_rig.yaw = 0.3
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	await _shot("07_lago", 20)
	p.global_position = Vector3(58, 0.1, 44)
	w.camera_rig.yaw = PI
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	await _shot("08_chefe", 20)
	# combate: disparo com traçante e marcador de alvo, ao entardecer
	w.day_night.set_hour(18.3)
	p.global_position = Vector3(-60, 0.1, -5)
	p.rotation.y = 0.0
	var target := w.spawner.spawn("runner", Vector3(-59, 0.1, -12), true)
	target.set_physics_process(false)
	face_to(target, p.global_position)
	w.camera_rig.yaw = 0.0
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	for i in 15:
		await get_tree().process_frame
	p.weapons.try_attack()
	await _shot("09_combate", 1)
	w.hud.open_inventory()
	await _shot("10_inventario", 6)
	w.hud.close_overlay()
	# base, mapa, missões, morte e recuperação
	w.autosave = false
	p.inventory.add("scrap", 12)
	p.inventory.add("cloth", 4)
	p.inventory.add("gunpowder", 2)
	Session.progression.add_coins(60)
	Session.progression.add_xp(150)
	w.region.base.activate(p)
	Session.world_state.discover("house")
	Session.world_state.discover("station")
	w.day_night.set_hour(15.0)
	p.global_position = w.region.base.global_position + Vector3(2, 0.1, 6)
	w.camera_rig.yaw = 0.0
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	await _shot("11_hud_base", 20)
	w.hud.open_base(w.region.base)
	await _shot("12_base_loja", 6)
	var bp: BasePanel = w.hud._overlay
	bp.tabs.current_tab = 2
	await _shot("13_base_oficina", 4)
	w.hud.close_overlay()
	w.hud.open_map()
	await _shot("14_mapa", 6)
	w.hud.close_overlay()
	w.hud.open_missions()
	await _shot("15_missoes", 6)
	w.hud.close_overlay()
	p.global_position = Vector3(-40, 0.1, 20)
	p.take_damage(99999)
	await get_tree().create_timer(2.0).timeout
	await _shot("16_morte", 4)
	w.respawn_player()
	var dep: Node = get_tree().get_nodes_in_group("deposits")[0]
	p.global_position = dep.global_position + Vector3(0, 0.1, 5)
	w.camera_rig.yaw = 0.0
	w.camera_rig.global_position = p.global_position + Vector3.UP * 2.4
	await _shot("17_deposito", 20)
	w.hud.open_recovery(dep)
	await _shot("18_recuperacao", 6)


func face_to(n: Node3D, pos: Vector3) -> void:
	var d := pos - n.global_position
	n.rotation.y = atan2(-d.x, -d.z)
	n.visual.facing = -n.global_transform.basis.z
