## Tela de recuperação de itens de um depósito de morte (seção 15 / 22).
class_name RecoveryPanel
extends FullPanel

var deposit: DeathDeposit
var player: Player


func open(dep: DeathDeposit, p: Player) -> void:
	deposit = dep
	player = p
	refresh()


func refresh() -> void:
	clear_body()
	if not is_instance_valid(deposit) or DeathRules.is_empty(deposit.contents):
		title_label.text = tr("RECOVERY_TITLE") % (deposit.death_number if is_instance_valid(deposit) else 0)
		body.add_child(UiTheme.label(tr("RECOVERY_DONE"), 24))
		return
	title_label.text = tr("RECOVERY_TITLE") % deposit.death_number
	body.add_child(UiTheme.big_button(tr("BTN_TAKE_ALL"), func():
		deposit.take_all(player)
		refresh(), 320))
	var list := scroll_list()
	body.add_child(list.get_parent())
	for e in deposit.entries():
		var label_text := tr(Config.item_name_key(e[1])) + ("" if e[0] == "weapon" else "  x%d" % e[2])
		var kind: String = e[0]
		var id: String = e[1]
		list.add_child(FullPanel.row(label_text, tr("BTN_TAKE"), func():
			deposit.take(player, kind, id)
			refresh()))
