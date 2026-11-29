## Grava os sons provisórios sintetizados em assets/sounds/placeholder/*.wav,
## para o jogo não sintetizar áudio ao abrir (mais rápido no celular).
## Uso: godot --headless --path . res://scenes/tests/bake_audio.tscn
extends Node


func _ready() -> void:
	Audio.use_prebaked = false
	Audio.streams.clear()
	Audio._build_placeholders()
	DirAccess.make_dir_recursive_absolute("res://assets/sounds/placeholder")
	var n := 0
	for id in Audio.streams:
		var w: AudioStreamWAV = Audio.streams[id]
		w.loop_mode = AudioStreamWAV.LOOP_DISABLED
		if w.save_to_wav(ProjectSettings.globalize_path("res://assets/sounds/placeholder/%s.wav" % id)) == OK:
			n += 1
	print("sons gravados: ", n)
	get_tree().quit()
