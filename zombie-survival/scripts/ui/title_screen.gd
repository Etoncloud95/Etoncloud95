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
	for sheet in ["zombie_common", "boss_brute", "zombie_fast"]:
		var tr_ := TextureRect.new()
		tr_.texture = PixelSpriteFactory.portrait(sheet)
		tr_.custom_minimum_size = Vector2(220, 220)
		tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr_.modulate = Color(1, 1, 1, 0.5)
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
	if SaveSystem.has_save():
		var info := SaveSystem.save_info()
		var cont := UiTheme.big_button(tr("BTN_CONTINUE"), _continue, 380)
		if not info.is_empty():
			cont.text = tr("BTN_CONTINUE_INFO") % [tr(Config.characters.get(info.character, {}).get("name_key", "")), int(info.level)]
		_menu.add_child(cont)
		_menu.add_child(UiTheme.big_button(tr("BTN_NEW_GAME"), _confirm_new, 380))
	else:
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


func _continue() -> void:
	var info := Game.continue_game()
	if not info.ok:
		var known := ["newer_version", "checksum_mismatch", "invalid_format", "invalid_data"]
		if info.error in known:
			_alert(tr("LOAD_FAILED_" + String(info.error).to_upper()))
		else:
			_alert(tr("LOAD_FAILED_GENERIC") % info.error)


func _confirm_new() -> void:
	var d := ConfirmationDialog.new()
	d.theme = UiTheme.get_theme()
	d.dialog_text = tr("NEW_GAME_CONFIRM")
	d.ok_button_text = tr("BTN_CONFIRM")
	d.cancel_button_text = tr("BTN_BACK")
	d.confirmed.connect(func(): Game.goto(Game.SELECT_SCENE))
	add_child(d)
	d.popup_centered(Vector2i(720, 260))


func _alert(text: String) -> void:
	var d := AcceptDialog.new()
	d.theme = UiTheme.get_theme()
	d.dialog_text = text
	add_child(d)
	d.popup_centered(Vector2i(720, 260))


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
