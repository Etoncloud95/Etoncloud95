## Personagem jogável: movimento 360°, corrida, escalada, natação, esquiva,
## interação e combate (delegado ao WeaponController).
class_name Player
extends CharacterBody3D

signal interaction_target_changed(target: Node)
signal move_state_changed(state: int)
signal died

enum MoveState { GROUND, CLIMB, SWIM, DODGE, DEAD }

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMIES := 4
const LAYER_INTERACT := 8
const LAYER_AREAS := 16

var character_id := "marcos"
var character_def: Dictionary = {}
var move_state: int = MoveState.GROUND
var camera_rig: Node3D  # FollowCamera (opcional)

var health: HealthComponent
var energy: EnergyComponent
var inventory: Inventory
var weapons: WeaponController
var visual: PixelCharacter
var flashlight: SpotLight3D

## Modificadores de atributos (personagem × progressão). Ver docs/DECISIONS.md D-01.
var stat_mult := {"health": 1.0, "energy": 1.0, "speed": 1.0, "damage": 1.0, "accuracy": 1.0}

## Entrada externa (testes/IA) — quando definida, substitui o InputMap.
var input_override: Variant = null
var running := false
var aiming := false
var _run_latched := false

var _water_areas: Array[Area3D] = []
var _climb_areas: Array[Area3D] = []
var _interactables: Array[Node] = []
var _interaction_target: Node = null
var _dodge_timer := 0.0
var _dodge_dir := Vector3.ZERO
var _step_timer := 0.0
var _hop_timer := 0.0
var _cfg: Dictionary
var _skill_left := 0.0
var _skill_cd := 0.0
var _skill_active := ""
## Recuo ao levar dano (m/s, some em ~0,25 s).
var _knockback := Vector3.ZERO


## Atributo efetivo = personagem × nível × habilidade ativa.
func stat(key: String) -> float:
	var v: float = stat_mult.get(key, 1.0) * Session.progression.stat_mult(key)
	if _skill_left > 0.0 and _skill_active == "adrenaline" and key == "speed":
		v *= float(Session.progression.skill_def("adrenaline").speed_mult)
	return v


## Recalcula máximos após subir de nível (mantém a proporção atual de vida).
func refresh_stats() -> void:
	var ratio := health.current / maxf(health.max_health, 1.0)
	health.max_health = _cfg.max_health * stat("health")
	health.current = health.max_health * ratio
	health.changed.emit(health.current, health.max_health)


func setup(char_id: String) -> void:
	character_id = char_id
	character_def = Config.characters.get(char_id, Config.characters.values()[0])
	for k in stat_mult:
		stat_mult[k] = float(character_def.get(k + "_mult", 1.0))


func _ready() -> void:
	if character_def.is_empty():
		setup(character_id)
	_cfg = Config.balance.player
	add_to_group("player")
	collision_layer = LAYER_PLAYER
	collision_mask = LAYER_WORLD | LAYER_ENEMIES
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	add_child(shape)

	visual = PixelCharacter.new()
	add_child(visual)
	visual.setup(character_def.get("sheet", character_id))

	health = HealthComponent.new()
	health.name = "Health"
	add_child(health)
	health.setup(_cfg.max_health * stat("health"))
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	energy = EnergyComponent.new()
	energy.name = "Energy"
	add_child(energy)
	energy.setup(_cfg.max_energy * stat_mult.energy, _cfg.energy_regen_per_sec, _cfg.energy_regen_delay)

	if inventory == null:
		inventory = Inventory.new()
		inventory.apply_loadout(Config.starting_loadout)
	inventory.set_innate(character_def.get("innate_weapons", []))

	weapons = WeaponController.new()
	weapons.name = "Weapons"
	add_child(weapons)
	weapons.setup(self, inventory)

	# Área de detecção de interagíveis
	var reach := Area3D.new()
	reach.name = "InteractionReach"
	reach.collision_layer = 0
	reach.collision_mask = LAYER_INTERACT
	var rs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = _cfg.interaction_radius
	rs.shape = sphere
	rs.position.y = 0.9
	reach.add_child(rs)
	reach.area_entered.connect(func(a): _interactables.append(a))
	reach.area_exited.connect(func(a): _interactables.erase(a))
	add_child(reach)

	# Lanterna: acende automaticamente à noite
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0, 1.4, 0)
	flashlight.spot_range = 22.0
	flashlight.spot_angle = 32.0
	flashlight.light_energy = 2.5
	flashlight.light_color = Color(1.0, 0.95, 0.8)
	flashlight.visible = false
	add_child(flashlight)
	# luz suave ao redor do personagem à noite (legibilidade do sprite)
	var aura := OmniLight3D.new()
	aura.position = Vector3(0, 1.6, 1.2)
	aura.omni_range = 4.5
	aura.light_energy = 0.7
	aura.light_color = Color(1.0, 0.92, 0.8)
	aura.shadow_enabled = false
	aura.visible = false
	add_child(aura)
	Events.night_state_changed.connect(func(n):
		flashlight.visible = n
		aura.visible = n)


# ------------------------------------------------------------------ entrada

func get_move_input() -> Vector2:
	if input_override is Dictionary:
		return input_override.get("move", Vector2.ZERO)
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func _action_pressed(action: String) -> bool:
	if input_override is Dictionary:
		return input_override.get(action, false)
	return Input.is_action_pressed(action)


func _action_just_pressed(action: String) -> bool:
	if input_override is Dictionary:
		return input_override.get(action + "_just", false)
	return Input.is_action_just_pressed(action)


## Converte o joystick em direção no mundo, relativa à câmera.
func input_to_world(v: Vector2) -> Vector3:
	var yaw: float = camera_rig.get_yaw() if camera_rig and camera_rig.has_method("get_yaw") else 0.0
	var dir := Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, yaw)
	return dir.limit_length(1.0)


# ------------------------------------------------------------------ física

func _physics_process(delta: float) -> void:
	_skill_cd = maxf(_skill_cd - delta, 0.0)
	if _skill_left > 0.0:
		_skill_left -= delta
	if move_state == MoveState.DEAD:
		velocity.y -= _cfg.gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		move_and_slide()
		return

	var move := input_to_world(get_move_input())
	_handle_actions(move)
	_update_environment_state(move)

	match move_state:
		MoveState.GROUND: _ground_move(move, delta)
		MoveState.CLIMB: _climb_move(move, delta)
		MoveState.SWIM: _swim_move(move, delta)
		MoveState.DODGE: _dodge_move(delta)

	if _knockback.length_squared() > 0.01:
		velocity.x += _knockback.x
		velocity.z += _knockback.z
		_knockback = _knockback.move_toward(Vector3.ZERO, 24.0 * delta)
	move_and_slide()
	_update_facing(move, delta)
	_update_animation(move)
	_update_interaction()
	_footsteps(delta)


func _handle_actions(move: Vector3) -> void:
	# corrida: alternar (padrão mobile) ou segurar
	if Settings.get_value("run_toggle") and input_override == null:
		if _action_just_pressed("run"):
			_run_latched = not _run_latched
		running = _run_latched
	else:
		running = _action_pressed("run")
	if move.length() < 0.1:
		running = running and Settings.get_value("run_toggle") and input_override == null

	aiming = _action_pressed("aim")

	if _action_just_pressed("dodge") and move_state == MoveState.GROUND:
		try_dodge(move)
	if _action_just_pressed("interact"):
		interact()
	if _action_just_pressed("switch_weapon"):
		weapons.cycle()
	if _action_just_pressed("reload"):
		weapons.start_reload()
	if _action_just_pressed("skill"):
		use_skill()
	if _action_pressed("attack") and move_state in [MoveState.GROUND, MoveState.DODGE]:
		weapons.try_attack()


func _ground_move(move: Vector3, delta: float) -> void:
	var speed: float = _cfg.walk_speed
	if running and move.length() > 0.1:
		if energy.current > _cfg.min_energy_to_run and energy.drain(_cfg.run_energy_per_sec, delta):
			speed = _cfg.run_speed
		else:
			running = false
	if aiming:
		speed *= 0.6
	speed *= stat("speed")
	var target := move * speed
	var accel: float = _cfg.acceleration
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	if is_on_floor() and _hop_timer <= 0.0:
		velocity.y = -0.5
	else:
		velocity.y -= _cfg.gravity * delta
	_hop_timer -= delta


func try_dodge(move: Vector3) -> bool:
	var dir := move if move.length() > 0.1 else -global_transform.basis.z
	if float(_cfg.dodge_energy) > 0.0 and not energy.consume(_cfg.dodge_energy):
		Events.message("MSG_NO_ENERGY")
		return false
	_dodge_dir = dir.normalized()
	_dodge_timer = _cfg.dodge_time
	health.invulnerable = true
	_set_state(MoveState.DODGE)
	Audio.play("dodge", global_position)
	return true


func _dodge_move(delta: float) -> void:
	_dodge_timer -= delta
	velocity.x = _dodge_dir.x * _cfg.dodge_speed
	velocity.z = _dodge_dir.z * _cfg.dodge_speed
	velocity.y -= _cfg.gravity * delta
	if _dodge_timer <= 0.0:
		health.invulnerable = false
		_set_state(MoveState.GROUND)


# --- escalada: superfícies marcadas com ClimbArea (escadas, muros) ---
func _climb_move(move: Vector3, delta: float) -> void:
	var area := _climb_areas[0] if _climb_areas.size() > 0 else null
	if area == null:
		# saiu pelo topo: impulso para cima da borda
		_set_state(MoveState.GROUND)
		return
	var normal: Vector3 = area.get_climb_normal()
	var push := move.dot(-normal)
	if push < -0.5 or not energy.drain(_cfg.climb_energy_per_sec, delta):
		_set_state(MoveState.GROUND)
		velocity = normal * 2.0
		return
	velocity = Vector3.UP * _cfg.climb_speed * stat("speed") * clampf(push, 0.0, 1.0)
	velocity += -normal * 0.5  # mantém contato com a parede
	velocity += normal.cross(Vector3.UP) * move.dot(normal.cross(Vector3.UP)) * 1.2
	visual.facing = -normal


func _on_climb_top(normal: Vector3) -> void:
	velocity = -normal * 3.5 + Vector3.UP * 4.0
	_hop_timer = 0.3


# --- natação: WaterArea define a altura da superfície ---
func _swim_move(move: Vector3, delta: float) -> void:
	var surface: float = _water_areas[0].surface_y if _water_areas.size() > 0 else global_position.y
	var target_y := surface - float(_cfg.swim_chest_depth)
	var speed: float = _cfg.swim_speed * stat("speed")
	velocity.x = move_toward(velocity.x, move.x * speed, 10.0 * delta)
	velocity.z = move_toward(velocity.z, move.z * speed, 10.0 * delta)
	velocity.y = clampf((target_y - global_position.y) * 4.0, -4.0, 3.0)
	if move.length() > 0.1:
		if not energy.drain(_cfg.swim_energy_per_sec, delta):
			health.apply_damage(_cfg.drown_damage_per_sec * delta, null)
	elif energy.current <= 0.0:
		health.apply_damage(_cfg.drown_damage_per_sec * delta, null)


func _update_environment_state(move: Vector3) -> void:
	if move_state == MoveState.DODGE:
		return
	# água
	var in_deep_water := false
	for w in _water_areas:
		if global_position.y < w.surface_y - float(_cfg.swim_chest_depth) + 0.15:
			in_deep_water = true
	if in_deep_water and move_state != MoveState.SWIM:
		_set_state(MoveState.SWIM)
		Audio.play("splash", global_position)
		return
	if move_state == MoveState.SWIM and not in_deep_water and (is_on_floor() or _water_areas.is_empty()):
		_set_state(MoveState.GROUND)
	# escalada
	if move_state == MoveState.GROUND and _climb_areas.size() > 0 and move.length() > 0.3:
		var n: Vector3 = _climb_areas[0].get_climb_normal()
		if move.normalized().dot(-n) > 0.6 and energy.current > 1.0:
			_set_state(MoveState.CLIMB)


func _set_state(s: int) -> void:
	if s == move_state:
		return
	move_state = s
	if s != MoveState.GROUND:
		running = false
	move_state_changed.emit(s)


## Chamados por WaterArea / ClimbArea.
func enter_water(area: Area3D) -> void:
	if not _water_areas.has(area):
		_water_areas.append(area)


func exit_water(area: Area3D) -> void:
	_water_areas.erase(area)


func enter_climb(area: Area3D) -> void:
	if not _climb_areas.has(area):
		_climb_areas.append(area)


func exit_climb(area: Area3D) -> void:
	_climb_areas.erase(area)
	if move_state == MoveState.CLIMB and _climb_areas.is_empty():
		var n: Vector3 = area.get_climb_normal()
		_set_state(MoveState.GROUND)
		if global_position.y > area.global_position.y:
			_on_climb_top(n)


# ------------------------------------------------------------------ orientação / animação

func _update_facing(move: Vector3, delta: float) -> void:
	if move_state == MoveState.CLIMB:
		return
	var want := Vector3.ZERO
	var target := weapons.current_target if weapons else null
	if (aiming or weapons.is_attacking()) and target:
		want = target.global_position - global_position
	elif aiming:
		want = weapons.aim_forward()
	elif move.length() > 0.1:
		want = move
	want.y = 0.0
	if want.length() > 0.01:
		var yaw := atan2(-want.x, -want.z)
		rotation.y = lerp_angle(rotation.y, yaw, minf(_cfg.turn_speed * delta, 1.0))
	visual.facing = -global_transform.basis.z


func _update_animation(move: Vector3) -> void:
	match move_state:
		MoveState.CLIMB: visual.play("climb")
		MoveState.SWIM: visual.play("swim")
		MoveState.DODGE: visual.play("run")
		_:
			var hspeed := Vector2(velocity.x, velocity.z).length()
			var run_at := (float(_cfg.walk_speed) + float(_cfg.run_speed)) / 2.0
			if hspeed > run_at:
				visual.play("run")
				visual.set_speed(hspeed / float(_cfg.run_speed))
			elif hspeed > 0.3:
				visual.play("walk")
				# andar ficou mais rápido: a animação acompanha a velocidade
				visual.set_speed(clampf(hspeed / 4.5, 0.6, 1.7))
			else:
				visual.play("idle")
				visual.set_speed(1.0)
	visual.set_paused(move_state == MoveState.CLIMB and velocity.length() < 0.1)


func _footsteps(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if hspeed < 0.5 or not (is_on_floor() or move_state == MoveState.SWIM):
		return
	_step_timer -= delta * hspeed
	if _step_timer <= 0.0:
		_step_timer = 1.6
		var water := move_state == MoveState.SWIM
		Audio.play("step_water" if water else "step", global_position, randf_range(0.9, 1.1), -6.0)
		var r: float = _cfg.run_noise_radius if hspeed > (float(_cfg.walk_speed) + float(_cfg.run_speed)) / 2.0 else _cfg.walk_noise_radius
		Events.noise(global_position, r, self)


# ------------------------------------------------------------------ interação

func _update_interaction() -> void:
	var best: Node = null
	var best_d := INF
	for a in _interactables:
		if not is_instance_valid(a) or not a.has_method("interact") or not a.can_interact(self):
			continue
		var d := global_position.distance_squared_to(a.global_position)
		if d < best_d:
			best_d = d
			best = a
	if best != _interaction_target:
		_interaction_target = best
		interaction_target_changed.emit(best)


func get_interaction_target() -> Node:
	return _interaction_target


func interact() -> bool:
	if _interaction_target and is_instance_valid(_interaction_target):
		_interaction_target.interact(self)
		Audio.play("interact", global_position)
		_update_interaction()
		return true
	return false


## Usa um consumível do inventário (comida, água, remédios). Seção 7.
func use_consumable(id: String) -> bool:
	var fx: Dictionary = Config.b("consumables." + id, {})
	if fx.is_empty() or inventory.count(id) <= 0:
		return false
	var hp_full := health.current >= health.max_health
	var en_full := energy.current >= energy.max_energy
	if (not fx.has("energy") or en_full) and (not fx.has("heal") or hp_full):
		Events.message("MSG_ALREADY_FULL")
		return false
	inventory.remove(id, 1)
	if fx.has("heal"):
		health.heal(float(fx.heal))
	if fx.has("energy"):
		energy.restore(float(fx.energy))
	Audio.play("heal")
	Events.message("MSG_USED", [tr(Config.item_name_key(id))])
	return true


# ------------------------------------------------------------------ habilidades

func skill_ready() -> bool:
	var id := Session.progression.active_skill()
	return id != "" and _skill_cd <= 0.0 and _skill_left <= 0.0


func skill_active() -> bool:
	return _skill_left > 0.0


func skill_cooldown_left() -> float:
	return _skill_cd


## Ativa a habilidade desbloqueada (seção 18). Consome energia (seção 7).
func use_skill() -> bool:
	var id := Session.progression.active_skill()
	if id == "":
		Events.message("MSG_SKILL_LOCKED")
		return false
	if not skill_ready():
		Events.message("MSG_SKILL_COOLDOWN", [ceili(_skill_cd)])
		return false
	var d := Session.progression.skill_def(id)
	if not energy.consume(float(d.energy_cost)):
		Events.message("MSG_NO_ENERGY")
		return false
	_skill_active = id
	_skill_left = float(d.duration)
	_skill_cd = float(d.cooldown)
	Audio.play("heal", global_position, 1.4)
	Events.message("MSG_SKILL_USED", [tr(d.name_key)])
	return true


func melee_skill_mult() -> float:
	if _skill_left > 0.0 and _skill_active == "adrenaline":
		return float(Session.progression.skill_def("adrenaline").melee_mult)
	return 1.0


# ------------------------------------------------------------------ dano / morte

func aim_origin() -> Vector3:
	return global_position + Vector3(0, 1.2, 0)


func is_alive() -> bool:
	return not health.is_dead()


func take_damage(amount: float, source: Node = null, _hit_pos := Vector3.ZERO) -> float:
	return health.apply_damage(amount, source)


func _on_damaged(amount: float, source: Node) -> void:
	visual.play_hurt()
	if source is Node3D and is_instance_valid(source):
		Events.player_hit_from.emit((source as Node3D).global_position)
	if Settings.get_value("vibration") and OS.has_feature("mobile"):
		Input.vibrate_handheld(int(clampf(40.0 + amount * 4.0, 40.0, 160.0)))
	if source is Node3D and is_instance_valid(source) and move_state == MoveState.GROUND:
		var away: Vector3 = global_position - (source as Node3D).global_position
		away.y = 0.0
		if away.length() > 0.01:
			_knockback = away.normalized() * clampf(2.5 + amount * 0.1, 2.5, 6.0)
	Audio.play("player_hurt", global_position)
	Events.player_damaged.emit(amount)
	Events.camera_shake.emit(clampf(amount / 30.0, 0.15, 0.8))


## Renascimento (chamado pelo DeathSystem).
func revive(health_fraction := 1.0, energy_fraction := 1.0) -> void:
	health.invulnerable = false
	health.revive(health_fraction)
	energy.current = energy.max_energy * clampf(energy_fraction, 0.0, 1.0)
	energy.changed.emit(energy.current, energy.max_energy)
	_water_areas.clear()
	_climb_areas.clear()
	_skill_left = 0.0
	running = false
	move_state = MoveState.GROUND
	move_state_changed.emit(move_state)
	visual.reset_state()


func _on_died(_source: Node) -> void:
	_set_state(MoveState.DEAD)
	health.invulnerable = true
	visual.play("death")
	Audio.play("player_death", global_position)
	Events.player_died.emit(self)
	died.emit()
