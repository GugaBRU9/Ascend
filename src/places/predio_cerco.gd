extends GameLevel
## Cena 10, fim da parte 1: a escada e o corredor na volta da farmácia. No segundo andar, a
## porta do 202 está aberta, e lá dentro alguma coisa come alguma coisa. Se o jogador tenta
## olhar: "Não."

const GO_HOME: StringName = &"voltar_para_casa"
const ARRIVED_MILESTONE: StringName = &"marco_volta_ao_predio"
const LIA: StringName = &"lia"


func _start() -> void:
	var door := piece("PortaDoApartamento") as Node2D
	Story.set_objective(
		Objective.new(GO_HOME, "Entre em casa.").at(door.global_position / GameConfig.PX_PER_M)
	)
	if Story.state.has_flag(ARRIVED_MILESTONE):
		return
	Story.reach_milestone(ARRIVED_MILESTONE)
	SpeechBubble.say_on(
		piece("Porta202") as Node2D, "(Um barulho úmido, de alguma coisa comendo.)", 3.0
	)
	var lia := party.member(LIA)
	if lia != null:
		await cutscene.wait(2.0)
		SpeechBubble.say_on(lia, "Não para. Sobe.", 2.4)
