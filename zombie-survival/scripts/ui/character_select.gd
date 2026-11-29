## Seleção de personagem (seção 5): três personagens disponíveis desde o início.
extends Control


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 40
	v.offset_right = -40
	v.offset_top = 24
	v.offset_bottom = -24
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_child(UiTheme.big_button(tr("BTN_BACK"), func(): Game.goto(Game.TITLE_SCENE), 180))
	var t := UiTheme.label(tr("SELECT_TITLE"), 40, UiTheme.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(t)
	var pad := Control.new()
	pad.custom_minimum_size.x = 180
	head.add_child(pad)
	v.add_child(head)
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 28)
	v.add_child(cards)
	for id in Config.characters:
		cards.add_child(_card(id, Config.characters[id]))


func _card(id: String, def: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(340, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var portrait := TextureRect.new()
	portrait.texture = PixelSpriteFactory.portrait(def.sheet)
	portrait.custom_minimum_size = Vector2(300, 260)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(portrait)
	var title_l := UiTheme.label(tr(def.name_key), 32, UiTheme.ACCENT)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title_l)
	var sub := UiTheme.label(tr(def.title_key), 20, Color(1, 1, 1, 0.75))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var desc := UiTheme.label(tr(def.desc_key), 20)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(300, 60)
	v.add_child(desc)
	var stats := UiTheme.label(tr("SELECT_STATS_TBD"), 16, Color(1, 1, 1, 0.6))
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.custom_minimum_size.x = 300
	v.add_child(stats)
	v.add_child(UiTheme.big_button(tr("BTN_SELECT"), func(): Game.start_game(id), 300))
	return p
