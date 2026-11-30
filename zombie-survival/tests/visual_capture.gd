## Gera capturas de tela para validação visual (requer display: xvfb-run).
## Uso: godot --path . res://scenes/tests/visual_capture.tscn -- <pasta_saida> [rápido]
extends Node

var out_dir := "user://captures"
var w: GameWorld


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Settings.values.language = "pt_BR"
	Settings.values.quality = "high"
	Settings.apply()
	SaveSystem.slot = "capture"
	await _menus()
	await _world()
	get_tree().quit()


func _shot(name: String, frames := 8) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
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
	Session.new_game("marcos", "normal")
	Session.world_state.start = [-84.0, 0.0, 74.0]
	var intro: Control = load("res://scenes/ui/intro.tscn").instantiate()
	add_child(intro)
	intro._t = 4.0
	await _shot("01b_historia", 6)
	intro._t = intro.LINES.size() * intro.LINE_TIME + intro.ZOOM_TIME
	await _shot("01c_historia_zoom", 3)
	intro.set_process(false)
	intro.queue_free()


func _cam(pos: Vector3, yaw: float, hour: float) -> void:
	var p := w.player
	p.global_position = pos
	p.rotation.y = yaw
	p.visual.facing = -p.global_transform.basis.z
	w.camera_rig.yaw = yaw
	w.camera_rig._manual_hold = 999.0
	w.camera_rig.global_position = pos + Vector3.UP * 2.2
	w.day_night.set_hour(hour)
	Events.night_state_changed.emit(w.day_night.is_night())


func _zombie(type: String, pos: Vector3, look_at: Vector3) -> Zombie:
	var z := w.spawner.spawn(type, pos, true)
	z.set_physics_process(false)
	var d := look_at - pos
	z.rotation.y = atan2(-d.x, -d.z)
	z.visual.facing = -z.global_transform.basis.z
	z.visual.play("walk")
	return z


func _world() -> void:
	# abertura: vista aérea, descida e personagem se levantando nos destroços
	Session.new_game("marcos", "normal")
	w = load("res://scenes/world/demo_region.tscn").instantiate()
	w.dynamic_spawns = false
	w.spawn_fixed = false
	w.autosave = false
	add_child(w)
	if not w.is_built:
		await w.built
	await _shot("12_abertura_aerea", 30)
	await _shot("13_abertura_descida", int(OpeningSequence.GLIDE * 0.6 * 60))
	await _shot("14_acidente_acordando", int(OpeningSequence.GLIDE * 0.4 * 60 + 50))
	await _shot("15_acidente_jogo", int(OpeningSequence.WAKE * 60 + 30))
	w.queue_free()
	await get_tree().process_frame
	Session.new_game("marcos", "normal")
	w = load("res://scenes/world/demo_region.tscn").instantiate()
	w.opening = false
	w.random_start = false
	w.dynamic_spawns = false
	w.spawn_fixed = false
	w.autosave = false
	add_child(w)
	if not w.is_built:
		await w.built
	await get_tree().process_frame
	w.day_night.paused = true
	# 1) chegando à Base Segura pela estrada (dia)
	_cam(Vector3(8, 0.1, 22), 0.0, 10.0)
	_zombie("walker", Vector3(4, 0.1, 15), Vector3(8, 0, 22))
	_zombie("runner", Vector3(13, 0.1, 13), Vector3(8, 0, 22))
	await _shot("03_base_dia", 30)
	# 2) dentro da base
	_cam(Vector3(8, 0.1, 2), 0.25, 15.5)
	await _shot("04_base_interior", 20)
	# 3) fazenda oeste
	_cam(Vector3(-46, 0.1, -44), 0.5, 9.0)
	_zombie("brute", Vector3(-52, 0.1, -54), Vector3(-46, 0, -44))
	await _shot("05_fazenda", 25)
	# 4) subúrbio
	_cam(Vector3(-55, 0.1, 30), PI, 17.6)
	_zombie("walker", Vector3(-53, 0.1, 40), Vector3(-55, 0, 30))
	_zombie("screamer", Vector3(-58, 0.1, 44), Vector3(-55, 0, 30))
	await _shot("06_suburbio_entardecer", 25)
	# 5) floresta e lago (zona de horda) com o Brutamontes
	_cam(Vector3(84, 0.1, -60), 0.3, 12.0)
	_zombie("colossus", Vector3(76, 0.1, -72), Vector3(84, 0, -60))
	await _shot("07_lago_brutamontes", 30)
	# 6) noite na estrada
	_cam(Vector3(-8, 0.1, 22), 0.6, 22.0)
	_zombie("walker", Vector3(-12, 0.1, 13), Vector3(-8, 0, 22))
	_zombie("brute", Vector3(-4, 0.1, 12), Vector3(-8, 0, 22))
	await _shot("08_noite", 25)
	# 7) personagens jogáveis lado a lado
	for id in ["clara", "toro"]:
		var npc := PixelCharacter.new()
		w.add_child(npc)
		npc.setup(Config.characters[id].sheet)
		npc.global_position = Vector3(-70 + (1.6 if id == "clara" else -1.6), 0, 18)
		npc.facing = Vector3(0, 0, 1)
	_cam(Vector3(-70, 0.1, 18), PI, 11.0)
	w.player.visual.facing = Vector3(0, 0, 1)
	w.camera_rig.global_position = Vector3(-70, 2.2, 18)
	await _shot("09_personagens", 25)
	# 8) combate
	_cam(Vector3(-70, 0.1, 18), 0.0, 13.0)
	var target := _zombie("walker", Vector3(-69, 0.1, 11), Vector3(-70, 0, 18))
	for i in 10:
		await get_tree().process_frame
	w.player.weapons.try_attack()
	await _shot("10_combate", 1)
	target.take_damage(1)
	# 9) mapa
	if w.hud:
		w.hud.open_map()
		await _shot("11_mapa", 8)
		w.hud.close_overlay()
