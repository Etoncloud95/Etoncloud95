## Cena de abertura de um novo jogo: a ilustração do mapa se aproxima devagar
## enquanto a história aparece em frases. Toque em "Pular" (ou na tela, depois
## da primeira frase) para ir direto ao jogo.
extends Control

const LINES := ["INTRO_1", "INTRO_2", "INTRO_3", "INTRO_4"]
const LINE_TIME := 3.4

var _map: TextureRect
var _text: Label
var _t := 0.0
var _line := -1
var _leaving := false


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_map = TextureRect.new()
	_map.texture = preload("res://assets/ui/world_map.jpg")
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map.modulate = Color(0.55, 0.5, 0.45, 0.0)
	_map.pivot_offset = Vector2(640, 360)
	add_child(_map)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_text = UiTheme.label("", 34)
	_text.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_text.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_text.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_text.offset_bottom = -110
	_text.custom_minimum_size = Vector2(1000, 0)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	var skip := UiTheme.big_button(tr("BTN_SKIP"), _leave, 200)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_right = -24
	skip.offset_top = 24
	add_child(skip)
	Audio.play_music("music_menu")


func _process(delta: float) -> void:
	_t += delta
	_map.pivot_offset = size / 2.0
	_map.scale = Vector2.ONE * (1.0 + _t * 0.018)
	_map.modulate.a = clampf(_t / 1.5, 0.0, 1.0)
	var line := int(_t / LINE_TIME)
	if line != _line:
		_line = line
		if line >= LINES.size():
			_leave()
			return
		_text.text = tr(LINES[line])
	var lt := fmod(_t, LINE_TIME)
	_text.modulate.a = clampf(minf(lt / 0.5, (LINE_TIME - lt) / 0.5), 0.0, 1.0)


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if tap and _t > LINE_TIME:
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	Game.goto(Game.WORLD_SCENE)
