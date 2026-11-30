## Base para suítes de teste. Métodos "test_*" são executados em ordem
## (podem usar await). Use check()/check_eq() para asserções.
class_name TestSuite
extends Node

var failures: Array[String] = []
var current := ""


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func check_eq(a: Variant, b: Variant, msg: String) -> void:
	check(a == b, "%s (obtido %s, esperado %s)" % [msg, str(a), str(b)])


func check_near(a: float, b: float, tol: float, msg: String) -> void:
	check(absf(a - b) <= tol, "%s (obtido %.3f, esperado %.3f ± %.3f)" % [msg, a, b, tol])


func wait_physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func wait_seconds(s: float) -> void:
	await wait_physics(int(ceil(s * Engine.physics_ticks_per_second)))


## Chamado antes/depois de cada teste.
func before_each() -> void:
	pass


func after_each() -> void:
	pass


var world: GameWorld


## Cria a região demo real (navmesh incluída), sem zumbis dinâmicos/fixos por padrão.
func make_world(with_ui := false, fixed := false) -> GameWorld:
	Game.selected_character = "marcos"
	Session.new_game("marcos", "normal")
	world = load("res://scenes/world/demo_region.tscn").instantiate()
	world.autosave = false
	world.with_ui = with_ui
	world.dynamic_spawns = false
	world.spawn_fixed = fixed
	world.random_start = false
	world.opening = false
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	if not world.is_built:
		await world.built
	world.day_night.paused = true
	world.day_night.set_hour(12.0)
	await wait_physics(3)
	return world


func free_world() -> void:
	if world and is_instance_valid(world):
		world.queue_free()
		world = null
	get_tree().paused = false
	for a in ["move_forward", "move_back", "move_left", "move_right", "attack", "aim", "run"]:
		Input.action_release(a)
	await get_tree().process_frame


## Coloca o jogador num ponto e zera velocidade.
func place(body: Node3D, pos: Vector3, yaw := 0.0) -> void:
	body.global_position = pos
	body.rotation.y = yaw
	if body is CharacterBody3D:
		body.velocity = Vector3.ZERO


func face(body: Node3D, target: Vector3) -> void:
	var d := target - body.global_position
	body.rotation.y = atan2(-d.x, -d.z)
	if body.get("visual"):
		body.visual.facing = -body.global_transform.basis.z
