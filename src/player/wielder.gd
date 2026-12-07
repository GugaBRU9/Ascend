class_name Wielder
extends RefCounted
## Quem usa o engaste e as habilidades, do jeito que o `GearApplier` e o `AbilityCaster`
## o veem: o engaste, a vida, as habilidades, a posição e a mira.
##
## O `Player` guarda um e atualiza a posição e a mira antes de cada uso (`refresh`). Assim
## os dois aplicadores não dependem do `Player`: um ciclo de dependência entre scripts os
## deixaria presos na memória até o jogo fechar. O que volta para o protagonista (o pulso
## que disparou e a carga de esquiva da Mente) sai pelos sinais.

## Um pulso de fragmento disparou (para a aparência e o som).
signal pulsed(kind: int)
## O pulso da Mente devolve uma carga de esquiva.
signal dodge_restored

var gear: GearEffects
var health: HealthModel
var abilities: AbilityRuntime
## Onde ele está, em metros.
var position_m: Vector2 = Vector2.ZERO
## Para onde ele mira (vetor unitário).
var aim_direction: Vector2 = Vector2.DOWN


## Atualiza tudo de uma vez, antes de cada uso: as peças podem ser trocadas (o engaste ao
## carregar um jogo, por exemplo) e a posição muda a cada quadro.
func refresh(
	wielder_gear: GearEffects,
	wielder_health: HealthModel,
	wielder_abilities: AbilityRuntime,
	at_m: Vector2,
	aim: Vector2
) -> Wielder:
	gear = wielder_gear
	health = wielder_health
	abilities = wielder_abilities
	position_m = at_m
	aim_direction = aim
	return self
