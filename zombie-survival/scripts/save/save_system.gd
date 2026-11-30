## Salvamento local versionado e resistente a corrupção (seção 24).
##
## Formato: {"format", "version", "saved_at", "checksum", "data": "<JSON da Session>"}
## Gravação: escreve em .tmp, relê e valida, move o save atual para .bak e só
## então promove o .tmp. Carregamento: valida formato, versão e checksum; se o
## arquivo principal falhar, usa o .bak; arquivos inválidos são PRESERVADOS
## (renomeados para .corrupt-<data>), nunca apagados. Saves de versão mais nova
## que o jogo são recusados sem tocar no arquivo.
extends Node

signal saved(reason: String)
signal save_failed(error: String)

const FORMAT := "zs-save"
const VERSION := 1
const DIR := "user://saves"

var slot := "main"
var last_error := ""
var last_load_info: Dictionary = {}

## Migrações: versão_antiga -> Callable(data: Dictionary) -> Dictionary (para versão+1)
var migrations: Dictionary = {}


func path() -> String:
	return "%s/%s.json" % [DIR, slot]


func has_save() -> bool:
	return FileAccess.file_exists(path()) or FileAccess.file_exists(path() + ".bak")


## Grava a Session atual. Antes, pede aos nós do grupo "save_capture" que copiem
## o estado vivo do mundo para a Session.
func save_game(reason := "manual") -> bool:
	get_tree().call_group("save_capture", "capture_to_session")
	DirAccess.make_dir_recursive_absolute(DIR)
	var data_text := JSON.stringify(Session.to_dict())
	var envelope := {"format": FORMAT, "version": VERSION, "saved_at": Time.get_unix_time_from_system(),
		"checksum": data_text.md5_text(), "data": data_text}
	var tmp := path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _fail("open_failed %s" % FileAccess.get_open_error())
	f.store_string(JSON.stringify(envelope))
	f.flush()
	f.close()
	# valida o que foi escrito antes de substituir o save bom
	var check := _read_envelope(tmp)
	if not check.ok:
		return _fail("verify_failed " + check.error)
	if FileAccess.file_exists(path()):
		if FileAccess.file_exists(path() + ".bak"):
			DirAccess.remove_absolute(path() + ".bak")
		DirAccess.rename_absolute(path(), path() + ".bak")
	var err := DirAccess.rename_absolute(tmp, path())
	if err != OK:
		return _fail("rename_failed %d" % err)
	last_error = ""
	saved.emit(reason)
	return true


func _fail(e: String) -> bool:
	last_error = e
	push_error("SaveSystem: " + e)
	save_failed.emit(e)
	return false


## Carrega para a Session. Retorna {ok, error, from_backup, migrated_from}.
func load_game() -> Dictionary:
	var info := {"ok": false, "error": "", "from_backup": false, "migrated_from": 0}
	var main := _read_envelope(path()) if FileAccess.file_exists(path()) else {"ok": false, "error": "missing"}
	var env := main
	if not main.ok:
		if main.error != "missing" and main.error != "newer_version":
			_quarantine(path())
		if main.error == "newer_version":
			info.error = "newer_version"
			last_load_info = info
			return info
		var bak := _read_envelope(path() + ".bak") if FileAccess.file_exists(path() + ".bak") else {"ok": false, "error": "missing"}
		if not bak.ok:
			info.error = main.error if main.error != "missing" else bak.error
			last_load_info = info
			return info
		env = bak
		info.from_backup = true
	var data: Dictionary = env.data
	var v := int(env.version)
	if v < VERSION:
		info.migrated_from = v
		while v < VERSION:
			if not migrations.has(v):
				info.error = "no_migration_from_%d" % v
				last_load_info = info
				return info
			data = migrations[v].call(data)
			v += 1
	Session.from_dict(data)
	info.ok = true
	last_load_info = info
	return info


## Lê e valida um envelope. Não altera arquivos.
func _read_envelope(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "error": "missing"}
	var text := FileAccess.get_file_as_string(file_path)
	var env: Variant = JSON.parse_string(text)
	if not (env is Dictionary) or env.get("format") != FORMAT:
		return {"ok": false, "error": "invalid_format"}
	if int(env.get("version", 0)) > VERSION:
		return {"ok": false, "error": "newer_version"}
	var data_text: String = String(env.get("data", ""))
	if data_text.md5_text() != String(env.get("checksum", "")):
		return {"ok": false, "error": "checksum_mismatch"}
	var data: Variant = JSON.parse_string(data_text)
	if not (data is Dictionary) or not data.has("progression") or not data.has("world"):
		return {"ok": false, "error": "invalid_data"}
	return {"ok": true, "version": int(env.version), "data": data, "saved_at": env.get("saved_at", 0)}


## Guarda o arquivo inválido para análise em vez de apagá-lo.
func _quarantine(file_path: String) -> void:
	if FileAccess.file_exists(file_path):
		var stamp := Time.get_datetime_string_from_system().replace(":", "-")
		DirAccess.rename_absolute(file_path, "%s.corrupt-%s" % [file_path, stamp])


## Começar jogo novo sem destruir o progresso anterior: o save atual vira .old.
func archive_current() -> void:
	if FileAccess.file_exists(path()):
		if FileAccess.file_exists(path() + ".old"):
			DirAccess.remove_absolute(path() + ".old")
		DirAccess.rename_absolute(path(), path() + ".old")
	if FileAccess.file_exists(path() + ".bak"):
		DirAccess.remove_absolute(path() + ".bak")


func save_info() -> Dictionary:
	var e := _read_envelope(path())
	if not e.ok:
		e = _read_envelope(path() + ".bak")
	if not e.ok:
		return {}
	return {"saved_at": e.saved_at, "character": e.data.get("character", ""), "level": e.data.progression.get("level", 1)}
