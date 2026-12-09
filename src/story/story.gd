extends Node
## Guarda o estado da história da partida em curso (RF14.4) e o objetivo atual.
##
## Autoload `Story`. Os diálogos leem e mudam `state`; o salvamento o grava e o restaura.
## Os marcos da história (`reach_milestone`) disparam o save automático (RF11.2).

signal objective_changed(objective: Objective)
## Emitido na primeira vez que a história passa por um marco.
signal milestone_reached(milestone: StringName)

var state: StoryState = StoryState.new()
## O objetivo que o jogador persegue agora, ou null se não há nenhum.
var objective: Objective


## Começa uma história nova, sem escolhas, confiança nem objetivo.
func reset() -> void:
	state = StoryState.new()
	set_objective(null)


## Troca o objetivo atual e avisa o HUD. Trocar por um igual (mesmo id, texto e lugar)
## não avisa de novo; um passo novo do mesmo objetivo, com outro texto ou lugar, avisa.
func set_objective(new_objective: Objective) -> void:
	if new_objective == objective:
		return
	if new_objective != null and new_objective.same_as(objective):
		objective = new_objective
		return
	objective = new_objective
	objective_changed.emit(objective)


## Marca um marco da história e avisa quem salva. Devolve falso se ele já tinha passado.
func reach_milestone(milestone: StringName) -> bool:
	if milestone == &"" or state.has_flag(milestone):
		return false
	state.set_flag(milestone)
	milestone_reached.emit(milestone)
	return true


## Troca a história pela de um jogo carregado.
func restore(saved_state: StoryState, saved_objective: Objective) -> void:
	state = saved_state if saved_state != null else StoryState.new()
	objective = saved_objective
	objective_changed.emit(objective)
