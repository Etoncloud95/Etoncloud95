## Rodada longa: jogo real com spawn dinâmico, um "bot" andando e atirando,
## e o ciclo dia/noite acelerado. Falha se houver erro ou o jogador ficar preso.
extends Node


func _ready() -> void:
	Game.selected_character = "theo"
	var w: GameWorld = load("res://scenes/world/demo_region.tscn").instantiate()
	add_child(w)
	w.day_night.day_length = 40.0  # dia inteiro em 40 s
	var p := w.player
	p.health.invulnerable = true
	var max_pop := 0
	var nights := 0
	var was_night := false
	var kills := [0]
	Events.enemy_killed.connect(func(_e, _k): kills[0] += 1)
	for sec in 90:
		var a := sec * 0.7
		p.input_override = {"move": Vector2(sin(a), -absf(cos(a))), "attack": sec % 3 == 0, "run": sec % 5 < 2}
		if p.inventory.count("ammo_pistol") < 12:
			p.inventory.add("ammo_pistol", 24)
		for f in 60:
			await get_tree().physics_frame
		max_pop = maxi(max_pop, w.spawner.alive_count())
		if w.day_night.is_night() and not was_night:
			nights += 1
		was_night = w.day_night.is_night()
	print("SOAK: 90 s de jogo | população máx. %d | noites %d | zumbis abatidos %d | pool %d | posição %s" % [max_pop, nights, kills[0], w.spawner.pooled_count(), p.global_position.round()])
	get_tree().quit()
