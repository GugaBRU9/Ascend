class_name Objective
extends RefCounted
## O objetivo atual do jogador: uma linha de texto e, se houver, o lugar para onde ir.
##
## O HUD mostra o texto quando o objetivo muda e, ao segurar o botão de Personagem, uma
## seta na direção do lugar (UI01 e UI02).

const MAX_TEXT_LENGTH: int = 80

var id: StringName
## Uma linha curta, como aparece no canto da tela.
var text: String
var has_target: bool = false
## Onde fica o objetivo, em metros. Só vale com `has_target`.
var target_m: Vector2 = Vector2.ZERO


func _init(objective_id: StringName, line: String) -> void:
	id = objective_id
	text = line.strip_edges().left(MAX_TEXT_LENGTH)


## Dá ao objetivo um lugar no mundo, em metros. Devolve o próprio objetivo.
func at(position_m: Vector2) -> Objective:
	has_target = true
	target_m = position_m
	return self
