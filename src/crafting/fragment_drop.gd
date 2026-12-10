class_name FragmentDrop
extends RefCounted
## De onde vêm os fragmentos (CR01, item 2): dos infectados derrotados, com os tipos
## ligados a cada um, e dos itens desmontados. O gatilho é sorteado; o poder também, com
## os fortes mais raros.

## Peso de cada poder (1, 2 e 3) no sorteio de um fragmento de infectado.
const POWER_WEIGHTS: Array[int] = [70, 25, 5]


## O fragmento que um infectado do tipo `data` deixa ao morrer, ou `null` (pela chance
## dele, ou se ele não deixa nenhum). O(t), com t tipos do infectado.
static func from_infected(data: InfectedData, rng: RandomNumberGenerator) -> Fragment:
	if data == null or data.fragment_types.is_empty() or data.fragment_chance <= 0.0:
		return null
	if data.fragment_chance < 1.0 and rng.randf() >= data.fragment_chance:
		return null
	var type_id := data.fragment_types[rng.randi_range(0, data.fragment_types.size() - 1)]
	var kind := EvolutionType.from_id(type_id)
	if kind == EvolutionType.NONE:
		GameLog.error(
			"engaste", "%s: tipo de fragmento desconhecido '%s'." % [data.display_name, type_id]
		)
		return null
	return Fragment.new(kind as EvolutionType.Kind, _trigger(rng), _power(rng))


## O fragmento que sai ao desmontar `item` (sempre de poder 1), ou `null` se ele não se
## desmonta.
static func from_dismantle(item: ItemData, rng: RandomNumberGenerator) -> Fragment:
	if item == null or item.dismantles_into.is_empty():
		return null
	var kind := EvolutionType.from_id(item.dismantles_into)
	if kind == EvolutionType.NONE:
		return null
	return Fragment.new(kind as EvolutionType.Kind, _trigger(rng), 1)


static func _trigger(rng: RandomNumberGenerator) -> Fragment.Trigger:
	return Fragment.TRIGGERS[rng.randi_range(0, Fragment.TRIGGERS.size() - 1)]


static func _power(rng: RandomNumberGenerator) -> int:
	var total := 0
	for weight: int in POWER_WEIGHTS:
		total += weight
	var pick := rng.randi_range(1, total)
	for index: int in POWER_WEIGHTS.size():
		pick -= POWER_WEIGHTS[index]
		if pick <= 0:
			return index + 1
	return 1
