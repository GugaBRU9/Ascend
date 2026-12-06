class_name ItemField
extends Node2D
## Os itens que estão no chão (SB07): põe um item no mundo, quando ele é largado ou faz
## parte do cenário, e o leva para as mochilas quando alguém o pega.
##
## Ao pegar, o item vai primeiro para a mochila do protagonista; o que não couber vai
## para as dos companheiros, na ordem do grupo. Se nenhuma tiver espaço, ele fica no chão
## e o jogador decide o que largar (SB07).

signal collected(item: ItemData, count: int)

## Os itens largados no mesmo lugar ficam em volta do ponto, para não se cobrirem.
const DROP_RING_M: float = 0.45
const DROP_RING_STEPS: int = 6

@export var party: Party

var _drops: int = 0


## Põe `count` unidades de `item` no chão, em `position_m` (metros). Devolve o nó criado,
## ou `null` se não há item.
func place(item: ItemData, count: int, position_m: Vector2, water: int = -1) -> ItemPickup:
	if item == null or count <= 0:
		return null
	var pickup := ItemPickup.new()
	pickup.field = self
	pickup.setup(item, count, water)
	pickup.position = position_m * GameConfig.PX_PER_M
	add_child(pickup)
	return pickup


## Larga um item perto de `center_m`: cada item largado cai num ponto diferente da roda.
func drop(item: ItemData, count: int, center_m: Vector2, water: int = -1) -> ItemPickup:
	var angle := TAU * float(_drops % DROP_RING_STEPS) / DROP_RING_STEPS
	_drops += 1
	return place(item, count, center_m + Vector2.from_angle(angle) * DROP_RING_M, water)


## Quantos itens diferentes estão no chão.
func pickup_count() -> int:
	var total := 0
	for child: Node in get_children():
		if child is ItemPickup and not child.is_queued_for_deletion():
			total += 1
	return total


## Leva o que está no chão para as mochilas do grupo de `by`. O que não couber fica. O(g),
## com g pessoas no grupo (até 4).
func collect(pickup: ItemPickup, by: Player) -> void:
	if pickup == null or pickup.item == null or by == null:
		return
	var left := pickup.count
	var holders := PackedStringArray()
	for survivor: Survivor in _group(by):
		if left <= 0:
			break
		var added := survivor.backpack.add(pickup.item, left, pickup.water_left)
		if added > 0 and survivor != by.survivor:
			holders.append(survivor.display_name)
		left -= added
	var taken := pickup.count - left
	if taken <= 0:
		Notices.post("Mochilas cheias")
		return
	var text := (
		pickup.item.display_name if taken == 1 else "%s x%d" % [pickup.item.display_name, taken]
	)
	if not holders.is_empty():
		text += " (com %s)" % " e ".join(holders)
	Notices.post(text)
	collected.emit(pickup.item, taken)
	if left > 0:
		pickup.set_count(left)
		Notices.post("Mochilas cheias")
	else:
		pickup.queue_free()


func _group(by: Player) -> Array[Survivor]:
	if is_instance_valid(party):
		return party.survivors()
	return [by.survivor]
