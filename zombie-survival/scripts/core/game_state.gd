## Estado da sessão: personagem escolhido, modalidade e troca de cenas.
extends Node

const MODE_NORMAL := "normal"
const MODE_SURVIVE := "survive"  # ver docs/DECISIONS.md D-10 (preparado, não implementado)

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const SELECT_SCENE := "res://scenes/ui/character_select.tscn"
const WORLD_SCENE := "res://scenes/world/demo_region.tscn"

var selected_character: String = "rafa"
var mode: String = MODE_NORMAL


func start_game(character_id: String, game_mode: String = MODE_NORMAL) -> void:
	selected_character = character_id
	mode = game_mode
	goto(WORLD_SCENE)


func goto(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
