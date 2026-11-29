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
	"quality": "medium",         # "low", "medium", "high" (ver docs/PERFORMANCE.md)
	"button_offsets": {},        # id do botão -> [x, y] (posição personalizada)
}

var values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	load_settings()
	apply()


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
