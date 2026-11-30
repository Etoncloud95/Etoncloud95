## Base comum dos painéis em tela cheia (título, botão Fechar, área de conteúdo).
class_name FullPanel
extends PanelContainer

signal closed

var body: VBoxContainer
var title_label: Label


func _init() -> void:
	theme = UiTheme.get_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 40
	offset_right = -40
	offset_top = 24
	offset_bottom = -24
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	var head := HBoxContainer.new()
	title_label = UiTheme.label("", 34, UiTheme.ACCENT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	head.add_child(UiTheme.big_button(tr("BTN_CLOSE"), func(): closed.emit(), 200))
	root.add_child(head)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)


func clear_body() -> void:
	for c in body.get_children():
		c.queue_free()


func scroll_list(min_w := 0.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.x = min_w
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v


## Linha "texto ........ [botão]" com altura adequada ao toque.
static func row(text: String, button_text: String, cb: Callable, enabled := true) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := UiTheme.label(text, 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	if button_text != "":
		var b := UiTheme.big_button(button_text, cb, 170)
		b.custom_minimum_size.y = 58
		b.disabled = not enabled
		h.add_child(b)
	return h
