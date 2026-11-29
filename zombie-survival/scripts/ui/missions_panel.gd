## Lista de missões: estado, objetivo, recompensas e botão de iniciar (seção 19 / 22).
class_name MissionsPanel
extends FullPanel

var missions: MissionSystem


func open(ms: MissionSystem) -> void:
	missions = ms
	title_label.text = tr("MISSIONS_TITLE")
	refresh()


func refresh() -> void:
	clear_body()
	var list := scroll_list()
	body.add_child(list.get_parent())
	var ids := missions.list_visible()
	if ids.is_empty():
		list.add_child(UiTheme.label(tr("MISSIONS_NONE"), 22))
	for id in ids:
		var d: Dictionary = missions.def(id)
		var st := missions.state(id)
		var box := VBoxContainer.new()
		box.add_child(UiTheme.label("%s  [%s]" % [tr(d.name_key), tr("MSTATE_" + st.to_upper())], 26, UiTheme.ACCENT))
		var desc := UiTheme.label(tr(d.desc_key), 20)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(desc)
		box.add_child(UiTheme.label(missions.objective_text(id), 20, Color("#cfe3a0")))
		box.add_child(UiTheme.label(tr("MISSION_REWARDS") % _rewards_text(d.get("rewards", {})), 18, Color(1, 1, 1, 0.7)))
		if st == "available":
			var mid: String = id
			var b := UiTheme.big_button(tr("BTN_START_MISSION"), func():
				missions.start(mid)
				closed.emit(), 300)
			box.add_child(b)
		list.add_child(box)
		list.add_child(HSeparator.new())


static func _rewards_text(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	if r.has("xp"):
		parts.append("%d XP" % int(r.xp))
	if r.has("coins"):
		parts.append(TranslationServer.translate("HUD_COINS") % int(r.coins))
	for id in r.get("items", {}):
		parts.append("%s x%d" % [TranslationServer.translate(Config.item_name_key(id)), int(r.items[id])])
	if r.has("unlock_region"):
		parts.append(TranslationServer.translate("REWARD_UNLOCK") % TranslationServer.translate(Config.world.regions[r.unlock_region].name_key))
	return ", ".join(parts)
