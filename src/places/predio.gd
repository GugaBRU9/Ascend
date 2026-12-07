extends GameLevel
## Cena 2, parte 1: o corredor do prédio, às 7h20. Ensina o diálogo com escolhas.
##
## A Dona Zélia rega as samambaias e puxa conversa (duas respostas; nas duas ela manda o
## protagonista comer). O elevador está quebrado: a saída é a escada, que leva à rua.

const TITLE: String = "Dia 0, 7h20"
const TITLE_SECONDS: float = 1.6
const FADE: float = 0.8
const TAKE_THE_BUS: StringName = &"pegar_onibus"
## O marco de quem já passou pelo corredor: a abertura não se repete.
const ARRIVED_MILESTONE: StringName = &"marco_saiu_de_casa"


func _start() -> void:
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	var stairs := piece("DescerEscada") as Node2D
	var target := stairs.global_position / GameConfig.PX_PER_M
	Story.set_objective(Objective.new(TAKE_THE_BUS, "Pegue o ônibus para a faculdade.").at(target))
	Story.reach_milestone(ARRIVED_MILESTONE)
	_play_opening()


func _play_opening() -> void:
	cutscene.set_control(false)
	cutscene.cover()
	cutscene.show_title(TITLE)
	await cutscene.wait(TITLE_SECONDS)
	cutscene.clear_title()
	await cutscene.fade_in(FADE)
	cutscene.set_control(true)
