## Zumbi com máquina de estados (seção 8).
## PATROL -> (vê jogador) CHASE -> ATTACK ; (ouve ruído) INVESTIGATE ;
## (perde de vista) SEARCH -> PATROL. Tipos e parâmetros em data/enemies.json.
## Especiais: "screamer" grita e atrai outros zumbis; "colossus" (chefe) faz investidas.
class_name Zombie
extends CharacterBody3D

signal state_changed(new_state: int)
signal killed(zombie: Zombie)
signal despawn_requested(zombie: Zombie)

enum State { PATROL, INVESTIGATE, CHASE, ATTACK, SEARCH, CHARGE, ASSAULT, DEAD }
const STATE_NAMES := ["PATROL", "INVESTIGATE", "CHASE", "ATTACK", "SEARCH", "CHARGE", "ASSAULT", "DEAD"]

var type_id := "walker"
var def: Dictionary = {}
var state: int = State.PATROL
var health: HealthComponent
var visual: PixelCharacter
var agent: NavigationAgent3D
var radius := 0.4
var home := Vector3.ZERO
var patrol_radius := 10.0
## Tick de IA (segundos). O SpawnManager aumenta para zumbis distantes (LOD).
var ai_tick := 0.1
var target: Node3D = null  # jogador
## Objetivo de horda (ex.: gerador da base). Sem estímulo, o zumbi vai atacá-lo (ASSAULT).
var objective: Node3D = null
var _attack_target: Node3D = null

var _shape: CollisionShape3D
var _tick_left := 0.0
var _move_target := Vector3.ZERO
var _has_move_target := false
var _wait := 0.0
var _arrived := false  # chegou ao destino em INVESTIGATE/SEARCH e está "olhando em volta"
var _last_seen_pos := Vector3.ZERO
var _since_seen := 0.0
var _attack_cd := 0.0
var _windup := -1.0
var _scream_cd := 0.0
var _charge_cd := 0.0
var _charge_left := 0.0
var _charge_dir := Vector3.ZERO
var _charge_hit := false
var _dead_time := 0.0
var _growl_cd := 0.0
var _rng := RandomNumberGenerator.new()
## Folha de sprites em uso (uma das variações visuais do tipo).
var sheet_id := ""
var _stuck_t := 0.0
var _stuck_from := Vector3.ZERO
var _unstick_t := 0.0
var _unstick_dir := Vector3.ZERO
var _gravity := 22.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_rng.randomize()
	_shape = CollisionShape3D.new()
	_shape.shape = CapsuleShape3D.new()
	add_child(_shape)
	health = HealthComponent.new()
	health.name = "Health"
	add_child(health)
	health.died.connect(_on_died)
	visual = PixelCharacter.new()
	add_child(visual)
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.8
	agent.target_desired_distance = 0.8
	agent.path_max_distance = 3.0
	add_child(agent)
	Events.noise_emitted.connect(_on_noise)
	if def.is_empty():
		setup(type_id)


## Configura (ou reconfigura, ao reaproveitar do pool) o tipo de zumbi.
func setup(id: String, spawn_pos: Variant = null) -> void:
	type_id = id
	def = Config.enemy(id)
	if def.is_empty():
		push_error("Zombie: tipo desconhecido " + id)
		return
	if not is_inside_tree():
		return
	var sc := float(def.get("scale", 1.0))
	radius = 0.38 * sc
	var cap: CapsuleShape3D = _shape.shape
	cap.radius = radius
	cap.height = 1.7 * sc
	_shape.position.y = 0.85 * sc
	_shape.disabled = false
	# visual sorteado entre as variações do tipo (roupas diferentes, mesmo comportamento)
	sheet_id = String(def.sheet)
	var variants: Array = def.get("variants", [])
	if not variants.is_empty():
		sheet_id = String(variants[_rng.randi_range(0, variants.size() - 1)])
	if visual.sprite == null:
		visual.setup(sheet_id, sc)
	else:
		visual.set_sheet(sheet_id, sc)
		visual.reset_state()
	health.setup(float(def.health))
	health.invulnerable = false
	agent.radius = radius
	if spawn_pos is Vector3:
		global_position = spawn_pos
	home = global_position
	# reaproveitado do pool: descarta o caminho antigo (calculado em outro lugar)
	_has_move_target = false
	if agent.is_inside_tree():
		agent.target_position = global_position
	_stuck_t = 0.0
	_unstick_t = 0.0
	_gravity = Config.b("player.gravity", 22.0)
	_scream_cd = 0.0
	_charge_cd = float(def.get("charge_cooldown", 0.0)) * 0.5
	_attack_cd = 0.0
	_windup = -1.0
	_dead_time = 0.0
	objective = null
	_attack_target = null
	velocity = Vector3.ZERO
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	_set_state(State.PATROL)


func is_alive() -> bool:
	return state != State.DEAD and health != null and not health.is_dead()


func get_aim_point() -> Vector3:
	return global_position + Vector3(0, 1.0 * float(def.get("scale", 1.0)), 0)


func _find_player() -> Node3D:
	if target and is_instance_valid(target):
		return target
	target = get_tree().get_first_node_in_group("player")
	return target


# ------------------------------------------------------------------ percepção

## Visão: alcance + cone + linha de visão; muito perto = percepção automática.
func can_see(p: Node3D) -> bool:
	if p == null or not p.has_method("is_alive") or not p.is_alive():
		return false
	var to := p.global_position - global_position
	var dist := to.length()
	var vision := float(def.vision_range)
	if _is_night():
		vision *= 0.75  # noite reduz visibilidade (mas há mais zumbis)
	if dist > vision:
		return false
	if dist > float(def.close_awareness):
		var fwd := -global_transform.basis.z
		var flat := Vector3(to.x, 0.0, to.z).normalized()
		if rad_to_deg(fwd.angle_to(flat)) > float(def.vision_angle_deg) * 0.5:
			return false
	var space := get_world_3d().direct_space_state
	return AutoAim.has_line_of_sight(space, get_aim_point(), p.global_position + Vector3(0, 1.2, 0), [self, p])


func _is_night() -> bool:
	var dn := get_tree().get_first_node_in_group("day_night")
	return dn != null and dn.is_night()


func _on_noise(pos: Vector3, noise_radius: float, source: Node) -> void:
	if state in [State.DEAD, State.CHASE, State.ATTACK, State.CHARGE, State.ASSAULT] or source == self:
		return
	if global_position.distance_to(pos) <= noise_radius * float(def.get("hearing_mult", 1.0)):
		_last_seen_pos = pos
		_go_to(pos)
		_set_state(State.INVESTIGATE)


# ------------------------------------------------------------------ loop

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_dead_time += delta
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= _gravity * delta
		move_and_slide()
		if _dead_time >= Config.b("spawning.corpse_time", 6.0):
			despawn_requested.emit(self)
			_dead_time = -INF
		return
	_attack_cd -= delta
	_scream_cd -= delta
	_charge_cd -= delta
	_growl_cd -= delta
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left = ai_tick
		_think(ai_tick)
	_act(delta)


## Decisões (rodam no ritmo do tick de IA).
func _think(dt: float) -> void:
	var p := _find_player()
	var sees := can_see(p)
	if sees:
		_last_seen_pos = p.global_position
		_since_seen = 0.0
	else:
		_since_seen += dt
	match state:
		State.PATROL:
			if sees:
				_alert()
			elif _has_objective():
				_set_state(State.ASSAULT)
			elif not _has_move_target and _wait <= 0.0:
				var a := _rng.randf() * TAU
				_go_to(home + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(2.0, patrol_radius))
		State.INVESTIGATE:
			if sees:
				_alert()
			elif _look_around_done(2.5):
				_set_state(State.PATROL)
		State.CHASE:
			if not sees and _since_seen > float(def.lose_sight_time):
				_go_to(_last_seen_pos)
				_set_state(State.SEARCH)
				return
			if p == null or not p.is_alive():
				_set_state(State.PATROL)
				return
			var dist := global_position.distance_to(p.global_position)
			_special_chase(p, dist)
			if state != State.CHASE:
				return
			if dist <= float(def.attack_range) + radius and _attack_cd <= 0.0:
				_attack_target = p
				_set_state(State.ATTACK)
				_windup = float(def.attack_windup)
			else:
				_go_to(_last_seen_pos if not sees else p.global_position)
		State.ASSAULT:
			if sees and p.global_position.distance_to(global_position) < 12.0:
				_alert()
			elif not _has_objective():
				_set_state(State.PATROL)
			elif global_position.distance_to(objective.global_position) <= _objective_reach() and _attack_cd <= 0.0:
				_attack_target = objective
				_set_state(State.ATTACK)
				_windup = float(def.attack_windup)
			else:
				_go_to(objective.global_position)
		State.SEARCH:
			if sees:
				_alert()
			elif _look_around_done(3.0):
				home = global_position.lerp(home, 0.5)
				_set_state(State.PATROL)


func _has_objective() -> bool:
	return objective != null and is_instance_valid(objective) and objective.is_alive()


func _objective_reach() -> float:
	return float(def.attack_range) + radius + 1.0


## Ao chegar ao destino, espera `seconds` olhando em volta; retorna true ao terminar.
func _look_around_done(seconds: float) -> bool:
	if _has_move_target:
		return false
	if not _arrived:
		_arrived = true
		_wait = seconds
		return false
	return _wait <= 0.0


func _special_chase(p: Node3D, dist: float) -> void:
	if def.has("scream_radius") and _scream_cd <= 0.0:
		_scream_cd = float(def.scream_cooldown)
		Audio.play("scream", global_position)
		Events.noise(global_position, float(def.scream_radius), self)
		Events.message("MSG_SCREAM")
	if def.has("keep_distance") and dist < float(def.keep_distance) and _attack_cd > 0.0:
		var away := (global_position - p.global_position).normalized()
		_go_to(global_position + away * 4.0)
	if def.has("charge_speed") and _charge_cd <= 0.0 and dist >= float(def.charge_min_dist) and dist <= float(def.charge_max_dist):
		_charge_dir = (p.global_position - global_position)
		_charge_dir.y = 0.0
		_charge_dir = _charge_dir.normalized()
		_charge_left = float(def.charge_time)
		_charge_hit = false
		_charge_cd = float(def.charge_cooldown)
		Audio.play("boss_roar", global_position)
		Events.camera_shake.emit(0.4)
		_set_state(State.CHARGE)


func _alert() -> void:
	if state != State.CHASE and _growl_cd <= 0.0:
		_growl_cd = 4.0
		Audio.play("boss_roar" if def.get("category") == "boss" else "zombie_growl", global_position, _rng.randf_range(0.85, 1.15))
	_set_state(State.CHASE)


## Movimento e ações contínuas (todo frame de física).
func _act(delta: float) -> void:
	var speed := 0.0
	var dir := Vector3.ZERO
	match state:
		State.PATROL, State.INVESTIGATE, State.SEARCH:
			speed = float(def.patrol_speed) * (1.4 if state == State.INVESTIGATE else 1.0)
			if _wait > 0.0:
				_wait -= delta
			elif _has_move_target:
				dir = _steer()
		State.CHASE, State.ASSAULT:
			speed = float(def.chase_speed)
			dir = _steer()
		State.ATTACK:
			var t: Node3D = _attack_target if is_instance_valid(_attack_target) else _find_player()
			var is_obj := t != null and t == objective
			if t:
				_face(t.global_position - global_position, delta)
			if _windup > 0.0:
				_windup -= delta
				if _windup <= 0.0:
					visual.play("attack")
					Audio.play("zombie_attack", global_position)
					var reach := (_objective_reach() if is_obj else float(def.attack_range) + radius) * 1.25
					if t and t.is_alive() and global_position.distance_to(t.global_position) <= reach:
						t.take_damage(float(def.damage), self)
					_attack_cd = float(def.attack_interval)
			elif _attack_cd <= float(def.attack_interval) - 0.35:
				_set_state(State.ASSAULT if is_obj else State.CHASE)
		State.CHARGE:
			_charge_left -= delta
			dir = _charge_dir
			speed = float(def.charge_speed)
			var p2 := _find_player()
			if p2 and not _charge_hit and p2.is_alive() and global_position.distance_to(p2.global_position) < radius + 1.0:
				_charge_hit = true
				p2.take_damage(float(def.charge_damage), self)
				if p2 is CharacterBody3D:
					p2.velocity += _charge_dir * 8.0 + Vector3.UP * 3.0
			if _charge_left <= 0.0 or (get_slide_collision_count() > 0 and is_on_wall()):
				_set_state(State.CHASE)
	dir = _unstick(dir, speed, delta)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	if dir.length() > 0.1 and state != State.ATTACK:
		_face(dir, delta)
	if state != State.ATTACK:
		var hs := Vector2(velocity.x, velocity.z).length()
		visual.play("run" if hs > 3.5 else ("walk" if hs > 0.2 else "idle"))


## Se tenta andar mas não sai do lugar por ~1,5 s: recalcula o caminho e dá
## um passo lateral curto (evita ficar preso em quinas de muros e cercas).
func _unstick(dir: Vector3, speed: float, delta: float) -> Vector3:
	if _unstick_t > 0.0:
		_unstick_t -= delta
		return _unstick_dir
	if dir.length() < 0.1 or speed < 0.5:
		_stuck_t = 0.0
		_stuck_from = global_position
		return dir
	_stuck_t += delta
	if _stuck_t >= 1.5:
		var moved := Vector2(global_position.x - _stuck_from.x, global_position.z - _stuck_from.z).length()
		_stuck_t = 0.0
		_stuck_from = global_position
		if moved < 0.6:
			agent.target_position = _move_target + Vector3(0.01, 0, 0)  # força novo caminho
			_unstick_dir = dir.rotated(Vector3.UP, PI / 2 * (1 if _rng.randf() < 0.5 else -1))
			_unstick_t = 0.6
			return _unstick_dir
	return dir


func _face(dir: Vector3, delta: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(8.0 * delta, 1.0))
	visual.facing = -global_transform.basis.z


func _go_to(pos: Vector3) -> void:
	_move_target = pos
	_has_move_target = true
	_arrived = false
	if agent.is_inside_tree() and (agent.target_position.distance_to(pos) > 0.8):
		agent.target_position = pos


## Direção de deslocamento: navmesh quando disponível; senão, linha reta.
func _steer() -> Vector3:
	var to := _move_target - global_position
	to.y = 0.0
	if to.length() < 0.9:
		_has_move_target = false
		if state == State.PATROL:
			_wait = _rng.randf_range(0.5, 2.5)
		return Vector3.ZERO
	var next := _move_target
	var map := agent.get_navigation_map()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0 and not agent.is_navigation_finished():
		next = agent.get_next_path_position()
	var d := next - global_position
	d.y = 0.0
	if d.length() < 0.05:
		d = to
	return d.normalized()


func _set_state(s: int) -> void:
	if s == state:
		return
	state = s
	_arrived = false
	if s == State.PATROL:
		_has_move_target = false
	state_changed.emit(s)


# ------------------------------------------------------------------ dano

func take_damage(amount: float, source: Node = null, _hit_pos := Vector3.ZERO) -> float:
	if state == State.DEAD:
		return 0.0
	var real := health.apply_damage(amount, source)
	if real > 0.0 and not health.is_dead():
		visual.play_hurt()
		if source is Node3D:
			_last_seen_pos = source.global_position
			_since_seen = 0.0
			if state in [State.PATROL, State.INVESTIGATE, State.SEARCH]:
				_alert()
	return real


func _on_died(source: Node) -> void:
	_set_state(State.DEAD)
	_shape.set_deferred("disabled", true)
	visual.play("death")
	Audio.play("zombie_death", global_position, _rng.randf_range(0.8, 1.2))
	Events.enemy_killed.emit(self, source)
	killed.emit(self)


func state_name() -> String:
	return STATE_NAMES[state]
