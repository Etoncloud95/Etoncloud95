## Estado da sessão: personagem escolhido, modalidade e troca de cenas.
extends Node

const MODE_NORMAL := "normal"
const MODE_SURVIVE := "survive"  # ver docs/DECISIONS.md D-10 (preparado, não implementado)

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const SELECT_SCENE := "res://scenes/ui/character_select.tscn"
const WORLD_SCENE := "res://scenes/world/demo_region.tscn"
const INTRO_SCENE := "res://scenes/ui/intro.tscn"

var selected_character: String = "marcos"
var mode: String = MODE_NORMAL


## Novo jogo: o save anterior é arquivado (.old), nunca apagado em silêncio.
func start_game(character_id: String, game_mode: String = MODE_NORMAL) -> void:
	selected_character = character_id
	mode = game_mode
	SaveSystem.archive_current()
	Session.new_game(character_id, game_mode)
	goto(INTRO_SCENE)


## Continuar: carrega o save (com fallback para o backup). Retorna o relatório do carregamento.
func continue_game() -> Dictionary:
	var info := SaveSystem.load_game()
	if info.ok:
		selected_character = Session.character
		mode = Session.mode
		goto(WORLD_SCENE)
	return info


func goto(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
