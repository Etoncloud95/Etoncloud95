## Ciclo de dia e noite (seção 11). Afeta luz, céu, neblina e emite
## Events.night_state_changed (mais zumbis, visão reduzida, lanterna acesa).
## O clima futuro (chuva, neblina, tempestade) deve ser um módulo à parte
## que ajuste `weather_fog` / `weather_light_mult` — ver docs/DECISIONS.md D-08.
class_name DayNightCycle
extends Node

var sun: DirectionalLight3D
var moon: DirectionalLight3D
var environment: Environment
var sky_mat: ProceduralSkyMaterial
var hour := 9.0
var paused := false
var day_length := 720.0
var night_start := 19.0
var night_end := 6.0
## Ganchos para o futuro módulo de clima.
var weather_fog := 0.0
var weather_light_mult := 1.0

var _night := false
var _last_emit := -1.0

const SKY_DAY := Color("#3f86d1")
const SKY_DUSK := Color("#d9774a")
const SKY_NIGHT := Color("#0b1026")
const HORIZON_DAY := Color("#a8cbe6")
const HORIZON_NIGHT := Color("#1b2340")


func _ready() -> void:
	add_to_group("day_night")
	var cfg: Dictionary = Config.balance.day_night
	day_length = cfg.day_length_sec
	night_start = cfg.night_start_hour
	night_end = cfg.night_end_hour
	hour = cfg.start_hour


func setup(sun_light: DirectionalLight3D, moon_light: DirectionalLight3D, env: Environment) -> void:
	sun = sun_light
	moon = moon_light
	environment = env
	sky_mat = env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
	_night = is_night()
	apply()
	Events.night_state_changed.emit.call_deferred(_night)


func is_night() -> bool:
	return hour >= night_start or hour < night_end


func set_hour(h: float) -> void:
	hour = fposmod(h, 24.0)
	apply()


func _process(delta: float) -> void:
	if paused:
		return
	hour = fposmod(hour + 24.0 * delta / day_length, 24.0)
	apply()


## Luz do sol: 0 à noite, 1 ao meio-dia, transições suaves no amanhecer/entardecer.
func daylight() -> float:
	var rise := night_end
	var set_h := night_start
	if hour < rise - 1.0 or hour > set_h + 1.0:
		return 0.0
	if hour < rise + 1.0:
		return smoothstep(rise - 1.0, rise + 1.0, hour)
	if hour > set_h - 1.0:
		return 1.0 - smoothstep(set_h - 1.0, set_h + 1.0, hour)
	return 1.0


func apply() -> void:
	if sun == null:
		return
	var d := daylight()
	# sol percorre um arco de leste (6h) a oeste (18h)
	var t := (hour - 6.0) / 12.0 * PI
	sun.rotation = Vector3(-sin(t) * 1.1 - 0.15, deg_to_rad(-35.0) + t * 0.3, 0.0)
	sun.light_energy = 0.95 * d * weather_light_mult
	var dusk := 1.0 - absf(d - 0.5) * 2.0 if d > 0.0 and d < 1.0 else 0.0
	sun.light_color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.6, 0.35), dusk)
	sun.visible = d > 0.01
	moon.light_energy = 0.32 * (1.0 - d)
	moon.visible = d < 0.99
	if environment:
		environment.ambient_light_energy = lerpf(0.35, 0.5, d)
		environment.ambient_light_color = Color("#3a4a7a").lerp(Color("#a9bfd6"), d)
		environment.fog_light_color = HORIZON_NIGHT.lerp(HORIZON_DAY, d)
		environment.fog_density = lerpf(0.03, 0.004, d) + weather_fog
	if sky_mat:
		var top := SKY_NIGHT.lerp(SKY_DAY, d).lerp(SKY_DUSK, dusk * 0.5)
		sky_mat.sky_top_color = top
		sky_mat.sky_horizon_color = HORIZON_NIGHT.lerp(HORIZON_DAY, d).lerp(SKY_DUSK, dusk)
		sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
		sky_mat.ground_bottom_color = top.darkened(0.6)
	var n := is_night()
	if n != _night:
		_night = n
		Events.night_state_changed.emit(n)
		Events.message("MSG_NIGHT_FALLS" if n else "MSG_DAY_BREAKS")
	if absf(hour - _last_emit) > 0.05:
		_last_emit = hour
		Events.time_of_day_changed.emit(hour, n)
