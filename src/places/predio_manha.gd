extends GameLevel
## Cena 9, parte 1: o corredor do quarto andar, no amanhecer do dia 1.
##
## As marcas de arranhão na porta de casa, na altura do olho mágico; a porta da Dona Zélia
## rachada de dentro para fora. Ninguém fica para trás: ficar sozinho num apartamento com a
## porta arranhada não é mais seguro do que sair.

const PHARMACY: StringName = &"buscar_remedios"
const ARRIVED_MILESTONE: StringName = &"marco_saida_dia_1"
const CAIO: StringName = &"caio"


func _start() -> void:
	var stairs := piece("DescerEscada") as Node2D
	Story.set_objective(
		Objective.new(PHARMACY, "Busque remédios na farmácia da esquina.").at(
			stairs.global_position / GameConfig.PX_PER_M
		)
	)
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	Story.reach_milestone(ARRIVED_MILESTONE)
	var caio := party.member(CAIO)
	if caio != null:
		SpeechBubble.say_on(caio, "Todo mundo junto. Ninguém fica aqui sozinho.", 3.0)
