## Menu da base (seção 16): armazém, loja, oficina (melhorias + fabricação),
## descanso e missões. Pausa o jogo enquanto aberto.
class_name BasePanel
extends FullPanel

var base: Base
var player: Player
var missions: MissionSystem
var tabs: TabContainer
var coins_label: Label
var _tab := 0


func open(b: Base, p: Player, ms: MissionSystem) -> void:
	base = b
	player = p
	missions = ms
	refresh()


func refresh() -> void:
	if tabs:
		_tab = tabs.current_tab
	clear_body()
	title_label.text = base.display_name()
	coins_label = UiTheme.label(tr("HUD_COINS") % Session.progression.coins, 24, UiTheme.ENERGY)
	body.add_child(coins_label)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 24)
	body.add_child(tabs)
	if base.has_feature("storage"):
		_storage_tab()
	if base.has_feature("shop"):
		_shop_tab()
	if base.has_feature("workshop"):
		_workshop_tab()
	if base.has_feature("rest"):
		_rest_tab()
	if base.has_feature("missions"):
		_missions_tab()
	tabs.current_tab = clampi(_tab, 0, tabs.get_tab_count() - 1)


func _tab_box(key: String) -> VBoxContainer:
	var v := scroll_list()
	var sc := v.get_parent()
	sc.name = tr(key)
	tabs.add_child(sc)
	return v


func _after(ok: bool) -> void:
	if ok:
		refresh.call_deferred()


func _storage_tab() -> void:
	var v := _tab_box("TAB_STORAGE")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	for side in [true, false]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		var inv: Inventory = player.inventory if side else base.storage
		col.add_child(UiTheme.label(tr("STORAGE_BACKPACK") if side else tr("STORAGE_BASE"), 24, UiTheme.ACCENT))
		for w in inv.weapons:
			if side and w == inv.equipped:
				col.add_child(FullPanel.row(tr(Config.weapon(w).name_key) + " " + tr("INV_EQUIPPED"), "", Callable()))
				continue
			var wid: String = w
			col.add_child(FullPanel.row(tr(Config.weapon(w).name_key), tr("BTN_STORE") if side else tr("BTN_WITHDRAW"),
				func(): _after(base.transfer(player, wid, side))))
		for id in inv.items:
			var iid: String = id
			col.add_child(FullPanel.row("%s x%d" % [tr(Config.item_name_key(id)), inv.count(id)], tr("BTN_STORE") if side else tr("BTN_WITHDRAW"),
				func(): _after(base.transfer(player, iid, side))))


func _shop_tab() -> void:
	var v := _tab_box("TAB_SHOP")
	var shop: Dictionary = base.def.shop
	v.add_child(UiTheme.label(tr("SHOP_BUY"), 24, UiTheme.ACCENT))
	for id in shop.buy:
		var entry: Array = shop.buy[id]
		var iid: String = id
		v.add_child(FullPanel.row("%s x%d — %s" % [tr(Config.item_name_key(id)), int(entry[0]), tr("HUD_COINS") % int(entry[1])],
			tr("BTN_BUY"), func(): _after(base.buy(player, iid)), Session.progression.coins >= int(entry[1])))
	v.add_child(UiTheme.label(tr("SHOP_SELL"), 24, UiTheme.ACCENT))
	for id in shop.sell:
		var iid2: String = id
		v.add_child(FullPanel.row("%s (%d) — %s" % [tr(Config.item_name_key(id)), player.inventory.count(id), tr("HUD_COINS") % int(shop.sell[id])],
			tr("BTN_SELL"), func(): _after(base.sell(player, iid2)), player.inventory.count(id) > 0))


func _workshop_tab() -> void:
	var v := _tab_box("TAB_WORKSHOP")
	v.add_child(UiTheme.label(tr("WORKSHOP_CRAFT"), 24, UiTheme.ACCENT))
	for rid in Config.recipes:
		var r: Dictionary = Config.recipes[rid]
		var ins: PackedStringArray = []
		for id in r.inputs:
			ins.append("%s x%d (%d)" % [tr(Config.item_name_key(id)), int(r.inputs[id]), player.inventory.count(id)])
		var outs: PackedStringArray = []
		for id in r.outputs:
			outs.append("%s x%d" % [tr(Config.item_name_key(id)), int(r.outputs[id])])
		var rrid: String = rid
		v.add_child(FullPanel.row("%s  ←  %s" % [", ".join(outs), ", ".join(ins)], tr("BTN_CRAFT"),
			func(): _after(base.craft(player, rrid)), Crafting.can_craft(player.inventory, rid)))
	v.add_child(UiTheme.label(tr("WORKSHOP_UPGRADE"), 24, UiTheme.ACCENT))
	var any := false
	for w in player.inventory.weapons:
		if Config.weapon(w).kind != "melee":
			continue
		any = true
		var lvl := player.inventory.weapon_level(w)
		var cost := player.weapons.upgrade_cost(w)
		var wid: String = w
		if player.weapons.can_upgrade(w):
			v.add_child(FullPanel.row(tr("UPGRADE_ROW") % [tr(Config.weapon(w).name_key), lvl + 1, lvl + 2, cost, player.inventory.count("scrap")],
				tr("BTN_UPGRADE"), func(): _after(base.upgrade_weapon(player, wid)), player.inventory.count("scrap") >= cost))
		else:
			v.add_child(FullPanel.row(tr("UPGRADE_MAX") % tr(Config.weapon(w).name_key), "", Callable()))
	if not any:
		v.add_child(UiTheme.label(tr("UPGRADE_NONE"), 20))
	v.add_child(UiTheme.label(tr("UPGRADE_FIREARM_NOTE"), 18, Color(1, 1, 1, 0.6)))


func _rest_tab() -> void:
	var v := _tab_box("TAB_REST")
	var txt := UiTheme.label(tr("REST_DESC") % int(base.def.get("rest_hours", 3)), 22)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(txt)
	v.add_child(UiTheme.big_button(tr("BTN_REST"), func(): _after(base.rest(player)), 320))
	v.add_child(UiTheme.big_button(tr("BTN_SAVE"), func():
		Events.message("MSG_SAVED" if SaveSystem.save_game("manual") else "MSG_SAVE_FAILED"), 320))


func _missions_tab() -> void:
	var v := _tab_box("TAB_MISSIONS")
	for id in missions.list_visible():
		var d: Dictionary = missions.def(id)
		var st := missions.state(id)
		var mid: String = id
		v.add_child(FullPanel.row("%s [%s]\n%s" % [tr(d.name_key), tr("MSTATE_" + st.to_upper()), missions.objective_text(id)],
			tr("BTN_START_MISSION") if st == "available" else "", func():
				missions.start(mid)
				closed.emit(), st == "available"))
