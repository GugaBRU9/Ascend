extends Node
## Guarda o estado da história da partida em curso (RF14.4) e o objetivo atual.
##
## Autoload `Story`. Os diálogos leem e mudam `state`; o salvamento (etapa 9) o grava e o
## restaura.

signal objective_changed(objective: Objective)

var state: StoryState = StoryState.new()
## O objetivo que o jogador persegue agora, ou null se não há nenhum.
var objective: Objective


## Começa uma história nova, sem escolhas, confiança nem objetivo.
func reset() -> void:
	state = StoryState.new()
	set_objective(null)


## Troca o objetivo atual e avisa o HUD. Trocar por um igual não avisa de novo.
func set_objective(new_objective: Objective) -> void:
	if new_objective == objective:
		return
	if new_objective != null and objective != null and new_objective.id == objective.id:
		objective = new_objective
		return
	objective = new_objective
	objective_changed.emit(objective)
