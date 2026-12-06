extends Node
## Guarda o estado da história da partida em curso (RF14.4).
##
## Autoload `Story`. Os diálogos leem e mudam `state`; o salvamento (etapa 9) o grava e o
## restaura.

var state: StoryState = StoryState.new()


## Começa uma história nova, sem escolhas nem confiança.
func reset() -> void:
	state = StoryState.new()
