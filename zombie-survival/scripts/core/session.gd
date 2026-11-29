## Dados da partida em andamento (autoload "Session"): personagem, modalidade,
## progressão, estado do mundo e retrato do jogador. É o que o SaveSystem grava.
extends Node

signal reset_done

var character := "marcos"
var mode := "normal"
var progression: Progression
var world_state: WorldState
## Retrato do jogador: posição, vida, energia, inventário. Vazio = jogo novo.
var player_state: Dictionary = {}
var play_time := 0.0


func _ready() -> void:
	new_game("marcos", "normal")


func new_game(char_id: String, game_mode: String) -> void:
	character = char_id
	mode = game_mode
	progression = Progression.new()
	world_state = WorldState.new()
	player_state = {}
	play_time = 0.0
	reset_done.emit()


func rules() -> Dictionary:
	return Config.rules.get(mode, Config.rules.normal)


func _process(delta: float) -> void:
	play_time += delta


func to_dict() -> Dictionary:
	return {"character": character, "mode": mode, "progression": progression.to_dict(),
		"world": world_state.to_dict(), "player": player_state.duplicate(true), "play_time": play_time}


func from_dict(d: Dictionary) -> void:
	character = String(d.get("character", "marcos"))
	if not Config.characters.has(character):
		character = Config.characters.keys()[0]
	mode = String(d.get("mode", "normal"))
	progression = Progression.new()
	progression.from_dict(d.get("progression", {}))
	world_state = WorldState.new()
	world_state.from_dict(d.get("world", {}))
	player_state = d.get("player", {}).duplicate(true)
	play_time = float(d.get("play_time", 0.0))
