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


## Diz se `other` mostra a mesma coisa: mesmo id, mesmo texto e mesmo lugar.
func same_as(other: Objective) -> bool:
	if other == null or other.id != id or other.text != text:
		return false
	return other.has_target == has_target and other.target_m.is_equal_approx(target_m)


## Copia o objetivo para um dicionário de tipos simples; vazio para nenhum objetivo.
static func to_dict(objective: Objective) -> Dictionary:
	if objective == null:
		return {}
	var data := {"id": String(objective.id), "text": objective.text}
	if objective.has_target:
		data["target"] = [objective.target_m.x, objective.target_m.y]
	return data


## O objetivo salvo em `data`, ou `null` se não há nenhum ou se ele é inválido.
static func from_dict(data: Dictionary, problems: PackedStringArray) -> Objective:
	if data.is_empty():
		return null
	var id := JsonValues.text(data.get("id"), 64)
	var line := JsonValues.text(data.get("text"), MAX_TEXT_LENGTH)
	if id.is_empty() or line.is_empty():
		problems.append("objetivo inválido ignorado")
		return null
	var objective := Objective.new(StringName(id), line)
	var target: Variant = data.get("target")
	if target is Array and (target as Array).size() == 2:
		var x := JsonValues.number((target as Array)[0], NAN)
		var y := JsonValues.number((target as Array)[1], NAN)
		if is_finite(x) and is_finite(y):
			objective.at(Vector2(x, y))
	return objective
