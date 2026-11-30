## Tema visual consistente para telas móveis (botões grandes, fontes legíveis).
class_name UiTheme
extends RefCounted

const BG := Color("#1b1f1a")
const PANEL := Color(0.08, 0.1, 0.08, 0.92)
const ACCENT := Color("#d9a441")
const TEXT := Color("#f2efe6")
const DANGER := Color("#c0392b")
const ENERGY := Color("#e8c547")

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 24
	t.set_color("font_color", "Label", TEXT)
	t.set_constant("outline_size", "Label", 6)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_stylebox("normal", "Button", _box(Color("#3a3f35"), ACCENT.darkened(0.4)))
	t.set_stylebox("hover", "Button", _box(Color("#4a5043"), ACCENT))
	t.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.2), ACCENT))
	t.set_stylebox("disabled", "Button", _box(Color("#2a2d27"), Color("#444")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", Color.BLACK)
	t.set_font_size("font_size", "Button", 26)
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, ACCENT.darkened(0.5), 14))
	t.set_stylebox("panel", "Panel", _box(PANEL, ACCENT.darkened(0.5), 14))
	t.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.9), 6))
	t.set_stylebox("fill", "ProgressBar", _box(DANGER, Color(0, 0, 0, 0), 6))
	t.set_icon("grabber", "HSlider", _circle_icon(28, ACCENT))
	t.set_icon("grabber_highlight", "HSlider", _circle_icon(28, ACCENT.lightened(0.2)))
	t.set_stylebox("slider", "HSlider", _box(Color("#444"), Color("#222"), 6))
	_theme = t
	return t


static func _box(bg: Color, border: Color, radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func _circle_icon(size: int, c: Color) -> ImageTexture:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var r := size / 2.0
	for y in size:
		for x in size:
			if Vector2(x + 0.5 - r, y + 0.5 - r).length() <= r - 1:
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func big_button(text_key: String, cb: Callable, min_w := 320) -> Button:
	var b := Button.new()
	b.text = text_key
	b.custom_minimum_size = Vector2(min_w, 72)
	b.pressed.connect(func():
		Audio.play("ui_click")
		cb.call())
	return b


static func label(text: String, size := 24, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
