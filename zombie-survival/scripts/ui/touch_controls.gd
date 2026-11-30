## Controles de toque (seção 6): joystick virtual flutuante à esquerda,
## botões de ação à direita e arrasto livre à direita para girar a câmera
## (ou ajustar a mira enquanto ATACAR estiver pressionado).
## Controles enxutos (D-31): sem botões de mirar, correr e recarregar. A mira é
## automática (arrastar com ATACAR pressionado ajusta), empurrar o joystick até a
## borda corre e a recarga é automática. USAR só aparece perto de algo
## interagível e HABIL. só depois de desbloquear a habilidade.
## Os botões acionam as mesmas ações do InputMap usadas no teclado.
class_name TouchControls
extends Control

signal drag_right(dx: float)

const JOY_RADIUS := 95.0
const KNOB_RADIUS := 42.0

## [id, ação, rótulo (chave de tradução), offset a partir do canto inferior-direito, raio]
const BUTTONS := [
	["attack", "attack", "BTN_ATTACK", Vector2(-150, -150), 82.0],
	["dodge", "dodge", "BTN_DODGE", Vector2(-310, -95), 50.0],
	["switch", "switch_weapon", "BTN_SWITCH", Vector2(-95, -330), 44.0],
	["interact", "interact", "BTN_INTERACT", Vector2(-300, -255), 56.0],
	["skill", "skill", "BTN_SKILL", Vector2(-440, -95), 46.0],
]
## Joystick além desta fração do raio = correr.
const AUTO_RUN := 0.9
## Botões no topo-direito (offset a partir do canto superior-direito).
const TOP_BUTTONS := [
	["pause", "pause", "BTN_PAUSE", Vector2(-55, 55), 38.0],
	["inventory", "inventory", "BTN_INVENTORY", Vector2(-150, 55), 38.0],
	["map", "map", "BTN_MAP", Vector2(-245, 55), 38.0],
]

var joy_vector := Vector2.ZERO
var skill_locked := true
var skill_text := ""  # recarga restante da habilidade
## Modo de edição: arrastar os botões para novas posições (salvas em Settings).
var edit_mode := false
var _edit_finger := -1
var _edit_id := ""
var highlight := {}  # id -> bool (ex.: interagir disponível)

var _joy_finger := -1
var _joy_center := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _drag_finger := -1
var _drag_last := Vector2.ZERO
var _button_fingers := {}  # finger -> button id
var _pressed := {}  # button id -> true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Settings.changed.connect(queue_redraw)


func _scale() -> float:
	return float(Settings.get_value("controls_scale"))


func button_center(b: Array) -> Vector2:
	var sz := get_viewport_rect().size
	var custom: Dictionary = Settings.get_value("button_offsets")
	var base_off: Vector2 = b[3]
	if custom.has(b[0]):
		base_off = Vector2(float(custom[b[0]][0]), float(custom[b[0]][1]))
	var off: Vector2 = base_off * _scale()
	if b in TOP_BUTTONS:
		return Vector2(sz.x + off.x, off.y)
	return sz + off


static func button_def(id: String) -> Array:
	for b in BUTTONS + TOP_BUTTONS:
		if b[0] == id:
			return b
	return []


## Botões contextuais: USAR só com algo para interagir; HABIL. só desbloqueada.
## No modo de edição todos aparecem (para poder posicioná-los).
func is_shown(id: String) -> bool:
	if edit_mode:
		return true
	match id:
		"interact": return highlight.get("interact", false) or _pressed.has("interact")
		"skill": return not skill_locked
	return true


func is_held(id: String) -> bool:
	return _pressed.has(id)


## O joystick está empurrado até a borda (corrida automática).
func wants_run() -> bool:
	return _joy_finger != -1 and joy_vector.length() >= AUTO_RUN


func _button_at(pos: Vector2) -> Array:
	for b in BUTTONS + TOP_BUTTONS:
		if not is_shown(b[0]):
			continue
		if pos.distance_to(button_center(b)) <= float(b[4]) * _scale() * 1.1:
			return b
	return []


func _input(event: InputEvent) -> void:
	if not visible or (get_tree().paused and not edit_mode):
		return
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)


func _touch(finger: int, pos: Vector2, pressed: bool) -> void:
	if edit_mode:
		_edit_touch(finger, pos, pressed)
		return
	if pressed:
		var b := _button_at(pos)
		if not b.is_empty():
			_button_fingers[finger] = b[0]
			_press(b)
			get_viewport().set_input_as_handled()
			return
		if pos.x < get_viewport_rect().size.x * 0.42 and pos.y > get_viewport_rect().size.y * 0.25 and _joy_finger == -1:
			_joy_finger = finger
			_joy_center = pos
			_joy_pos = pos
			_update_joy()
			get_viewport().set_input_as_handled()
			return
		if pos.x >= get_viewport_rect().size.x * 0.42 and _drag_finger == -1:
			_drag_finger = finger
			_drag_last = pos
	else:
		if _button_fingers.has(finger):
			_release(_button_fingers[finger])
			_button_fingers.erase(finger)
		if finger == _joy_finger:
			_joy_finger = -1
			joy_vector = Vector2.ZERO
			_apply_joy()
		if finger == _drag_finger:
			_drag_finger = -1
	queue_redraw()


func _drag(finger: int, pos: Vector2, relative: Vector2) -> void:
	if edit_mode:
		if finger == _edit_finger:
			_move_button(_edit_id, pos)
		return
	if finger == _joy_finger:
		_joy_pos = pos
		_update_joy()
	elif finger == _drag_finger:
		drag_right.emit(relative.x)
		_drag_last = pos


func _update_joy() -> void:
	var r := JOY_RADIUS * _scale()
	var d := (_joy_pos - _joy_center)
	if d.length() > r:
		# joystick "segue" o dedo quando passa do limite
		_joy_center = _joy_pos - d.normalized() * r
		d = _joy_pos - _joy_center
	joy_vector = d / r
	if joy_vector.length() < 0.12:
		joy_vector = Vector2.ZERO
	_apply_joy()
	queue_redraw()


func _apply_joy() -> void:
	_set_axis("move_left", "move_right", joy_vector.x)
	_set_axis("move_forward", "move_back", joy_vector.y)


func _set_axis(neg: String, pos: String, v: float) -> void:
	if v < 0.0:
		Input.action_press(neg, -v)
		Input.action_release(pos)
	elif v > 0.0:
		Input.action_press(pos, v)
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _press(b: Array) -> void:
	_pressed[b[0]] = true
	if b[0] == "skill" and skill_locked:
		Events.message("MSG_SKILL_LOCKED")
		return
	Input.action_press(b[1])
	queue_redraw()


func _release(id: String) -> void:
	_pressed.erase(id)
	for b in BUTTONS + TOP_BUTTONS:
		if b[0] == id:
			Input.action_release(b[1])
	queue_redraw()


func _edit_touch(finger: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var b := _button_at(pos)
		if not b.is_empty():
			_edit_finger = finger
			_edit_id = b[0]
			get_viewport().set_input_as_handled()
	elif finger == _edit_finger:
		_edit_finger = -1
		_edit_id = ""
		Settings.save_settings()


## Converte a posição na tela em offset relativo ao canto do botão e guarda.
func _move_button(id: String, pos: Vector2) -> void:
	var sz := get_viewport_rect().size
	var is_top := false
	for b in TOP_BUTTONS:
		if b[0] == id:
			is_top = true
	pos = pos.clamp(Vector2(40, 40), sz - Vector2(40, 40))
	var off := (Vector2(pos.x - sz.x, pos.y) if is_top else pos - sz) / _scale()
	var custom: Dictionary = Settings.get_value("button_offsets")
	custom = custom.duplicate()
	custom[id] = [off.x, off.y]
	Settings.values.button_offsets = custom
	queue_redraw()


func reset_layout() -> void:
	Settings.set_value("button_offsets", {})
	queue_redraw()


## Solta tudo (ao pausar / abrir menus) para não deixar ações presas.
func release_all() -> void:
	for f in _button_fingers.keys():
		_release(_button_fingers[f])
	_button_fingers.clear()
	_joy_finger = -1
	_drag_finger = -1
	joy_vector = Vector2.ZERO
	_apply_joy()
	queue_redraw()


func _draw() -> void:
	var alpha := float(Settings.get_value("controls_opacity"))
	var font := ThemeDB.fallback_font
	if edit_mode:
		draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0, 0, 0.35))
	# joystick
	if _joy_finger != -1:
		draw_circle(_joy_center, JOY_RADIUS * _scale(), Color(1, 1, 1, 0.12 * alpha / 0.75))
		draw_arc(_joy_center, JOY_RADIUS * _scale(), 0, TAU, 40, Color(1, 1, 1, 0.5 * alpha), 3.0)
		var knob := Color(UiTheme.ACCENT, 0.7 * alpha) if wants_run() else Color(1, 1, 1, 0.45 * alpha)
		draw_circle(_joy_center + joy_vector * JOY_RADIUS * _scale(), KNOB_RADIUS * _scale(), knob)
	else:
		var hint := Vector2(200, get_viewport_rect().size.y - 190)
		draw_arc(hint, JOY_RADIUS * _scale(), 0, TAU, 40, Color(1, 1, 1, 0.22 * alpha), 3.0)
		draw_circle(hint, KNOB_RADIUS * _scale(), Color(1, 1, 1, 0.15 * alpha))
	# botões
	for b in BUTTONS + TOP_BUTTONS:
		if not is_shown(b[0]):
			continue
		var c := button_center(b)
		var r := float(b[4]) * _scale()
		var on: bool = _pressed.has(b[0])
		var base := Color(0.1, 0.1, 0.1, 0.55 * alpha)
		if on:
			base = Color(UiTheme.ACCENT, 0.85 * alpha)
		elif highlight.get(b[0], false):
			base = Color(0.25, 0.55, 0.3, 0.7 * alpha)
		draw_circle(c, r, base)
		var ring := Color(1, 1, 1, 0.7 * alpha)
		if b[0] == "skill" and skill_locked:
			ring = Color(0.5, 0.5, 0.5, 0.6 * alpha)
		draw_arc(c, r, 0, TAU, 36, ring, 3.0)
		var text := tr(b[2])
		var icon := UiIcons.get_icon("btn_" + String(b[0]))
		var top: bool = b in TOP_BUTTONS
		if b[0] == "skill" and skill_text != "":
			icon = null
			text = skill_text
		if icon:
			# ícone pixel art (nítido) + rótulo pequeno embaixo (só nos botões de ação)
			var isz := r * (1.05 if top else 0.95)
			var ic := c - Vector2(isz, isz) / 2.0 - Vector2(0, 0 if top else r * 0.14)
			draw_texture_rect(icon, Rect2(ic, Vector2(isz, isz)), false, Color(1, 1, 1, alpha))
			if not top:
				var fs2 := int(clampf(r * 0.22, 11, 17))
				var tw2 := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs2).x
				var tp := c + Vector2(-tw2 / 2.0, r * 0.62)
				draw_string_outline(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 3, Color(0, 0, 0, 0.8 * alpha))
				draw_string(font, tp, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(1, 1, 1, alpha))
			continue
		var fs := int(clampf(r * 0.36, 14, 26))
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string_outline(font, c + Vector2(-tw / 2.0, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8 * alpha))
		draw_string(font, c + Vector2(-tw / 2.0, fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, alpha))
