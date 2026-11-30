## Surgimento dinâmico de zumbis (seção 8 / 26).
## - População-alvo maior à noite (balance.json > spawning).
## - Surge fora da visão da câmera, a uma distância segura, sobre a navmesh.
## - Reaproveita zumbis mortos/distantes (object pool) em vez de criar novos.
## - LOD de IA: zumbis distantes pensam com menor frequência e não animam.
class_name SpawnManager
extends Node

signal population_changed(active: int)

var player: Node3D
var container: Node3D
var enabled := true
## Pontos fixos opcionais (ex.: zumbis posicionados no cenário) entram como "fixed".
var active: Array[Zombie] = []
var _pool: Array[Zombie] = []
var _timer := 0.0
var _lod_timer := 0.0
var _cfg: Dictionary
var _rng := RandomNumberGenerator.new()
var _night := false
## Segundos de "início calmo" restantes (novo jogo): população bem menor e zumbis
## surgindo mais longe, para o jogador aprender os controles.
var calm_left := 0.0
var bounds := AABB(Vector3(-90, -10, -90), Vector3(180, 40, 180))


func _ready() -> void:
	_cfg = Config.balance.spawning
	_rng.randomize()
	Events.night_state_changed.connect(func(n): _night = n)


func target_population() -> int:
	var n := mini(int(_cfg.max_night if _night else _cfg.max_day), int(_cfg.hard_cap))
	if calm_left > 0.0:
		n = maxi(1, int(n * float(Config.b("spawning.calm_population_mult", 0.25))))
	return n


func set_night(n: bool) -> void:
	_night = n


## Cria (ou reaproveita) um zumbi do tipo dado na posição.
func spawn(type_id: String, pos: Vector3, fixed := false) -> Zombie:
	var z: Zombie
	if _pool.size() > 0:
		z = _pool.pop_back()
		z.visible = true
		z.process_mode = Node.PROCESS_MODE_INHERIT
		z.setup(type_id, pos)
	else:
		z = Zombie.new()
		z.type_id = type_id
		z.def = Config.enemy(type_id)
		container.add_child(z)
		z.setup(type_id, pos)
		z.despawn_requested.connect(_recycle)
	z.set_meta("fixed", fixed)
	active.append(z)
	population_changed.emit(active.size())
	return z


func _recycle(z: Zombie) -> void:
	active.erase(z)
	z.visible = false
	z.process_mode = Node.PROCESS_MODE_DISABLED
	z.global_position = Vector3(0, -500, 0)
	_pool.append(z)
	population_changed.emit(active.size())


func alive_count() -> int:
	var n := 0
	for z in active:
		if z.is_alive():
			n += 1
	return n


func pooled_count() -> int:
	return _pool.size()


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_lod_timer -= delta
	if _lod_timer <= 0.0:
		_lod_timer = 0.5
		_update_lod_and_despawn()
	calm_left = maxf(calm_left - delta, 0.0)
	if not enabled:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = float(_cfg.spawn_interval)
		if alive_count() < target_population():
			var p := find_spawn_point()
			if p != Vector3.INF:
				spawn(pick_type(), p)


func pick_type() -> String:
	var weights: Dictionary = _cfg.weights_night if _night else _cfg.weights_day
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var r := _rng.randf() * total
	for k in weights:
		r -= float(weights[k])
		if r <= 0.0:
			return k
	return weights.keys()[0]


## Ponto válido: anel ao redor do jogador, preferindo atrás da câmera, projetado na navmesh.
func find_spawn_point() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var cam_fwd := Vector3.FORWARD
	if cam:
		cam_fwd = -cam.global_transform.basis.z
		cam_fwd.y = 0.0
		cam_fwd = cam_fwd.normalized()
	var map: RID = player.get_world_3d().navigation_map
	for attempt in 12:
		var a := _rng.randf() * TAU
		var dmin := float(_cfg.spawn_min_dist) + (15.0 if calm_left > 0.0 else 0.0)
		var d := _rng.randf_range(dmin, maxf(dmin + 5.0, float(_cfg.spawn_max_dist)))
		var off := Vector3(cos(a), 0.0, sin(a))
		if cam and off.dot(cam_fwd) > 0.35 and attempt < 9:
			continue  # dentro do campo de visão: tenta outro
		var p := player.global_position + off * d
		if NavigationServer3D.map_get_iteration_id(map) > 0:
			var q := NavigationServer3D.map_get_closest_point(map, p)
			if q.distance_to(p) > 3.0:
				continue
			p = q
		if not bounds.has_point(p) or in_safe_zone(p):
			continue
		return p
	return Vector3.INF


## Bases ativas são zonas seguras: nada surge dentro do raio delas.
func in_safe_zone(p: Vector3) -> bool:
	for b in get_tree().get_nodes_in_group("bases"):
		if b.safe_radius() > 0.0 and b.global_position.distance_to(p) < b.safe_radius():
			return true
	return false


func _update_lod_and_despawn() -> void:
	var ppos := player.global_position
	var far: float = _cfg.ai_far_dist
	var despawn: float = _cfg.despawn_dist
	for z: Zombie in active.duplicate():
		var d := z.global_position.distance_to(ppos)
		if d > despawn and not z.get_meta("fixed", false) and z.state != Zombie.State.CHASE and z.objective == null:
			_recycle(z)
			continue
		var is_far := d > far
		z.ai_tick = float(_cfg.ai_far_tick) if is_far else float(_cfg.ai_near_tick)
		z.visual.set_paused(is_far)
