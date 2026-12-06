class_name CompanionSenses
extends RefCounted
## O que um companheiro sabe do mundo num passo de física: onde ele está, onde está o
## protagonista e como ele se move, e qual infectado ameaça o grupo.
##
## Classe de dados preenchida pelo nó `Companion` e lida pelo `CompanionBrain`. Cada
## companheiro reaproveita a mesma instância a cada passo. Unidades: metros e m/s.

var position: Vector2 = Vector2.ZERO
var leader_position: Vector2 = Vector2.ZERO
## Modo de movimento do protagonista, que o companheiro copia (CP02).
var leader_mode: MovementMode.Mode = MovementMode.Mode.RUN
## Velocidade do modo de movimento do protagonista.
var leader_mode_speed: float = 6.0
## Verdadeiro quando há um infectado para atacar; `enemy_position` só vale nesse caso.
var has_enemy: bool = false
var enemy_position: Vector2 = Vector2.ZERO
