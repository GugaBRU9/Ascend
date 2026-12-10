class_name InfectedGroup
extends RefCounted
## Um punhado de infectados que o roteiro acompanha: os que batem no ônibus, os que
## rodeiam o carro capotado. Diz quantos ainda estão em volta de um ponto, para a cena saber
## quando o lugar ficou livre (mortos ou atraídos para longe pelo barulho).
##
## Os nós de infectado são reaproveitados (CD07): depois que um morre e some, o mesmo nó
## pode voltar como outro. Por isso cada membro guarda os dados com que entrou, e um nó que
## voltou com outros dados não conta mais.

var _members: Array[Infected] = []
var _data: Array[InfectedData] = []


## Passa a acompanhar o infectado (nulo é ignorado: o campo pode não ter tido vaga).
func add(infected: Infected) -> void:
	if infected == null:
		return
	_members.append(infected)
	_data.append(infected.data)


func size() -> int:
	return _members.size()


## Quantos ainda estão vivos, a até `radius_m` metros de `center_m`. O(n).
func count_near(center_m: Vector2, radius_m: float) -> int:
	var count := 0
	for index: int in _members.size():
		var infected := _members[index]
		if not _still_here(index):
			continue
		if infected.position_m().distance_to(center_m) <= radius_m:
			count += 1
	return count


## Quantos ainda estão vivos, em qualquer lugar. O(n).
func alive() -> int:
	return members().size()


## Os que ainda estão vivos.
func members() -> Array[Infected]:
	var found: Array[Infected] = []
	for index: int in _members.size():
		if _still_here(index):
			found.append(_members[index])
	return found


func _still_here(index: int) -> bool:
	var infected := _members[index]
	return (
		is_instance_valid(infected)
		and infected.active
		and infected.data == _data[index]
		and not infected.brain.is_dead()
	)
