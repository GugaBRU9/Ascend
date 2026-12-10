class_name PartyHost
extends Node2D
## O que um companheiro usa do grupo a que pertence: quem ele segue, onde estão os
## infectados, quem calcula os caminhos, o ponto para se reagrupar e a separação dos
## outros do grupo.
##
## O `Party` estende esta classe e completa a separação, que chega pelo índice do
## companheiro. O `Companion` conhece só esta classe, e não o `Party`, para os dois scripts
## não dependerem um do outro: um ciclo de dependência entre scripts os deixa presos na
## memória até o jogo fechar.

## Distância atrás do protagonista em que um companheiro reaparece ao se reagrupar.
const REGROUP_DISTANCE_M: float = 1.0

## Quem o grupo segue.
var leader: Player
## Onde ficam os infectados que o grupo enfrenta. Sem ele, os companheiros só seguem.
var enemy_field: EnemyField
## Quem calcula os caminhos em volta dos obstáculos. Sem ele, vão em linha reta.
var navigator: Navigator


## Onde um companheiro reaparece ao se reagrupar, em metros: logo atrás do protagonista
## ou, se ali há um obstáculo, em cima dele.
func regroup_point() -> Vector2:
	var leader_m := leader.position_m()
	var point := leader_m - leader.facing * REGROUP_DISTANCE_M
	if navigator == null or not navigator.is_ready():
		return point
	var cell := navigator.grid.index_at(point)
	if cell < 0 or navigator.grid.is_blocked(cell):
		return leader_m
	return point


## Velocidade, em m/s, com que o companheiro do índice `index` se afasta dos que estão em
## cima dele. Sem grupo que o conheça, nenhuma.
func separation_of(_index: int) -> Vector2:
	return Vector2.ZERO
