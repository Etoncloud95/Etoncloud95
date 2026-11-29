## Compila todos os scripts .gd do projeto e reporta falhas (uso: godot --headless -s tools/check_scripts.gd)
extends SceneTree


func _initialize() -> void:
	var failed := 0
	var files := _scan("res://scripts") + _scan("res://tests")
	for f in files:
		var s: Script = load(f)
		if s == null or not s.can_instantiate():
			printerr("FALHOU: ", f)
			failed += 1
	print("scripts verificados: %d, falhas: %d" % [files.size(), failed])
	quit(1 if failed else 0)


func _scan(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		out += _scan(dir + "/" + sub)
	return out
