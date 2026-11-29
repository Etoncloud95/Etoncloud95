## Mede chamadas de desenho e tempo por quadro em 3 pontos do mapa (requer display: xvfb-run).
## Uso: godot --rendering-driver opengl3 --path . res://scenes/tests/render_profile.tscn -- low|medium|high [semui]
extends Node
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Settings.values.quality = args[0] if args.size() > 0 else "low"
	Settings.apply()
	Session.new_game("marcos", "normal")
	var w: GameWorld = load("res://scenes/world/demo_region.tscn").instantiate()
	w.dynamic_spawns = false
	w.autosave = false
	w.with_ui = args.size() < 2
	add_child(w)
	if not w.is_built:
		await w.built
	w.day_night.paused = true
	w.day_night.set_hour(11.0)
	for spot in [[Vector3(8, 0.1, 22), 0.0], [Vector3(-55, 0.1, 30), PI], [Vector3(-46, 0.1, -44), 0.5]]:
		w.player.global_position = spot[0]
		w.camera_rig.yaw = spot[1]
		w.camera_rig.global_position = spot[0] + Vector3.UP * 2.2
		for i in 20:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		for i in 30:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / 30.0
		print("DRAW %s %s: chamadas=%d objetos=%d primitivas=%dk | %.1f ms/quadro (render por software)" % [Settings.quality(), spot[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000), ms])
	var counts := {}
	for n in w.find_children("*", "VisualInstance3D", true, false):
		if n.is_visible_in_tree():
			counts[n.get_class()] = counts.get(n.get_class(), 0) + 1
	print("DRAW visíveis por tipo: ", counts)
	var hud_items := 0
	for n in w.find_children("*", "CanvasItem", true, false):
		if n.is_visible_in_tree():
			hud_items += 1
	print("DRAW itens 2D visíveis: ", hud_items)
	get_tree().quit()
