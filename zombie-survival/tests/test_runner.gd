## Executor de testes headless.
## Uso: godot --headless --fixed-fps 60 --path . res://scenes/tests/test_runner.tscn [-- filtro]
extends Node

const SUITES := [
	"res://tests/test_core.gd",
	"res://tests/test_player.gd",
	"res://tests/test_combat.gd",
	"res://tests/test_ai.gd",
	"res://tests/test_ui.gd",
	"res://tests/test_survival.gd",
	"res://tests/test_base.gd",
	"res://tests/test_missions.gd",
	"res://tests/test_save.gd",
]


func _ready() -> void:
	var filter := ""
	if OS.get_cmdline_user_args().size() > 0:
		filter = OS.get_cmdline_user_args()[0]
	var total := 0
	var failed := 0
	var t0 := Time.get_ticks_msec()
	for path in SUITES:
		var suite: TestSuite = load(path).new()
		suite.name = path.get_file().get_basename()
		add_child(suite)
		for m in suite.get_method_list():
			var mname: String = m.name
			if not mname.begins_with("test_") or (filter != "" and not (suite.name + "." + mname).contains(filter)):
				continue
			total += 1
			suite.current = suite.name + "." + mname
			var before := suite.failures.size()
			await suite.before_each()
			await suite.call(mname)
			await suite.after_each()
			if suite.failures.size() > before:
				failed += 1
				print("  FAIL  ", suite.current)
				for f in suite.failures.slice(before):
					print("        - ", f)
			else:
				print("  ok    ", suite.current)
		suite.queue_free()
		await get_tree().process_frame
	print("\n%d testes, %d falharam (%.1fs)" % [total, failed, (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().paused = false
	get_tree().quit(1 if failed > 0 or total == 0 else 0)
