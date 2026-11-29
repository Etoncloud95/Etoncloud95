## Câmera em terceira pessoa atrás do personagem (seção 5).
## - Segue o jogador suavemente.
## - Gira automaticamente para ficar atrás da direção de movimento (sem exigir
##   controle manual), com arrasto opcional na tela para girar.
## - SpringArm3D evita atravessar paredes/objetos.
class_name FollowCamera
extends Node3D

var target: Node3D
var camera: Camera3D
var arm: SpringArm3D
var yaw := 0.0
var _cfg: Dictionary
var _manual_hold := 0.0
var _shake := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_cfg = Config.balance.camera
	top_level = true
	arm = SpringArm3D.new()
	arm.spring_length = _cfg.distance
	arm.margin = _cfg.collision_margin
	arm.collision_mask = 1
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	arm.shape = sphere
	arm.rotation.x = deg_to_rad(_cfg.pitch_deg)
	add_child(arm)
	camera = Camera3D.new()
	camera.fov = _cfg.fov
	camera.far = 420.0  # inclui montanhas e cidade ao fundo; a neblina esconde o horizonte
	arm.add_child(camera)
	camera.current = true
	Events.camera_shake.connect(func(s): _shake = maxf(_shake, s))


func attach(t: Node3D) -> void:
	target = t
	if target is CollisionObject3D:
		arm.add_excluded_object(target.get_rid())
	yaw = target.global_rotation.y
	global_position = target.global_position + Vector3.UP * _cfg.height
	rotation.y = yaw


func get_yaw() -> float:
	return yaw


## Arrasto manual (pixels) vindo dos controles de toque / mouse.
func drag(pixels: float) -> void:
	yaw -= deg_to_rad(pixels * _cfg.drag_yaw_deg_per_px * Settings.get_value("camera_sensitivity"))
	_manual_hold = 1.5


func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var desired: Vector3 = target.global_position + Vector3.UP * _cfg.height
	global_position = global_position.lerp(desired, minf(_cfg.follow_lerp * delta, 1.0))
	_manual_hold -= delta
	# Giro automático: alinha atrás do personagem quando ele se move
	var v: Vector3 = target.get("velocity") if target.get("velocity") != null else Vector3.ZERO
	var hs := Vector2(v.x, v.z).length()
	var aiming: bool = target.get("aiming") == true
	if _manual_hold <= 0.0 and hs > 0.5 and not aiming:
		var move_yaw := atan2(-v.x, -v.z)
		# não gira quando o jogador anda em direção à câmera (evita giros bruscos)
		var diff := angle_difference(yaw, move_yaw)
		if absf(diff) < deg_to_rad(135.0):
			var k := clampf(hs / 7.0, 0.3, 1.0) * float(_cfg.auto_rotate_speed)
			yaw = lerp_angle(yaw, move_yaw, minf(k * delta, 1.0))
	elif aiming and _manual_hold <= 0.0:
		yaw = lerp_angle(yaw, target.global_rotation.y, minf(4.0 * delta, 1.0))
	rotation.y = yaw
	# tremor de câmera (tiros, dano)
	if _shake > 0.0:
		_shake = maxf(_shake - float(_cfg.shake_decay) * delta, 0.0)
		camera.h_offset = _rng.randf_range(-1, 1) * _shake * 0.15
		camera.v_offset = _rng.randf_range(-1, 1) * _shake * 0.15
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
