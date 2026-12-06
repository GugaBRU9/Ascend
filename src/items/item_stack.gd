class_name ItemStack
extends RefCounted
## Um espaço ocupado da mochila: um item e quantas unidades dele (SB06).

var item: ItemData
var count: int = 1
## Porções de água que restam, para o item que guarda isso (`ItemData.tracks_water`).
var water_left: int = 0


func _init(stack_item: ItemData, stack_count: int = 1, water: int = -1) -> void:
	item = stack_item
	count = stack_count
	if item.tracks_water():
		water_left = item.water_portions if water < 0 else mini(water, item.water_portions)


## Porções de água neste espaço.
func water() -> int:
	return water_left if item.tracks_water() else count * item.water_portions


## Porções de comida neste espaço.
func food() -> int:
	return count * item.food_portions


## O nome com a quantidade ou com a água que resta, para as listas.
func label() -> String:
	if item.tracks_water():
		return "%s (%d de %d)" % [item.display_name, water_left, item.water_portions]
	return item.display_name if count == 1 else "%s x%d" % [item.display_name, count]
