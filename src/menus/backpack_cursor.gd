class_name BackpackCursor
extends RefCounted
## Onde está a marca na aba Mochila: em qual mochila do grupo e em qual dos 12 espaços.
##
## Regra pura. Cada mochila é uma grade de 4 por 3; passar da borda direita de uma leva
## à mesma linha da mochila seguinte, e o contrário para a esquerda.

const COLUMNS: int = 4
const ROWS: int = 3

## Mochila marcada: 0 é a do protagonista.
var backpack: int = 0
## Espaço marcado, de 0 a 11.
var slot: int = 0
## Quantas mochilas há lado a lado.
var backpacks: int = 1:
	set(value):
		backpacks = maxi(value, 1)
		backpack = mini(backpack, backpacks - 1)


## Põe a marca num espaço, se ele existe. Devolve se a marca mudou.
func place(new_backpack: int, new_slot: int) -> bool:
	if new_backpack < 0 or new_backpack >= backpacks:
		return false
	if new_slot < 0 or new_slot >= COLUMNS * ROWS:
		return false
	if new_backpack == backpack and new_slot == slot:
		return false
	backpack = new_backpack
	slot = new_slot
	return true


## Anda um passo na horizontal (`dx`) ou na vertical (`dy`). Devolve se a marca mudou.
func move(dx: int, dy: int) -> bool:
	@warning_ignore("integer_division")
	var row := slot / COLUMNS
	var column := slot % COLUMNS
	var target_backpack := backpack
	row = clampi(row + signi(dy), 0, ROWS - 1)
	column += signi(dx)
	if column >= COLUMNS and backpack < backpacks - 1:
		target_backpack += 1
		column = 0
	elif column < 0 and backpack > 0:
		target_backpack -= 1
		column = COLUMNS - 1
	column = clampi(column, 0, COLUMNS - 1)
	return place(target_backpack, row * COLUMNS + column)
