## HUD da partida + menus em jogo (inventário, pausa, configurações, morte).
class_name Hud
extends CanvasLayer

var world: Node
var player: Player
var touch: TouchControls

var _health_bar: ProgressBar
var _energy_bar: ProgressBar
var _health_text: Label
var _energy_text: Label
var _weapon_label: Label
var _ammo_label: Label
var _clock: Label
var _prompt: Label
var _messages: VBoxContainer
var _marker: Control
var _overlay: Control  # menu aberto no momento
var _death: Control
var _reload_bar: ProgressBar
var _xp_bar: ProgressBar
var _level_label: Label
var _coins_label: Label
var _tracker: VBoxContainer
var _banner: Label
var minimap: MapView
var _reload_total := 0.0
var _reload_left := 0.0
## Clarão vermelho na tela ao levar dano.
var damage_flash: ColorRect
var weapon_icon: TextureRect
var _flash_tween: Tween
## Indicadores de direção do dano: [[ângulo na tela, tempo restante]].
var _hits: Array = []
## Seta até a Base Segura (enquanto ela não estiver ativa).
var guide_visible := false
var _guide_target: Node3D
var _guide_goal := false
var _won_panel: Control
var _tip_panel: PanelContainer
var _tip_label: Label
var _tips: Array[String] = []
var _tip_left := 0.0
var _tip_loot_shown := false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind(w: Node) -> void:
	world = w
	player = w.player
	var root := Control.new()
	root.theme = UiTheme.get_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# marcador de alvo (desenhado sobre o mundo)
	_marker = Control.new()
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(_draw_marker)
	root.add_child(_marker)

	damage_flash = ColorRect.new()
	damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_flash.color = Color(0.85, 0.0, 0.0, 0.0)
	damage_flash.visible = false
	root.add_child(damage_flash)

	# dicas iniciais (topo-centro, abaixo do relógio)
	_tip_panel = PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.05, 0.05, 0.04, 0.78)
	tsb.border_color = UiTheme.ACCENT
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 16
	tsb.content_margin_right = 16
	tsb.content_margin_top = 8
	tsb.content_margin_bottom = 8
	_tip_panel.add_theme_stylebox_override("panel", tsb)
	_tip_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tip_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip_panel.offset_top = 118
	_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.visible = false
	_tip_label = UiTheme.label("", 22)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_panel.add_child(_tip_label)
	root.add_child(_tip_panel)

	# barras (topo-esquerda)
	var stats := VBoxContainer.new()
	stats.position = Vector2(24, 20)
	stats.add_theme_constant_override("separation", 6)
	root.add_child(stats)
	_health_bar = _bar(UiTheme.DANGER)
	_health_text = _bar_label(_health_bar)
	stats.add_child(_health_bar)
	_energy_bar = _bar(UiTheme.ENERGY)
	_energy_text = _bar_label(_energy_bar)
	stats.add_child(_energy_bar)
	# arma e munição: painel grande no centro-baixo (sempre visível)
	var wpanel := PanelContainer.new()
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = Color(0, 0, 0, 0.45)
	wsb.set_corner_radius_all(10)
	wsb.content_margin_left = 18
	wsb.content_margin_right = 18
	wsb.content_margin_top = 4
	wsb.content_margin_bottom = 6
	wpanel.add_theme_stylebox_override("panel", wsb)
	wpanel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wpanel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	wpanel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	wpanel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	wpanel.offset_bottom = -14
	root.add_child(wpanel)
	var wcol := VBoxContainer.new()
	wcol.add_theme_constant_override("separation", 0)
	wpanel.add_child(wcol)
	var wbox := HBoxContainer.new()
	wbox.add_theme_constant_override("separation", 18)
	wbox.alignment = BoxContainer.ALIGNMENT_CENTER
	weapon_icon = TextureRect.new()
	weapon_icon.custom_minimum_size = Vector2(48, 48)
	weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wbox.add_child(weapon_icon)
	_weapon_label = UiTheme.label("", 24, UiTheme.ACCENT)
	_weapon_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ammo_label = UiTheme.label("", 40)
	wbox.add_child(_weapon_label)
	wbox.add_child(_ammo_label)
	wcol.add_child(wbox)
	_reload_bar = _bar(Color("#7fb3d5"))
	_reload_bar.custom_minimum_size = Vector2(200, 8)
	_reload_bar.size_flags_horizontal = Control.SIZE_FILL
	_reload_bar.visible = false
	wcol.add_child(_reload_bar)
	var xp_row := HBoxContainer.new()
	xp_row.add_theme_constant_override("separation", 10)
	_level_label = UiTheme.label("", 20, UiTheme.ACCENT)
	xp_row.add_child(_level_label)
	_xp_bar = _bar(Color("#8e6bd1"))
	_xp_bar.custom_minimum_size = Vector2(170, 14)
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_row.add_child(_xp_bar)
	_coins_label = UiTheme.label("", 20, UiTheme.ENERGY)
	xp_row.add_child(_coins_label)
	stats.add_child(xp_row)
	_tracker = VBoxContainer.new()
	stats.add_child(_tracker)

	# relógio (topo-centro)
	_clock = UiTheme.label("", 26)
	_clock.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_clock.position.y = 16
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(_clock)

	# mensagens
	_messages = VBoxContainer.new()
	_messages.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_messages.position.y = 200
	_messages.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_messages.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(_messages)

	# aviso de interação (centro-baixo, acima dos controles)
	_prompt = UiTheme.label("", 26)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position.y = -250
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt)

	# minimapa (topo-direita, abaixo dos botões)
	minimap = MapView.new()
	minimap.world = w
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-200, 100)
	minimap.size = Vector2(176, 176)
	minimap.custom_minimum_size = Vector2(176, 176)
	minimap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(minimap)
	minimap.offset_left = -200
	minimap.offset_right = -24
	minimap.offset_top = 100
	minimap.offset_bottom = 276

	# aviso de horda
	_banner = UiTheme.label("", 34, UiTheme.DANGER)
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position.y = -170
	_banner.visible = false
	root.add_child(_banner)

	touch = TouchControls.new()
	touch.visible = Settings.touch_controls_visible()
	root.add_child(touch)
	touch.drag_right.connect(_on_drag)

	# sinais
	player.health.changed.connect(func(c, m): _set_bar(_health_bar, _health_text, c, m))
	player.energy.changed.connect(func(c, m): _set_bar(_energy_bar, _energy_text, c, m))
	_set_bar(_health_bar, _health_text, player.health.current, player.health.max_health)
	_set_bar(_energy_bar, _energy_text, player.energy.current, player.energy.max_energy)
	player.weapons.weapon_changed.connect(func(_id): _refresh_weapon())
	player.weapons.ammo_changed.connect(func(_m, _r): _refresh_weapon())
	player.weapons.reload_started.connect(func(t):
		_reload_total = t
		_reload_left = t
		_reload_bar.visible = true)
	player.weapons.reload_finished.connect(func(): _reload_bar.visible = false)
	player.interaction_target_changed.connect(_on_interaction_target)
	player.died.connect(_on_player_died)
	Events.hud_message.connect(_on_message)
	Events.player_damaged.connect(_on_player_damaged)
	Events.player_hit_from.connect(_on_hit_from)
	Events.objective_reached.connect(_on_objective_reached)
	Events.open_recovery.connect(open_recovery)
	Events.open_base.connect(open_base)
	Events.mission_updated.connect(func(_id): _refresh_tracker())
	Session.progression.xp_changed.connect(func(_x, _l, _n): _refresh_progress())
	Session.progression.coins_changed.connect(func(_c): _refresh_progress())
	w.death_system.respawned.connect(_on_respawned)
	Events.time_of_day_changed.connect(_on_time)
	Settings.changed.connect(func(): touch.visible = Settings.touch_controls_visible())
	_refresh_weapon()
	_refresh_progress()
	_refresh_tracker()


func _bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(320, 26)
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(6)
	b.add_theme_stylebox_override("fill", fill)
	return b


func _bar_label(bar: ProgressBar) -> Label:
	var l := UiTheme.label("", 18)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)
	return l


func _set_bar(bar: ProgressBar, text: Label, cur: float, mx: float) -> void:
	bar.max_value = mx
	bar.value = cur
	text.text = "%d / %d" % [ceili(cur), int(mx)]


func _refresh_weapon() -> void:
	var w := player.weapons
	if w.current_id() == "":
		_weapon_label.text = ""
		_ammo_label.text = ""
		return
	_weapon_label.text = tr(w.current_def().name_key)
	weapon_icon.texture = UiIcons.get_icon(w.current_id())
	if w.is_infinite():
		_ammo_label.text = "∞"
		_ammo_label.add_theme_color_override("font_color", UiTheme.TEXT)
	elif w.is_firearm():
		_ammo_label.text = "%d / %d" % [w.magazine(), w.reserve()]
		var low := w.magazine() == 0 or (w.magazine() + w.reserve()) <= int(w.current_def().magazine) / 3
		_ammo_label.add_theme_color_override("font_color", UiTheme.DANGER if low else UiTheme.TEXT)
	else:
		_ammo_label.text = tr("INV_LEVEL") % (player.inventory.weapon_level(w.current_id()) + 1)
		_ammo_label.add_theme_color_override("font_color", UiTheme.TEXT)


func _refresh_progress() -> void:
	var pr := Session.progression
	_level_label.text = tr("HUD_LEVEL") % pr.level
	_xp_bar.max_value = pr.xp_to_next()
	_xp_bar.value = pr.xp
	_coins_label.text = tr("HUD_COINS") % pr.coins
	touch.skill_locked = pr.active_skill() == ""


func _refresh_tracker() -> void:
	if world.missions == null:
		return
	for c in _tracker.get_children():
		c.queue_free()
	if Session.world_state.objective != "" and not Session.world_state.won:
		_tracker.add_child(UiTheme.label("★ " + tr("HUD_FINAL_GOAL") % tr("OBJ_" + Session.world_state.objective), 18, Color(1, 0.86, 0.3)))
	for id in world.missions.active_missions():
		var l := UiTheme.label("▶ %s: %s" % [tr(world.missions.def(id).name_key), world.missions.objective_text(id)], 18, Color("#cfe3a0"))
		_tracker.add_child(l)
	var h: Dictionary = world.missions.horde
	_banner.visible = not h.is_empty() and h.phase in ["prep", "break"]
	if _banner.visible:
		_banner.text = tr("BANNER_HORDE") % ceili(h.time_left) if h.phase == "prep" else tr("BANNER_HORDE_BREAK") % ceili(h.time_left)


func _on_time(hour: float, night: bool) -> void:
	_clock.text = "%s %02d:%02d" % [tr("HUD_NIGHT") if night else tr("HUD_DAY"), int(hour), int(fmod(hour, 1.0) * 60.0)]


func _on_interaction_target(t: Node) -> void:
	_prompt.text = (t.get_prompt() if t and t.has_method("get_prompt") else "")
	touch.highlight["interact"] = t != null
	touch.queue_redraw()


## Ângulo na tela (0 = para cima / à frente da câmera) de um ponto do mundo.
func screen_angle_to(world_pos: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	var right := cam.global_transform.basis.x
	right.y = 0.0
	var v := world_pos - player.global_position
	v.y = 0.0
	return atan2(v.dot(right.normalized()), v.dot(fwd.normalized()))


func _on_hit_from(pos: Vector3) -> void:
	_hits.append([screen_angle_to(pos), 1.0, pos])
	while _hits.size() > 4:
		_hits.pop_front()


## Dicas dos primeiros minutos (novo jogo).
func start_tips() -> void:
	if Session.world_state.tips_done:
		return
	_tips.assign(["TIP_MOVE", "TIP_ATTACK", "TIP_SWITCH", "TIP_BASE"])
	_tip_left = 0.5


func _show_tip(key: String) -> void:
	_tip_label.text = tr(key)
	_tip_panel.visible = true
	_tip_panel.modulate.a = 1.0
	_tip_left = 6.0


func _update_tips(delta: float) -> void:
	if not _tip_loot_shown and not Session.world_state.tips_done and _interaction_has_pickup():
		_tip_loot_shown = true
		_show_tip("TIP_LOOT")
		return
	if _tip_left <= 0.0:
		return
	_tip_left -= delta
	if _tip_panel.visible:
		_tip_panel.modulate.a = clampf(_tip_left / 0.6, 0.0, 1.0)
	if _tip_left <= 0.0:
		_tip_panel.visible = false
		if not _tips.is_empty():
			_show_tip(_tips.pop_front())
		else:
			Session.world_state.tips_done = true


func _interaction_has_pickup() -> bool:
	var t: Node = player.get_interaction_target() if player.has_method("get_interaction_target") else null
	return t is Pickup


func _base_node() -> Node3D:
	return world.region.base if world and world.region else null


func _on_player_damaged(amount: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	damage_flash.visible = true
	damage_flash.color.a = clampf(0.18 + amount / 100.0, 0.18, 0.4)
	_flash_tween = damage_flash.create_tween()
	_flash_tween.tween_property(damage_flash, "color:a", 0.0, 0.35)
	_flash_tween.tween_callback(func(): damage_flash.visible = false)


func _on_message(key: String, args: Array) -> void:
	var text := tr(key)
	if args.size() > 0:
		text = text % args
	var l := UiTheme.label(text, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messages.add_child(l)
	while _messages.get_child_count() > 4:
		_messages.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _on_drag(dx: float) -> void:
	if player.aiming or touch.is_held("attack"):
		player.weapons.adjust_aim(dx)
	elif world.camera_rig:
		world.camera_rig.drag(dx)


func _process(delta: float) -> void:
	if player == null:
		return
	if _reload_bar.visible:
		_reload_left -= delta
		_reload_bar.max_value = _reload_total
		_reload_bar.value = _reload_total - _reload_left
	var sk := ("%d" % ceili(player.skill_cooldown_left())) if player.skill_cooldown_left() > 0.0 else ""
	if touch.skill_text != sk or touch.run_active != player.running:
		touch.skill_text = sk
		touch.run_active = player.running
		touch.queue_redraw()
	for h in _hits:
		h[1] -= delta * 0.9
		h[0] = screen_angle_to(h[2])
	_hits = _hits.filter(func(h): return h[1] > 0.0)
	_guide_target = null
	_guide_goal = false
	var b := _base_node()
	if b != null and not b.is_active():
		_guide_target = b
	elif world.final_objective and not Session.world_state.won:
		_guide_target = world.final_objective
		_guide_goal = true
	guide_visible = _guide_target != null and visible and _death == null and _won_panel == null \
		and player.global_position.distance_to(_guide_target.global_position) > (14.0 if not _guide_goal else 5.0)
	_update_tips(delta)
	_marker.queue_redraw()
	if Input.is_action_just_pressed("pause"):
		if _overlay:
			close_overlay()
		elif _death == null:
			open_pause()
	if Input.is_action_just_pressed("map") and _death == null:
		if _overlay is MapPanel:
			close_overlay()
		elif _overlay == null:
			open_map()
	if Input.is_action_just_pressed("inventory") and _death == null:
		if _overlay is InventoryPanel:
			close_overlay()
		elif _overlay == null:
			open_inventory()


func _draw_marker() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or player == null:
		return
	var sz := _marker.size
	# direção do dano: arco vermelho na borda de um círculo ao redor do centro
	for h in _hits:
		var a: float = h[0] - PI / 2.0
		var rad := minf(sz.x, sz.y) * 0.36
		_marker.draw_arc(sz / 2.0, rad, a - 0.32, a + 0.32, 18, Color(1, 0.12, 0.08, 0.85 * h[1]), 16.0)
	# seta até a Base Segura
	if guide_visible:
		var b := _guide_target
		var ang := screen_angle_to(b.global_position)
		var c := Vector2(sz.x / 2.0, 96)
		var d := Vector2.from_angle(ang - PI / 2.0)
		var side := Vector2(-d.y, d.x)
		var tip := c + d * 22.0
		var pts := PackedVector2Array([tip, c - d * 12.0 + side * 15.0, c - d * 4.0, c - d * 12.0 - side * 15.0])
		var gcol := Color(1.0, 0.85, 0.15, 0.95) if _guide_goal else Color(0.35, 1.0, 0.45, 0.95)
		_marker.draw_colored_polygon(pts, gcol)
		pts.append(tip)
		_marker.draw_polyline(pts, Color(0, 0, 0, 0.9), 2.5)
		var dist := int(player.global_position.distance_to(b.global_position))
		var txt := (tr("GUIDE_GOAL") % [tr("OBJ_" + Session.world_state.objective), dist]) if _guide_goal else tr("GUIDE_BASE") % dist
		var font := ThemeDB.fallback_font
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_marker.draw_string_outline(font, c + Vector2(30, 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color.BLACK)
		_marker.draw_string(font, c + Vector2(30, 7), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.92, 0.5) if _guide_goal else Color(0.75, 1, 0.75))
	var t := player.weapons.current_target
	if t and is_instance_valid(t) and not cam.is_position_behind(AutoAim.aim_point(t)):
		var p := cam.unproject_position(AutoAim.aim_point(t))
		var c := Color(1, 0.3, 0.25, 0.9)
		_marker.draw_arc(p, 26, 0, TAU, 24, c, 3.0)
		for a in [0.0, PI / 2, PI, PI * 1.5]:
			var d := Vector2.from_angle(a)
			_marker.draw_line(p + d * 18, p + d * 34, c, 3.0)
	elif player.aiming:
		var dir := player.weapons.aim_forward()
		var p2 := player.aim_origin() + dir * 12.0
		if not cam.is_position_behind(p2):
			var sp := cam.unproject_position(p2)
			_marker.draw_arc(sp, 14, 0, TAU, 20, Color(1, 1, 1, 0.8), 2.0)


# ------------------------------------------------------------------ menus

func _open(panel: Control) -> void:
	touch.release_all()
	if _overlay:
		_overlay.queue_free()
	_overlay = panel
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.name = "Dim"
	panel.add_to_group("hud_overlay")
	add_child(dim)
	dim.add_child(panel)
	panel.tree_exited.connect(func(): if is_instance_valid(dim): dim.queue_free())
	get_tree().paused = true


func close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null
	get_tree().paused = false


func open_inventory() -> void:
	var inv := InventoryPanel.new()
	_open(inv)
	inv.open(player)
	inv.closed.connect(close_overlay)


func open_pause() -> void:
	var panel := PanelContainer.new()
	panel.theme = UiTheme.get_theme()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	var t := UiTheme.label(tr("PAUSE_TITLE"), 36, UiTheme.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UiTheme.big_button(tr("BTN_RESUME"), close_overlay))
	v.add_child(UiTheme.big_button(tr("BTN_INVENTORY"), open_inventory))
	v.add_child(UiTheme.big_button(tr("BTN_MISSIONS"), open_missions))
	v.add_child(UiTheme.big_button(tr("BTN_MAP"), open_map))
	v.add_child(UiTheme.big_button(tr("BTN_SAVE"), func():
		Events.message("MSG_SAVED" if SaveSystem.save_game("manual") else "MSG_SAVE_FAILED")
		close_overlay()))
	v.add_child(UiTheme.big_button(tr("BTN_SETTINGS"), open_settings))
	v.add_child(UiTheme.big_button(tr("BTN_EDIT_CONTROLS"), start_controls_edit))
	v.add_child(UiTheme.big_button(tr("BTN_QUIT_TITLE"), func():
		if world.autosave:
			SaveSystem.save_game("quit")
		Game.goto(Game.TITLE_SCENE)))
	_open(panel)


## Modo de edição dos controles: arraste os botões; Concluir salva.
func start_controls_edit() -> void:
	close_overlay()
	get_tree().paused = true
	touch.edit_mode = true
	var bar := HBoxContainer.new()
	bar.name = "EditBar"
	bar.theme = UiTheme.get_theme()
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.position.y = 300
	bar.add_theme_constant_override("separation", 16)
	add_child(bar)
	var hint := UiTheme.label(tr("EDIT_CONTROLS_HINT"), 22)
	bar.add_child(hint)
	bar.add_child(UiTheme.big_button(tr("BTN_RESET_LAYOUT"), touch.reset_layout, 240))
	bar.add_child(UiTheme.big_button(tr("BTN_DONE"), func():
		touch.edit_mode = false
		Settings.save_settings()
		bar.queue_free()
		get_tree().paused = false
		touch.queue_redraw(), 200))


func open_missions() -> void:
	var p := MissionsPanel.new()
	_open(p)
	p.open(world.missions)
	p.closed.connect(close_overlay)


func open_map() -> void:
	var p := MapPanel.new()
	_open(p)
	p.open(world)
	p.closed.connect(close_overlay)


func open_recovery(dep: Node) -> void:
	var p := RecoveryPanel.new()
	_open(p)
	p.open(dep, player)
	p.closed.connect(close_overlay)


func open_base(b: Node) -> void:
	var p := BasePanel.new()
	_open(p)
	p.open(b, player, world.missions)
	p.closed.connect(close_overlay)


func open_settings() -> void:
	var s := SettingsPanel.new()
	s.grow_horizontal = Control.GROW_DIRECTION_BOTH
	s.grow_vertical = Control.GROW_DIRECTION_BOTH
	_open(s)
	s.closed.connect(open_pause)


func _on_player_died() -> void:
	touch.release_all()
	touch.visible = false
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree() or player.is_alive():
		return
	var report: Dictionary = world.death_system.last_report
	_death = ColorRect.new()
	_death.color = Color(0.25, 0, 0, 0.6)
	_death.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death.theme = UiTheme.get_theme()
	add_child(_death)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 18)
	_death.add_child(v)
	var t := UiTheme.label(tr("DEATH_TITLE"), 56, UiTheme.DANGER)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var msg := ""
	if report.get("mode", "normal") == "survive":
		msg = tr("DEATH_SURVIVE_ALL_LOST")
	elif int(report.get("deposit_id", 0)) > 0:
		msg = tr("DEATH_DEPOSIT") % [int(report.lost_units), Session.world_state.deaths]
	else:
		msg = tr("DEATH_NOTHING_LOST")
	var note := UiTheme.label(msg, 24)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 700
	v.add_child(note)
	var where := UiTheme.label(tr("DEATH_RESPAWN_BASE") if world.respawn_point() != world.region.player_spawn else tr("DEATH_RESPAWN_START"), 20, Color(1, 1, 1, 0.8))
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(where)
	v.add_child(UiTheme.big_button(tr("BTN_RESPAWN"), func(): world.respawn_player()))
	v.add_child(UiTheme.big_button(tr("BTN_QUIT_TITLE"), func(): Game.goto(Game.TITLE_SCENE)))


## Vitória: chegou ao objetivo final.
func _on_objective_reached(_id: String) -> void:
	touch.release_all()
	_refresh_tracker()
	_won_panel = ColorRect.new()
	(_won_panel as ColorRect).color = Color(0.05, 0.04, 0.0, 0.75)
	_won_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_won_panel.theme = UiTheme.get_theme()
	add_child(_won_panel)
	get_tree().paused = true
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 16)
	_won_panel.add_child(v)
	var t := UiTheme.label(tr("WIN_TITLE"), 60, Color(1, 0.86, 0.3))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := UiTheme.label(tr("WIN_TEXT") % tr("OBJ_" + Session.world_state.objective), 26)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = 760
	v.add_child(sub)
	var mins := int(Session.play_time / 60.0)
	var stats := UiTheme.label(tr("WIN_STATS") % [mins, Session.progression.level, Session.world_state.deaths], 22, Color(1, 1, 1, 0.85))
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stats)
	v.add_child(UiTheme.big_button(tr("BTN_NEW_GAME"), func():
		get_tree().paused = false
		Game.goto(Game.SELECT_SCENE)))
	v.add_child(UiTheme.big_button(tr("BTN_KEEP_EXPLORING"), func():
		get_tree().paused = false
		_won_panel.queue_free()
		_won_panel = null))
	Audio.play("heal")


func _on_respawned() -> void:
	if _death:
		_death.queue_free()
		_death = null
	touch.visible = Settings.touch_controls_visible()
