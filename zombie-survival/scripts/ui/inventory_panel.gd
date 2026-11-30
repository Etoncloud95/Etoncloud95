## Inventário (seção 14): lista armas e itens com quantidades, mostra descrição,
## permite equipar armas e usar consumíveis. Pausa o jogo enquanto aberto.
class_name InventoryPanel
extends PanelContainer

signal closed

var player: Player
var _list: VBoxContainer
var _title: Label
var _desc: Label
var _actions: HBoxContainer
var _selected := ""


func _ready() -> void:
	theme = UiTheme.get_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 60
	offset_right = -60
	offset_top = 40
	offset_bottom = -40
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	var head := HBoxContainer.new()
	head.add_child(UiTheme.label(tr("INV_TITLE"), 34, UiTheme.ACCENT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(UiTheme.big_button(tr("BTN_CLOSE"), func(): closed.emit(), 200))
	root.add_child(head)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 520
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 14)
	body.add_child(detail)
	_title = UiTheme.label("", 30, UiTheme.ACCENT)
	detail.add_child(_title)
	_desc = UiTheme.label("", 22)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size.x = 420
	detail.add_child(_desc)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 12)
	detail.add_child(_actions)


func open(p: Player) -> void:
	player = p
	if not player.inventory.changed.is_connected(refresh):
		player.inventory.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if player == null:
		return
	for c in _list.get_children():
		c.queue_free()
	var inv := player.inventory
	_list.add_child(UiTheme.label(tr("INV_WEAPONS"), 24, UiTheme.ACCENT))
	for w in inv.all_weapons():
		var label := tr(Config.weapon(w).name_key)
		if Config.weapon(w).kind == "melee":
			label += "  " + tr("INV_LEVEL") % (inv.weapon_level(w) + 1)
		elif Config.weapon(w).get("infinite_ammo", false):
			label += "  [∞]"
		else:
			label += "  [%d]" % int(inv.magazines.get(w, 0))
		if w == inv.equipped:
			label = "▶ " + label
		_entry(w, label)
	_list.add_child(UiTheme.label(tr("INV_ITEMS"), 24, UiTheme.ACCENT))
	var ids := inv.items.keys()
	ids.sort()
	if ids.is_empty():
		_list.add_child(UiTheme.label(tr("INV_EMPTY"), 22))
	for id in ids:
		_entry(id, "%s  x%d" % [tr(Config.item_name_key(id)), inv.count(id)])
	if _selected == "" or not (inv.has_weapon(_selected) or inv.count(_selected) > 0):
		_selected = inv.equipped
	_show(_selected)


func _entry(id: String, text: String) -> void:
	var b := Button.new()
	b.text = text
	b.icon = UiIcons.item(id)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 44)
	b.add_theme_constant_override("h_separation", 12)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(480, 60)
	b.pressed.connect(func():
		Audio.play("ui_click")
		_show(id))
	_list.add_child(b)


func _show(id: String) -> void:
	_selected = id
	for c in _actions.get_children():
		c.queue_free()
	if id == "":
		_title.text = ""
		_desc.text = ""
		return
	_title.text = tr(Config.item_name_key(id))
	var desc := tr(Config.item_desc_key(id))
	var w := Config.weapon(id)
	if not w.is_empty():
		if w.get("infinite_ammo", false):
			desc += "\n\n" + tr("INV_INFINITE_STATS") % w.damage
		elif w.kind == "firearm":
			desc += "\n\n" + tr("INV_FIREARM_STATS") % [w.damage, w.pellets, w.magazine, tr(Config.item_name_key(w.ammo))]
		else:
			desc += "\n\n" + tr("INV_MELEE_STATS") % [player.weapons.melee_damage(id), player.inventory.weapon_level(id) + 1, w.max_level + 1]
		if player.inventory.is_innate(id):
			desc += "\n" + tr("INV_INNATE")
		if id != player.inventory.equipped:
			_actions.add_child(UiTheme.big_button(tr("BTN_EQUIP"), func():
				player.weapons.equip(id)
				refresh(), 220))
	elif Config.item(id).get("type") == "consumable":
		_actions.add_child(UiTheme.big_button(tr("BTN_USE"), func():
			player.use_consumable(id)
			refresh(), 220))
	_desc.text = desc
