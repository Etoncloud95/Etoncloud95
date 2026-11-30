## Painel de configurações (idioma, volumes, sensibilidade, mira, controles, qualidade).
class_name SettingsPanel
extends PanelContainer

signal closed


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(760, 0)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(740, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	scroll.add_child(v)
	v.add_child(UiTheme.label(tr("SETTINGS_TITLE"), 34, UiTheme.ACCENT))

	var lang := OptionButton.new()
	lang.custom_minimum_size.y = 60
	var langs := ["auto", "pt_BR", "en"]
	for i in langs.size():
		lang.add_item(tr("LANG_" + langs[i].to_upper()), i)
	lang.selected = maxi(langs.find(Settings.get_value("language")), 0)
	lang.item_selected.connect(func(i):
		Settings.set_value("language", langs[i])
		_build.call_deferred())
	_row(v, "SET_LANGUAGE", lang)

	_slider(v, "SET_MUSIC", "music_volume", 0.0, 1.0)
	_slider(v, "SET_SFX", "sfx_volume", 0.0, 1.0)
	_slider(v, "SET_CAMERA_SENS", "camera_sensitivity", 0.3, 2.5)
	_slider(v, "SET_AIM_SENS", "aim_sensitivity", 0.3, 2.5)
	_slider(v, "SET_AUTO_AIM", "auto_aim_strength", 0.0, 1.0)
	_slider(v, "SET_CONTROLS_SCALE", "controls_scale", 0.7, 1.4)
	_slider(v, "SET_CONTROLS_OPACITY", "controls_opacity", 0.25, 1.0)

	var run := CheckButton.new()
	run.button_pressed = Settings.get_value("run_toggle")
	run.toggled.connect(func(on): Settings.set_value("run_toggle", on))
	_row(v, "SET_RUN_TOGGLE", run)

	var vib := CheckButton.new()
	vib.button_pressed = Settings.get_value("vibration")
	vib.toggled.connect(func(on): Settings.set_value("vibration", on))
	_row(v, "SET_VIBRATION", vib)

	var q := OptionButton.new()
	q.custom_minimum_size.y = 60
	var qs := ["auto", "low", "medium", "high"]
	for i in qs.size():
		q.add_item(tr("QUALITY_" + qs[i].to_upper()), i)
	q.selected = maxi(qs.find(String(Settings.get_value("quality"))), 0)
	q.item_selected.connect(func(i): Settings.set_value("quality", qs[i]))
	_row(v, "SET_QUALITY", q)

	v.add_child(UiTheme.big_button(tr("BTN_BACK"), func(): closed.emit()))


func _row(parent: Control, key: String, control: Control) -> void:
	var h := HBoxContainer.new()
	var l := UiTheme.label(tr(key), 24)
	l.custom_minimum_size.x = 330
	h.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(control)
	parent.add_child(h)


func _slider(parent: Control, key: String, setting: String, lo: float, hi: float) -> void:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = float(Settings.get_value(setting))
	s.custom_minimum_size.y = 50
	s.value_changed.connect(func(val): Settings.set_value(setting, val))
	_row(parent, key, s)
