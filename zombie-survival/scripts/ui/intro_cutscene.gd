## Cena de abertura de um novo jogo: o mapa inteiro aparece enquanto a história
## surge em frases; no fim, a câmera dá zoom na área onde o jogo vai começar
## (marcador piscando + nome da área). "Pular" (ou toque, depois da primeira
## frase) vai direto ao jogo.
extends Control

const LINES := ["INTRO_1", "INTRO_2", "INTRO_3", "INTRO_4", "INTRO_5"]
const LINE_TIME := 3.4
const ZOOM_TIME := 3.2
const ZOOM := 3.6
const MAP_SIZE := Vector2(1024, 765)

var _map: TextureRect
var _marker: Control
var _text: Label
var _area: Label
var _t := 0.0
var _line := -1
var _leaving := false
## Local de início (pixels da ilustração).
var _target_px := MAP_SIZE / 2.0
## Objetivo final (pixels da ilustração) e nome.
var _goal_px := Vector2(-1, -1)
var _goal_name := ""


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_map = TextureRect.new()
	_map.texture = preload("res://assets/ui/world_map.jpg")
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.modulate = Color(0.62, 0.58, 0.52, 0.0)
	add_child(_map)
	_marker = Control.new()
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(_draw_marker)
	add_child(_marker)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.25)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_text = UiTheme.label("", 34)
	_text.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_text.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_text.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_text.offset_bottom = -70
	_text.custom_minimum_size = Vector2(1000, 0)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	_area = UiTheme.label("", 40, UiTheme.ACCENT)
	_area.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_area.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_area.offset_top = 60
	_area.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_area.modulate.a = 0.0
	add_child(_area)
	var skip := UiTheme.big_button(tr("BTN_SKIP"), _leave, 200)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -24
	skip.offset_top = 24
	add_child(skip)
	var st: Array = Session.world_state.start
	if st.size() == 3:
		var p := Vector2(float(st[0]), float(st[2]))
		_target_px = MapView.IMG_ORIGIN + (p - MapView.WORLD_ORIGIN) * MapView.IMG_SCALE
		var area := RegionDemo.area_of(p)
		if area != "":
			_area.text = tr("INTRO_HERE") + ": " + tr("AREA_" + area)
	var obj: String = Session.world_state.objective
	if RegionDemo.OBJECTIVES.has(obj):
		var g: Vector2 = RegionDemo.OBJECTIVES[obj]
		_goal_px = MapView.IMG_ORIGIN + (g - MapView.WORLD_ORIGIN) * MapView.IMG_SCALE
		_goal_name = tr("OBJ_" + obj)
		_area.text += "\n" + tr("INTRO_GOAL") % _goal_name
	Audio.play_music("music_menu")


## Retângulo do mapa inteiro na tela (proporção mantida, centralizado).
func _fit() -> Rect2:
	var k := minf(size.x / MAP_SIZE.x, size.y / MAP_SIZE.y)
	var s := MAP_SIZE * k
	return Rect2((size - s) / 2.0, s)


func _zoom_t() -> float:
	return clampf((_t - LINES.size() * LINE_TIME) / ZOOM_TIME, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var fit := _fit()
	var k := fit.size.x / MAP_SIZE.x
	var z := smoothstep(0.0, 1.0, _zoom_t())
	var scale_f := lerpf(1.0, ZOOM, z)
	# do mapa inteiro (centralizado) até o local de início no centro da tela
	var pos_full := fit.position
	var pos_zoom := size / 2.0 - _target_px * k * ZOOM
	_map.position = pos_full.lerp(pos_zoom, z)
	_map.size = fit.size * scale_f
	_map.modulate.a = clampf(_t / 1.5, 0.0, 1.0)
	_marker.queue_redraw()
	var line := int(_t / LINE_TIME)
	if line < LINES.size():
		if line != _line:
			_line = line
			_text.text = tr(LINES[line])
		var lt := fmod(_t, LINE_TIME)
		_text.modulate.a = clampf(minf(lt / 0.5, (LINE_TIME - lt) / 0.5), 0.0, 1.0)
	else:
		_text.modulate.a = 0.0
		_area.modulate.a = clampf(_zoom_t() * 3.0, 0.0, 1.0)
		if _t > LINES.size() * LINE_TIME + ZOOM_TIME + 1.2:
			_leave()


func marker_pos() -> Vector2:
	return _map.position + _target_px * (_map.size.x / MAP_SIZE.x)


func goal_pos() -> Vector2:
	return _map.position + _goal_px * (_map.size.x / MAP_SIZE.x)


func _draw_marker() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 6.0)
	# objetivo final: ponto amarelo (aparece com a última frase da história)
	if _goal_px.x >= 0.0 and _t > (LINES.size() - 1) * LINE_TIME:
		var g := goal_pos()
		var ga := clampf((_t - (LINES.size() - 1) * LINE_TIME) / 0.6, 0.0, 1.0)
		_marker.draw_circle(g, 13.0 + pulse * 4.0, Color(0, 0, 0, ga))
		_marker.draw_circle(g, 10.0 + pulse * 4.0, Color(1, 0.85, 0.1, ga))
		var font := ThemeDB.fallback_font
		_marker.draw_string_outline(font, g + Vector2(20, 8), _goal_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, ga))
		_marker.draw_string(font, g + Vector2(20, 8), _goal_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.88, 0.3, ga))
	if _zoom_t() <= 0.0:
		return
	var p := marker_pos()
	var a := clampf(_zoom_t() * 2.0, 0.0, 1.0)
	_marker.draw_circle(p, 9.0, Color(1, 0.2, 0.15, a))
	_marker.draw_arc(p, 16.0 + pulse * 10.0, 0, TAU, 32, Color(1, 0.3, 0.2, a * (1.0 - pulse * 0.6)), 3.0)
	_marker.draw_arc(p, 9.0, 0, TAU, 24, Color(0, 0, 0, a), 2.0)


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if tap and _t > LINE_TIME:
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	Game.goto(Game.WORLD_SCENE)
