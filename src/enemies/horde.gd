class_name Horde
extends RefCounted
## Um grupo de infectados que anda junto (RF07.7).
##
## Classe de dados: o `EnemyField` cria as hordas, move o ponto em volta do qual elas vagam
## e repassa a todos os membros o alerta de qualquer um deles.

## Tamanho máximo de uma horda.
const MAX_SIZE: int = 50

var id: int = -1
## Índices dos membros vivos no `EnemyField`.
var members: PackedInt32Array = PackedInt32Array()
## Ponto em volta do qual a horda vaga, em metros.
var anchor: Vector2 = Vector2.ZERO
## Distância máxima de um membro ao ponto da horda quando ela se reagrupa, em metros.
var spread: float = 3.0
## Segundos até a horda escolher um novo ponto para vagar.
var roam_left: float = 0.0


func remove_member(slot: int) -> void:
	var index := members.find(slot)
	if index >= 0:
		members.remove_at(index)
