## Orquestra uma partida: constrói a região, o ambiente, o jogador, a câmera,
## os sistemas (surgimento, morte, missões) e a interface; aplica e captura o
## estado salvo (Session). Não contém regras de combate/IA.
class_name GameWorld
extends Node3D

## Permite testes sem interface/spawn dinâmico.
@export var with_ui := true
@export var dynamic_spawns := true
@export var bake_navigation := true
@export var spawn_fixed := true
@export var autosave := true
## Novo jogo começa num local de acidente diferente do anterior.
@export var random_start := true
## Abertura (vista aérea + personagem se levantando) num novo jogo com interface.
@export var opening := true
## Usa o navmesh pré-calculado (data/navmesh_central.res) — evita calcular no celular.
@export var use_prebaked_navmesh := true

signal built

const NAVMESH_PATH := "res://data/navmesh_central.res"

var region: RegionDemo
var nav_region: NavigationRegion3D
var player: Player
var camera_rig: FollowCamera
var day_night: DayNightCycle
var spawner: SpawnManager
var death_system: DeathSystem
var missions: MissionSystem
var hud: Node
var world_env: WorldEnvironment
var _autosave_left := 60.0
var _death_handled := false
var is_built := false
var batch_stats := [0, 0]
var navmesh_prebaked := false
var _loading: CanvasLayer
var crash_site: CrashSite
var final_objective: FinalObjective
var opening_seq: OpeningSequence


func _ready() -> void:
	if with_ui:
		# tela de carregamento visível antes do trabalho pesado (celular)
		_loading = _make_loading_screen()
		add_child(_loading)
		await get_tree().process_frame
		await get_tree().process_frame
	_build()
	if _loading:
		_loading.queue_free()
	is_built = true
	built.emit()
	if Settings.recovered_from_crash:
		Settings.recovered_from_crash = false
		Events.message("MSG_SAFE_MODE")


func _make_loading_screen() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 50
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	bg.add_child(v)
	var t := UiTheme.label(tr("LOADING"), 40, UiTheme.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var tip := UiTheme.label(tr("LOADING_TIP"), 22)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tip)
	return layer


func _build() -> void:
	add_to_group("save_capture")
	Game.selected_character = Session.character
	_build_environment()
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Region"
	add_child(nav_region)
	region = RegionDemo.new()
	region.build(nav_region)
	if bake_navigation:
		_bake_navmesh()
	# junta as malhas estáticas (milhares de chamadas de desenho viram dezenas)
	batch_stats = StaticBatcher.batch(nav_region)

	player = Player.new()
	player.name = "Player"
	player.setup(Session.character)
	var ps := Session.player_state
	if ps.has("inventory"):
		player.inventory = Inventory.new()
		player.inventory.from_dict(ps.inventory)
	add_child(player)
	player.global_position = region.player_spawn
	if ps.has("position"):
		player.global_position = Vector3(float(ps.position[0]), float(ps.position[1]), float(ps.position[2]))
		player.rotation.y = float(ps.get("yaw", 0.0))
	_place_crash_site(not ps.has("position"))
	_place_objective()
	player.refresh_stats()
	if ps.has("health"):
		player.health.current = clampf(float(ps.health), 1.0, player.health.max_health)
		player.health.changed.emit(player.health.current, player.health.max_health)
	if ps.has("energy"):
		player.energy.current = clampf(float(ps.energy), 0.0, player.energy.max_energy)

	camera_rig = FollowCamera.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.attach(player)
	player.camera_rig = camera_rig

	var zombies := Node3D.new()
	zombies.name = "Zombies"
	add_child(zombies)
	spawner = SpawnManager.new()
	spawner.name = "SpawnManager"
	spawner.player = player
	spawner.container = zombies
	spawner.enabled = dynamic_spawns
	spawner.bounds = AABB(Vector3(-92, -10, -118), Vector3(188, 40, 210))  # Planície Central
	add_child(spawner)
	var new_game := not ps.has("position")
	if spawn_fixed:
		var clear := float(Config.b("spawning.calm_clear_radius", 40.0))
		for fz in region.fixed_zombies:
			# novo jogo: nenhum zumbi fixo colado no local do acidente (exceto o chefe)
			if new_game and crash_site and fz[0] != "colossus" and (fz[1] as Vector3).distance_to(crash_site.global_position) < clear:
				continue
			spawner.spawn(fz[0], fz[1], true)
	if new_game:
		spawner.calm_left = float(Config.b("spawning.calm_seconds", 120.0))

	_apply_pickup_states()
	if Session.world_state.hour >= 0.0:
		day_night.set_hour(Session.world_state.hour)

	death_system = DeathSystem.new()
	death_system.name = "DeathSystem"
	death_system.world = self
	add_child(death_system)
	death_system.restore_deposits()

	missions = MissionSystem.new()
	missions.name = "MissionSystem"
	missions.world = self
	add_child(missions)
	for b in get_tree().get_nodes_in_group("bases"):
		b.activated.connect(func(_b): missions.refresh())
	missions.refresh()

	player.died.connect(_on_player_died)
	Events.enemy_killed.connect(_on_enemy_killed)
	Session.progression.leveled_up.connect(_on_level_up)
	Events.night_state_changed.connect(_on_night_changed)
	_autosave_left = float(Config.b("save.autosave_interval_sec", 60.0))
	if with_ui:
		hud = load("res://scripts/ui/hud.gd").new()
		hud.name = "HUD"
		add_child(hud)
		hud.bind(self)
	_add_vignette()
	var clouds := CloudLayer.new()
	clouds.name = "Clouds"
	clouds.day_night = day_night
	add_child(clouds)
	Audio.play_music("music_day")
	if with_ui and opening and not ps.has("position") and crash_site:
		opening_seq = OpeningSequence.new()
		opening_seq.name = "Opening"
		add_child(opening_seq)
		opening_seq.start(self)


## Vinheta de tela (moldura escura suave), reforça o clima e o "diorama".
## Local do acidente: escolhido num novo jogo (longe do início anterior) e
## reconstruído ao continuar. O jogador começa ao lado dele.
func _place_crash_site(new_game: bool) -> void:
	var ws: WorldState = Session.world_state
	if new_game and random_start and ws.start.is_empty():
		Game.choose_start()  # mundo aberto direto (sem passar pela abertura)
	if ws.start.size() != 3:
		return
	var at := Vector3(float(ws.start[0]), 0.0, float(ws.start[2]))
	at.y = region.height_at(at.x, at.z)
	var rot := fposmod(at.x * 0.37 + at.z * 0.11, TAU)
	crash_site = CrashSite.build(self, at, rot)
	if new_game:
		# ao lado dos destroços, olhando para eles (a câmera vê o carro à frente)
		var p := at + Vector3(0.0, 0.3, 5.0).rotated(Vector3.UP, rot)
		player.global_position = p
		var d := at - p
		player.rotation.y = atan2(-d.x, -d.z)


## Objetivo final do jogo (ponto amarelo no mapa). Alcançá-lo = vitória.
func _place_objective() -> void:
	var id := Session.world_state.objective
	if id == "" or not RegionDemo.OBJECTIVES.has(id):
		return
	var p2: Vector2 = RegionDemo.OBJECTIVES[id]
	final_objective = FinalObjective.build(self, id, Vector3(p2.x, region.height_at(p2.x, p2.y), p2.y))
	final_objective.reached.connect(_on_objective_reached)


func objective_position() -> Variant:
	return final_objective.global_position if final_objective else null


func _on_objective_reached() -> void:
	if Session.world_state.won:
		return
	Session.world_state.won = true
	Events.objective_reached.emit(Session.world_state.objective)
	if autosave:
		SaveSystem.save_game("victory")


func _add_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float v = smoothstep(0.42, 0.85, length(d * vec2(1.25, 1.0)));
	COLOR = vec4(0.02, 0.02, 0.05, v * 0.55);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	rect.material = m
	layer.add_child(rect)
	add_child(layer)


func _exit_tree() -> void:
	if Session.progression.leveled_up.is_connected(_on_level_up):
		Session.progression.leveled_up.disconnect(_on_level_up)


# ------------------------------------------------------------ progressão / morte

func _on_enemy_killed(enemy: Node, killer: Node) -> void:
	if killer != player:
		return
	_drop_loot(enemy)
	var xp := int(enemy.def.get("xp", 0))
	Session.progression.add_xp(xp)
	Session.progression.add_coins(int(enemy.def.get("coins", 0)))
	Events.xp_gained.emit(xp, "kill")


## Zumbi abatido pelo jogador pode deixar um item (data/loot.json, zombie_drop).
func _drop_loot(enemy: Node) -> void:
	var drop := LootTables.zombie_drop(enemy.def.get("category") == "boss")
	if drop.is_empty() or not (enemy is Node3D):
		return
	var pos: Vector3 = (enemy as Node3D).global_position + Vector3(0, 0.1, 0)
	var p := PropFactory.pickup(self, pos, drop, false, 0.0, "")
	p.lifetime = float(Config.loot.zombie_drop.get("lifetime", 90.0))


func _on_level_up(level: int) -> void:
	player.refresh_stats()
	Audio.play("heal", null, 1.2)
	Events.message("MSG_LEVEL_UP", [level])
	for id in Session.progression.cfg().skills:
		if int(Session.progression.skill_def(id).unlock_level) == level:
			Events.message("MSG_SKILL_UNLOCKED", [tr(Session.progression.skill_def(id).name_key)])


func _on_player_died() -> void:
	if _death_handled:
		return
	_death_handled = true
	death_system.on_player_died(player)
	if autosave:
		SaveSystem.save_game("death")


## Renasce na base ativa (ou no início da região).
func respawn_player() -> void:
	death_system.respawn(player)
	_death_handled = false
	if autosave:
		SaveSystem.save_game("respawn")


func respawn_point() -> Vector3:
	for b in get_tree().get_nodes_in_group("bases"):
		if b.is_active():
			return b.respawn_point()
	return region.player_spawn


## Garante um chefe vivo na arena (missão de combate).
func ensure_boss() -> Zombie:
	for z in spawner.active:
		if z.type_id == "colossus" and z.is_alive():
			return z
	return spawner.spawn("colossus", region.boss_spawn, true)


# ------------------------------------------------------------ estado salvo

func _apply_pickup_states() -> void:
	var states: Dictionary = Session.world_state.pickups
	for p in get_tree().get_nodes_in_group("pickups"):
		if p.pickup_id != "" and states.has(p.pickup_id):
			p.set_state(states[p.pickup_id])


## Copia o estado vivo do mundo para a Session (antes de salvar).
func capture_to_session() -> void:
	if player == null:
		return
	var pos := player.global_position
	if not player.is_alive():
		pos = respawn_point()
	Session.player_state = {"position": [pos.x, pos.y, pos.z], "yaw": player.rotation.y,
		"health": maxf(player.health.current, player.health.max_health * 0.25) if not player.is_alive() else player.health.current,
		"energy": player.energy.current, "inventory": player.inventory.to_dict()}
	var states := {}
	for p in get_tree().get_nodes_in_group("pickups"):
		if p.pickup_id != "":
			states[p.pickup_id] = p.get_state()
	Session.world_state.pickups = states
	Session.world_state.hour = day_night.hour


func _process(delta: float) -> void:
	if is_built and player:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var vs := get_viewport().get_visible_rect().size
			var uv := Vector2(0.5, 0.6)
			var mid := player.global_position + Vector3.UP * 0.9
			if not cam.is_position_behind(mid):
				uv = cam.unproject_position(mid) / vs
			Vegetation.update_view(cam.global_position, player.global_position, uv, vs.x / maxf(vs.y, 1.0))
	if not autosave:
		return
	_autosave_left -= delta
	if _autosave_left <= 0.0:
		_autosave_left = float(Config.b("save.autosave_interval_sec", 60.0))
		if player.is_alive():
			SaveSystem.save_game("auto")


func _notification(what: int) -> void:
	if autosave and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		if is_inside_tree() and player:
			SaveSystem.save_game("app_paused")


func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 20.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# visual pixel art 2.5D: brilho suave em luzes e leve correção de cor
	env.glow_enabled = Settings.quality() != "low"
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.fog_sky_affect = 0.4
	env.fog_enabled = true
	env.fog_density = 0.008
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	var q := Settings.quality()
	sun.shadow_enabled = q != "low"
	sun.directional_shadow_max_distance = 50.0 if q == "high" else 30.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == "high" else DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(140.0), 0.0)
	add_child(moon)

	day_night = DayNightCycle.new()
	day_night.name = "DayNight"
	add_child(day_night)
	day_night.setup(sun, moon, env)


func _bake_navmesh() -> void:
	if use_prebaked_navmesh and ResourceLoader.exists(NAVMESH_PATH):
		var pre: NavigationMesh = load(NAVMESH_PATH)
		if pre and int(pre.get_meta("layout_version", -1)) == RegionDemo.LAYOUT_VERSION:
			nav_region.navigation_mesh = pre
			navmesh_prebaked = true
			return
		push_warning("Navmesh pré-calculado desatualizado; calculando agora (rode tools/bake_navmesh).")
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 35.0
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	var b := RegionDemo.BOUNDS
	nm.filter_baking_aabb = AABB(Vector3(b.position.x, -4, b.position.y), Vector3(b.size.x, 14, b.size.y))
	nav_region.navigation_mesh = nm
	nav_region.bake_navigation_mesh(false)
	nm.set_meta("layout_version", RegionDemo.LAYOUT_VERSION)


func _on_night_changed(n: bool) -> void:
	for l in region.lamps:
		l.visible = n
	Audio.play_music("music_night" if n else "music_day")


