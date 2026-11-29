## Orquestra uma partida: constrói a região, o ambiente, o jogador, a câmera,
## o surgimento de zumbis e a interface. Não contém regras de combate/IA.
class_name GameWorld
extends Node3D

## Permite testes sem interface/spawn dinâmico.
@export var with_ui := true
@export var dynamic_spawns := true
@export var bake_navigation := true
@export var spawn_fixed := true

var region: RegionDemo
var nav_region: NavigationRegion3D
var player: Player
var camera_rig: FollowCamera
var day_night: DayNightCycle
var spawner: SpawnManager
var hud: Node
var world_env: WorldEnvironment


func _ready() -> void:
	_build_environment()
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Region"
	add_child(nav_region)
	region = RegionDemo.new()
	region.build(nav_region)
	if bake_navigation:
		_bake_navmesh()

	player = Player.new()
	player.name = "Player"
	player.setup(Game.selected_character)
	add_child(player)
	player.global_position = region.player_spawn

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
	add_child(spawner)
	if spawn_fixed:
		for fz in region.fixed_zombies:
			spawner.spawn(fz[0], fz[1], true)

	Events.night_state_changed.connect(_on_night_changed)
	if with_ui:
		hud = load("res://scripts/ui/hud.gd").new()
		hud.name = "HUD"
		add_child(hud)
		hud.bind(self)
	Audio.play_music("music_day")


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
	env.fog_sky_affect = 0.4
	env.fog_enabled = true
	env.fog_density = 0.008
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = Settings.get_value("quality") != "low"
	sun.directional_shadow_max_distance = 40.0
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
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 35.0
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.filter_baking_aabb = AABB(Vector3(-RegionDemo.HALF, -3, -RegionDemo.HALF), Vector3(RegionDemo.HALF * 2, 10, RegionDemo.HALF * 2))
	nav_region.navigation_mesh = nm
	nav_region.bake_navigation_mesh(false)


func _on_night_changed(n: bool) -> void:
	for l in region.lamps:
		l.visible = n
	Audio.play_music("music_night" if n else "music_day")


## Reinicia após a morte (temporário até o DeathSystem — ver docs/STATUS.md).
func restart() -> void:
	Game.goto(Game.WORLD_SCENE)
