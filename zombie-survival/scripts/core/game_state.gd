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
	choose_start()
	goto(INTRO_SCENE)


## Sorteia o local do acidente deste jogo (área diferente das últimas e longe do
## início anterior) e lembra no aparelho para o próximo jogo.
func choose_start() -> Dictionary:
	var hist: Array = Settings.get_value("start_history")
	var prev: Variant = null
	var ls: Array = Settings.get_value("last_start")
	if ls.size() == 2:
		prev = Vector2(float(ls[0]), float(ls[1]))
	var st := RegionDemo.choose_start(hist, prev)
	var pos: Vector2 = st.pos
	Session.world_state.start = [pos.x, 0.0, pos.y]
	hist = hist.duplicate()
	hist.append(st.area)
	while hist.size() > 8:
		hist.pop_front()
	Settings.values.start_history = hist
	# objetivo final: muda a cada jogo e fica longe do início
	var obj := RegionDemo.choose_objective(pos, String(Settings.get_value("last_objective")))
	Session.world_state.objective = obj
	Settings.values.last_objective = obj
	Settings.set_value("last_start", [pos.x, pos.y])
	return st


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
