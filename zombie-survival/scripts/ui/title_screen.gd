## Tela inicial.
extends Control

var _menu: VBoxContainer


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# fileira de zumbis pixelados como decoração
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.position.y = -230
	row.add_theme_constant_override("separation", 30)
	add_child(row)
	for id in ["walker", "runner", "brute", "screamer"]:
		var tr_ := TextureRect.new()
		tr_.texture = PixelSpriteFactory.portrait(Config.enemy(id).palette, "zombie", 6)
		tr_.modulate = Color(1, 1, 1, 0.55)
		row.add_child(tr_)
	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.position.y = -80
	_menu.add_theme_constant_override("separation", 18)
	add_child(_menu)
	_build()
	Audio.play_music("music_night")


func _build() -> void:
	for c in _menu.get_children():
		c.queue_free()
	var title := UiTheme.label(tr("GAME_TITLE"), 64, UiTheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(title)
	var sub := UiTheme.label(tr("GAME_SUBTITLE"), 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(sub)
	_menu.add_child(UiTheme.big_button(tr("BTN_PLAY"), func(): Game.goto(Game.SELECT_SCENE), 380))
	_menu.add_child(UiTheme.big_button(tr("BTN_SETTINGS"), _open_settings, 380))
	var survive := UiTheme.big_button(tr("BTN_SURVIVE_MODE"), func(): pass, 380)
	survive.disabled = true
	survive.tooltip_text = tr("SURVIVE_SOON")
	_menu.add_child(survive)
	if not OS.has_feature("mobile"):
		_menu.add_child(UiTheme.big_button(tr("BTN_QUIT"), func(): get_tree().quit(), 380))
	var ver := UiTheme.label(tr("BUILD_NOTE"), 16, Color(1, 1, 1, 0.5))
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(ver)


func _open_settings() -> void:
	_menu.visible = false
	var s := SettingsPanel.new()
	s.grow_horizontal = Control.GROW_DIRECTION_BOTH
	s.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(s)
	s.closed.connect(func():
		s.queue_free()
		_build()
		_menu.visible = true)
