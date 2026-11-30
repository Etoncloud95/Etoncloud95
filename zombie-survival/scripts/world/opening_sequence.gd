## Abertura de um novo jogo: vista aérea da região, descida da câmera até o local
## do acidente e o personagem se levantando entre os destroços. Um toque pula.
class_name OpeningSequence
extends Node

signal finished

const HOLD := 1.4       # s parado no alto, mostrando o mapa
const GLIDE := 3.6      # s descendo até o jogador
const WAKE := 1.6       # s do personagem se levantando

var world: Node  # GameWorld
var cam: Camera3D
var _t := 0.0
var _from: Transform3D
var _woke := false
var _done := false
var _layer: CanvasLayer
var _title: Label
var _fog := -1.0


func start(w: Node) -> void:
	world = w
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p: Player = world.player
	p.input_override = {}
	p.health.invulnerable = true
	p.visual.play("death")  # deitado no chão (último quadro da queda)
	p.visual.sprite.frame = p.visual.sprite.sprite_frames.get_frame_count(p.visual.sprite.animation) - 1
	p.visual.sprite.pause()
	if world.hud:
		world.hud.visible = false
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	world.add_child(cam)
	var c := RegionDemo.BOUNDS.get_center()
	_from = Transform3D(Basis(), Vector3(c.x, 150.0, c.y + 70.0))
	_from = _from.looking_at(Vector3(c.x, 0, c.y - 6.0), Vector3.UP)
	# sem neblina no alto (senão a região fica lavada); volta ao descer
	var env: Environment = world.world_env.environment if world.world_env else null
	if env:
		_fog = env.fog_density
		env.fog_density = 0.0008
	cam.global_transform = _from
	cam.current = true
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	var title := tr("OPENING_REGION")
	var st: Array = Session.world_state.start
	if st.size() == 3:
		var area := RegionDemo.area_of(Vector2(float(st[0]), float(st[2])))
		if area != "":
			title += " · " + tr("AREA_" + area)
	_title = UiTheme.label(title, 48, UiTheme.ACCENT)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.position.y = 70
	_layer.add_child(_title)
	var skip := UiTheme.label(tr("OPENING_SKIP"), 20, Color(1, 1, 1, 0.6))
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -24
	skip.offset_bottom = -16
	_layer.add_child(skip)


func _input(event: InputEvent) -> void:
	if _done:
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventKey and event.pressed and not event.echo)
	if tap and _t > 0.3:
		_t = maxf(_t, HOLD + GLIDE)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _done or world == null:
		return
	_t += delta
	var target: Transform3D = world.camera_rig.camera.global_transform
	if _t <= HOLD:
		cam.global_transform = _from
	elif _t <= HOLD + GLIDE:
		var k := ease((_t - HOLD) / GLIDE, -2.4)  # suave no começo e no fim
		cam.global_transform = _from.interpolate_with(target, k)
		_set_fog(k)
		_title.modulate.a = clampf(1.0 - (_t - HOLD) / 1.2, 0.0, 1.0)
	else:
		cam.global_transform = target
		if not _woke:
			_woke = true
			world.camera_rig.camera.current = true
			var p: Player = world.player
			p.visual.reset_state()
			p.visual.play("wake")
		if _t > HOLD + GLIDE + WAKE:
			finish()


func _set_fog(k: float) -> void:
	if _fog >= 0.0 and world.world_env:
		world.world_env.environment.fog_density = lerpf(0.0008, _fog, k)


func finish() -> void:
	if _done:
		return
	_done = true
	_set_fog(1.0)
	var p: Player = world.player
	if not _woke:
		p.visual.reset_state()
	p.input_override = null
	p.health.invulnerable = false
	world.camera_rig.camera.current = true
	if world.hud:
		world.hud.visible = true
	Events.message("OPENING_WAKE")
	if world.hud and world.hud.has_method("start_tips"):
		world.hud.start_tips()
	cam.queue_free()
	finished.emit()
	queue_free()
