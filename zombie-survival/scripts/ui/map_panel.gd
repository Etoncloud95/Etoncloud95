## Mapa completo (seção 22).
class_name MapPanel
extends FullPanel


func open(world: Node) -> void:
	title_label.text = tr("MAP_TITLE")
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 20)
	body.add_child(h)
	var mv := MapView.new()
	mv.world = world
	mv.full = true
	mv.custom_minimum_size = Vector2(800, 560)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(mv)
	var legend := VBoxContainer.new()
	legend.add_theme_constant_override("separation", 10)
	h.add_child(legend)
	for e in [["MAP_LEG_PLAYER", Color.WHITE], ["MAP_LEG_BASE", Color(0.3, 1, 0.4)], ["MAP_LEG_DEPOSIT", Color(0.3, 0.9, 1)],
			["MAP_LEG_POI", Color(1, 0.9, 0.4)], ["MAP_LEG_UNKNOWN", Color(1, 1, 1, 0.8)], ["MAP_LEG_LOCKED", Color(0.9, 0.2, 0.2)], ["MAP_LEG_BOSS", Color(0.9, 0.15, 0.1)],
			["MAP_LEG_REGION", Color(1, 1, 0.6)]]:
		var row := HBoxContainer.new()
		var sw := ColorRect.new()
		sw.color = e[1]
		sw.custom_minimum_size = Vector2(22, 22)
		row.add_child(sw)
		row.add_child(UiTheme.label(tr(e[0]), 22))
		legend.add_child(row)
