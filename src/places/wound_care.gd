class_name WoundCare
extends RefCounted
## O curativo de atrás do muro (cena 5b): o ferimento do resgate dói, e a Lia ensina a
## tratar pela mochila.
##
## Regra pura, sem cena: qual ferimento tratar, o que falta para o tratamento e como pôr o
## que falta na mochila. Quem conduz a cena (a avenida) só chama isto. Nada trava se não
## houver ferimento: `injury_to_treat` devolve -1 e a cena segue.

## Os ferimentos do resgate da cena 4, na ordem em que são tratados.
const RESCUE_INJURIES: Array[Injury.Kind] = [Injury.Kind.STRAINED_BACK, Injury.Kind.CUT]


## O ferimento do resgate que `survivor` tem, ou -1 se nenhum. O(1).
static func injury_to_treat(survivor: Survivor) -> int:
	if survivor == null:
		return -1
	for kind: Injury.Kind in RESCUE_INJURIES:
		if survivor.injuries.has(kind):
			return kind
	return -1


## Os itens que faltam no grupo para tratar `kind`: vazio se alguma alternativa já está
## completa nas mochilas; senão, os que faltam da primeira alternativa. O(a·i·p), pequeno.
static func missing_supplies(kind: Injury.Kind, group: Array[Survivor]) -> PackedStringArray:
	var first_missing := PackedStringArray()
	var first := true
	for alternative: PackedStringArray in Injury.treatments(kind):
		var missing := PackedStringArray()
		for item_id: String in alternative:
			if _group_count(StringName(item_id), group) == 0:
				missing.append(item_id)
		if missing.is_empty():
			return PackedStringArray()
		if first:
			first_missing = missing
			first = false
	return first_missing


## Põe uma unidade de cada item de `item_ids` na mochila de `receiver`; sem espaço, na de
## `fallback`. Devolve quantos itens couberam. Um id que não existe no catálogo é pulado
## (e fica no log), para a cena não travar.
static func hand_over(item_ids: PackedStringArray, receiver: Survivor, fallback: Survivor) -> int:
	var given := 0
	for item_id: String in item_ids:
		var item := ItemCatalog.find(StringName(item_id))
		if item == null:
			GameLog.error("curativo", "Item de tratamento desconhecido: '%s'." % item_id)
			continue
		if receiver != null and receiver.backpack.add(item, 1) == 1:
			given += 1
		elif fallback != null and fallback.backpack.add(item, 1) == 1:
			given += 1
	return given


static func _group_count(item_id: StringName, group: Array[Survivor]) -> int:
	var total := 0
	for survivor: Survivor in group:
		if survivor != null:
			total += survivor.backpack.count_of(item_id)
	return total
