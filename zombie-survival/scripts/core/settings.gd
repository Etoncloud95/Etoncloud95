## Configurações do jogador (persistidas em user://settings.cfg).
extends Node

signal changed

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"language": "auto",          # "auto", "pt_BR", "en"
	"music_volume": 0.6,         # 0..1
	"sfx_volume": 0.8,           # 0..1
	"camera_sensitivity": 1.0,   # multiplicador do arrasto de câmera
	"aim_sensitivity": 1.0,      # multiplicador do ajuste manual de mira
	"auto_aim_strength": 1.0,    # 0 = mira manual pura, 1 = assistência total
	"controls_scale": 1.0,       # tamanho dos botões de toque
	"controls_opacity": 0.75,
	"run_toggle": true,          # botão de corrida alterna em vez de segurar
	"show_touch_controls": "auto", # "auto", "on", "off"
	"quality": "auto",           # "auto", "low", "medium", "high" (ver docs/PERFORMANCE.md)
	"button_offsets": {},        # id do botão -> [x, y] (posição personalizada)
	"last_start": [],            # [x, z] do início do último jogo (o próximo começa longe)
	"vibration": true,           # vibrar o celular ao levar dano
	"start_history": [],
	"last_objective": "",        # objetivo final do último jogo (o próximo é outro)         # áreas de início dos últimos jogos (evitadas no próximo)
}

## Escala de resolução 3D por perfil (o HUD continua nítido).
const RENDER_SCALE := {"low": 0.7, "medium": 0.85, "high": 1.0}
const RUN_FLAG := "user://running.flag"

var values: Dictionary = DEFAULTS.duplicate()
## true quando a sessão anterior terminou de forma inesperada (provável travamento):
## o jogo volta sozinho para a qualidade baixa e avisa o jogador.
var recovered_from_crash := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	if FileAccess.file_exists(RUN_FLAG) and not OS.has_feature("editor"):
		recovered_from_crash = true
		values.quality = "low"
		save_settings()
	_set_running(true)
	apply()


## Marca "jogo em execução"; o sistema pode encerrar o app em segundo plano sem
## aviso, por isso a marca sai ao pausar e volta ao retomar.
func _set_running(on: bool) -> void:
	if on:
		var f := FileAccess.open(RUN_FLAG, FileAccess.WRITE)
		if f:
			f.store_string(str(Time.get_unix_time_from_system()))
	elif FileAccess.file_exists(RUN_FLAG):
		DirAccess.remove_absolute(RUN_FLAG)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_PREDELETE:
			_set_running(false)
		NOTIFICATION_APPLICATION_RESUMED:
			_set_running(true)


func _exit_tree() -> void:
	_set_running(false)


## Perfil efetivo: "auto" vira "low" no celular e "medium" no computador.
func quality() -> String:
	var q := String(values.get("quality", "auto"))
	if q == "auto":
		return "low" if OS.has_feature("mobile") else "medium"
	return q


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant) -> void:
	values[key] = value
	apply()
	save_settings()
	changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for k in DEFAULTS:
		values[k] = cfg.get_value("settings", k, DEFAULTS[k])


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settings", k, values[k])
	var tmp := PATH + ".tmp"
	if cfg.save(tmp) == OK:
		DirAccess.rename_absolute(tmp, PATH)


func apply() -> void:
	var lang: String = values.language
	if lang == "auto":
		lang = "pt_BR" if OS.get_locale_language() == "pt" else "en"
	TranslationServer.set_locale(lang)
	_set_bus("Music", values.music_volume)
	_set_bus("SFX", values.sfx_volume)
	Engine.max_fps = 60
	if is_inside_tree() and get_tree().root:
		get_tree().root.scaling_3d_scale = RENDER_SCALE.get(quality(), 1.0)


func touch_controls_visible() -> bool:
	match String(values.show_touch_controls):
		"on": return true
		"off": return false
	# "auto": jogo é mobile-first, então os controles aparecem sempre;
	# no PC o jogador pode desligá-los nas configurações.
	return true


func _set_bus(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(max(linear, 0.0001)))
		AudioServer.set_bus_mute(idx, linear <= 0.001)
