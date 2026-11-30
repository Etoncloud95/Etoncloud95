## Gerencia música e efeitos sonoros, com barramentos separados (Music / SFX).
##
## PLACEHOLDERS: não há arquivos de áudio no projeto ainda. Cada som é sintetizado
## em código (ruído/ondas simples) e registrado com o nome "placeholder_<id>".
## Para substituir: coloque um arquivo em res://assets/sounds/<id>.ogg (ou .wav)
## — ele tem prioridade automática sobre o placeholder.
extends Node

const MIX_RATE := 22050
const POOL_SIZE := 16
const SOUND_DIR := "res://assets/sounds/"
const MUSIC_DIR := "res://assets/music/"
const PLACEHOLDER_DIR := "res://assets/sounds/placeholder/"

## false = força a síntese (usado por tools/bake_audio para regravar os placeholders)
var use_prebaked := true

var streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer3D] = []
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_idx := 0
var _music: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1234
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_build_placeholders()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.max_distance = 60.0
		p.unit_size = 6.0
		add_child(p)
		_pool.append(p)
	for i in 6:
		var p2 := AudioStreamPlayer.new()
		p2.bus = "SFX"
		add_child(p2)
		_pool_2d.append(p2)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	if has_node("/root/Settings"):
		get_node("/root/Settings").apply()


## Toca um efeito. Com posição -> som 3D; sem posição -> som de interface.
func play(id: String, position: Variant = null, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = streams.get(id)
	if stream == null:
		return
	if position is Vector3:
		var p := _pool[_pool_idx]
		_pool_idx = (_pool_idx + 1) % _pool.size()
		p.stream = stream
		p.global_position = position
		p.pitch_scale = pitch
		p.volume_db = volume_db
		p.play()
	else:
		for p2 in _pool_2d:
			if not p2.playing:
				p2.stream = stream
				p2.pitch_scale = pitch
				p2.volume_db = volume_db
				p2.play()
				return


func play_music(id: String) -> void:
	var stream: AudioStream = streams.get(id)
	if stream and _music.stream != stream:
		_music.stream = stream
		_music.play()


func stop_music() -> void:
	_music.stop()


func is_placeholder(id: String) -> bool:
	var s: AudioStream = streams.get(id)
	return s != null and s.resource_name.begins_with("placeholder_")


# ---------------------------------------------------------------- síntese

func _build_placeholders() -> void:
	_add("step", func(): return _noise(0.07, 60.0, 0.25, 0.45))
	_add("step_water", func(): return _noise(0.16, 18.0, 0.6, 0.35))
	_add("shot_pistol", func(): return _noise(0.22, 22.0, 0.15, 0.9, 0.0, 180.0))
	_add("shot_shotgun", func(): return _noise(0.45, 9.0, 0.1, 1.0, 0.0, 90.0))
	_add("shot_rifle", func(): return _noise(0.35, 14.0, 0.08, 1.0, 0.0, 120.0))
	_add("shot_bow", func(): return _sweep(700.0, 160.0, 0.16, 0.5, true))
	_add("shot_crossbow", func(): return _clicks([0.0, 0.03], 0.7))
	_add("shot_sling", func(): return _sweep(1300.0, 500.0, 0.09, 0.45, false))
	_add("arrow_hit", func(): return _noise(0.08, 45.0, 0.5, 0.6, 0.0, 220.0))
	_add("dry_fire", func(): return _tone(1400.0, 0.04, 80.0, 0.3, "square"))
	_add("reload", func(): return _clicks([0.0, 0.18, 0.32], 0.5))
	_add("swing_light", func(): return _sweep(900.0, 300.0, 0.14, 0.35, true))
	_add("swing_heavy", func(): return _sweep(500.0, 140.0, 0.25, 0.5, true))
	_add("hit_flesh", func(): return _noise(0.12, 30.0, 0.7, 0.7, 0.0, 300.0))
	_add("zombie_growl", func(): return _growl(0.9, 90.0))
	_add("zombie_attack", func(): return _growl(0.35, 140.0))
	_add("zombie_death", func(): return _sweep(260.0, 60.0, 0.6, 0.6, true))
	_add("scream", func(): return _sweep(1400.0, 700.0, 1.0, 0.7, true, 25.0))
	_add("boss_roar", func(): return _growl(1.6, 55.0))
	_add("player_hurt", func(): return _sweep(500.0, 220.0, 0.18, 0.6, false))
	_add("player_death", func(): return _sweep(400.0, 80.0, 1.0, 0.6, false))
	_add("pickup", func(): return _arp([660.0, 880.0, 1320.0], 0.06, 0.45))
	_add("interact", func(): return _tone(520.0, 0.08, 25.0, 0.4, "square"))
	_add("ui_click", func(): return _tone(800.0, 0.04, 60.0, 0.35, "square"))
	_add("heal", func(): return _arp([523.0, 659.0, 784.0, 1046.0], 0.08, 0.4))
	_add("dodge", func(): return _noise(0.18, 14.0, 0.85, 0.35))
	_add("splash", func(): return _noise(0.4, 7.0, 0.55, 0.6))
	_add("ambient_wind", func(): return _noise(3.0, 0.0, 0.95, 0.12, 3.0), true)
	_add("music_day", func(): return _ambient_music([110.0, 138.6, 164.8], 8.0), true)
	_add("music_night", func(): return _ambient_music([98.0, 116.5, 146.8], 8.0), true)
	_add("music_menu", func(): return _menu_music(), true)


## Ordem: arquivo final (assets/sounds|music/<id>.ogg/.wav/.mp3) → placeholder
## pré-gravado (assets/sounds/placeholder/<id>.wav, gerado por tools/bake_audio) →
## síntese em tempo real (só se faltar o arquivo; mais lenta no celular).
func _add(id: String, synth: Callable, loop := false) -> void:
	var dir := MUSIC_DIR if id.begins_with("music_") else SOUND_DIR
	for ext in ["ogg", "wav", "mp3"]:
		var path := "%s%s.%s" % [dir, id, ext]
		if ResourceLoader.exists(path):
			streams[id] = load(path)
			return
	var pre := "%s%s.wav" % [PLACEHOLDER_DIR, id]
	if use_prebaked and ResourceLoader.exists(pre):
		var w: AudioStreamWAV = load(pre)
		w.resource_name = "placeholder_" + id
		if loop:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = int(w.get_length() * w.mix_rate)
		streams[id] = w
		return
	var wav: AudioStreamWAV = synth.call()
	wav.resource_name = "placeholder_" + id
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = wav.data.size() / 2
	streams[id] = wav


func _make(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.stereo = false
	w.data = data
	return w


## Ruído com envelope exponencial e filtro passa-baixa simples.
## smooth: 0 = áspero, ~1 = abafado. fade_in em segundos. boom = frequência de "corpo" (Hz).
func _noise(dur: float, decay: float, smooth: float, vol: float, fade_in := 0.0, boom := 0.0) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		lp = lerpf(_rng.randf_range(-1.0, 1.0), lp, smooth)
		var env := exp(-decay * t)
		if fade_in > 0.0:
			env *= minf(t / fade_in, 1.0) * minf((dur - t) / fade_in, 1.0)
		var body := sin(TAU * boom * t) * exp(-decay * 0.6 * t) * 0.6 if boom > 0.0 else 0.0
		s[i] = (lp * 1.6 + body) * env * vol
	return _make(s)


func _tone(freq: float, dur: float, decay: float, vol: float, wave := "sine") -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var ph := sin(TAU * freq * t)
		if wave == "square":
			ph = signf(ph) * 0.6
		s[i] = ph * exp(-decay * t) * vol
	return _make(s)


func _sweep(f0: float, f1: float, dur: float, vol: float, noisy: bool, vibrato := 0.0) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var f := lerpf(f0, f1, t / dur) * (1.0 + 0.05 * sin(TAU * vibrato * t))
		phase += TAU * f / MIX_RATE
		var v := sin(phase) + (sin(phase * 2.01) * 0.4)
		if noisy:
			v += _rng.randf_range(-0.5, 0.5)
		var env := minf(t / 0.01, 1.0) * (1.0 - t / dur)
		s[i] = v * env * vol * 0.6
	return _make(s)


func _growl(dur: float, base: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var f := base * (1.0 + 0.25 * sin(TAU * 7.0 * t))
		phase += TAU * f / MIX_RATE
		lp = lerpf(_rng.randf_range(-1.0, 1.0), lp, 0.8)
		var saw := fmod(phase / TAU, 1.0) * 2.0 - 1.0
		var env := minf(t / 0.08, 1.0) * minf((dur - t) / 0.15, 1.0)
		s[i] = (saw * 0.5 + lp * 0.8) * env * 0.55
	return _make(s)


func _arp(freqs: Array, step: float, vol: float) -> AudioStreamWAV:
	var s := PackedFloat32Array()
	for f in freqs:
		var n := int(step * MIX_RATE)
		for i in n:
			var t := float(i) / MIX_RATE
			s.append(sin(TAU * float(f) * t) * exp(-18.0 * t) * vol)
	return _make(s)


func _clicks(times: Array, vol: float) -> AudioStreamWAV:
	var dur := float(times[-1]) + 0.08
	var s := PackedFloat32Array()
	s.resize(int(dur * MIX_RATE))
	for t0 in times:
		var start := int(float(t0) * MIX_RATE)
		for i in int(0.04 * MIX_RATE):
			if start + i < s.size():
				s[start + i] += _rng.randf_range(-1, 1) * exp(-90.0 * i / MIX_RATE) * vol
	return _make(s)


## Música ambiente provisória: acordes lentos com batida suave.
func _ambient_music(chord: Array, dur: float) -> AudioStreamWAV:
	var n := int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var v := 0.0
		for k in chord.size():
			var f: float = chord[k]
			v += sin(TAU * f * t + k) * (0.5 + 0.5 * sin(TAU * t / dur + k * 2.0))
		var beat := fmod(t, 1.0)
		v += sin(TAU * 55.0 * t) * exp(-10.0 * beat) * 0.8
		s[i] = v * 0.12
	return _make(s)


## Música do menu (provisória): acordes lentos em lá menor, sino em arpejo e
## vento ao fundo. 16 s em loop.
func _menu_music() -> AudioStreamWAV:
	var dur := 16.0
	var n := int(dur * MIX_RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var chords := [[110.0, 130.8, 164.8], [87.3, 110.0, 130.8], [98.0, 123.5, 146.8], [82.4, 103.8, 123.5]]
	var bells := [440.0, 523.3, 659.3, 587.3, 523.3, 440.0, 392.0, 329.6]
	var seed_v := 12345
	var wind := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var ci := int(t / 4.0) % chords.size()
		var ct := fmod(t, 4.0)
		var env := minf(ct / 0.8, 1.0) * minf((4.0 - ct) / 0.6, 1.0)
		var v := 0.0
		for k in 3:
			var f: float = chords[ci][k]
			v += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t + k)) * env * 0.33
		var bt := fmod(t, 1.0)
		var bf: float = bells[int(t) % bells.size()]
		v += sin(TAU * bf * t) * exp(-3.5 * bt) * 0.35 * (0.6 if int(t) % 2 == 1 else 1.0)
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var white := float(seed_v) / float(0x7fffffff) * 2.0 - 1.0
		wind = wind * 0.985 + white * 0.015
		v += wind * (0.9 + 0.5 * sin(TAU * t / 8.0)) * 1.4
		s[i] = v * 0.16
	return _make(s)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
