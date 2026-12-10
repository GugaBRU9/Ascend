class_name HitInfo
extends RefCounted
## Dados de um golpe no instante em que ele bate: de onde vem, para onde e com que força.
##
## Vale para o golpe do jogador e para o ataque de um infectado. Distâncias em metros e
## ângulos em radianos.

const NO_INJURY: int = -1

## Posição de quem bate.
var origin: Vector2 = Vector2.ZERO
## Direção do golpe (vetor unitário).
var direction: Vector2 = Vector2.RIGHT
## Distância que o golpe alcança a partir de `origin`.
var reach: float = 0.0
## Abertura total do arco do golpe.
var arc: float = 0.0
var damage: float = 0.0
## Derruba o alvo (golpe carregado, CB01).
var knocks_down: bool = false
## Distância que o alvo é empurrado, quando é derrubado.
var knockback: float = 0.0
## Ferimento que o golpe deixa em quem ele atinge (`Injury.Kind`), ou `NO_INJURY`.
var injury: int = NO_INJURY


## Diz se um alvo redondo, em `target` e com raio `target_radius`, é atingido. O(1).
func covers(target: Vector2, target_radius: float) -> bool:
	return HitArc.covers(origin, direction, reach, arc, target, target_radius)
