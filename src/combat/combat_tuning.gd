class_name CombatTuning
extends Resource
## Valores do combate do lado do jogador (CB06, CB09 e SB04), em segundos e quadros.

## Vida máxima sem ferimentos.
@export var max_health: float = 100.0
## Tempo sem levar dano depois de um golpe sofrido, para um grupo não tirar toda a vida
## no mesmo instante.
@export var hurt_grace_time: float = 0.4
## Quadros de pausa quando um golpe acerta (CB06 pede de 2 a 3).
@export var hit_stop_frames: int = 3
## Tremor da câmera, em metros, em um golpe comum, em um carregado e ao levar dano.
@export var light_shake: float = 0.06
@export var charged_shake: float = 0.14
@export var hurt_shake: float = 0.18
## Fração da velocidade de andar usada enquanto o golpe carregado é preparado.
@export var charging_speed_scale: float = 1.0


## Devolve a lista de problemas encontrados nos valores; vazia quando está tudo certo.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if max_health <= 0.0:
		problems.append("max_health deve ser maior que zero")
	if hurt_grace_time < 0.0:
		problems.append("hurt_grace_time não pode ser negativo")
	if hit_stop_frames < 0 or hit_stop_frames > 6:
		problems.append("hit_stop_frames deve ficar entre 0 e 6")
	if light_shake < 0.0 or charged_shake < 0.0 or hurt_shake < 0.0:
		problems.append("os tremores não podem ser negativos")
	if charging_speed_scale < 0.0:
		problems.append("charging_speed_scale não pode ser negativo")
	return problems
