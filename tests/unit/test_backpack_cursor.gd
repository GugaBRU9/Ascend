extends TestCase
## A marca da aba Mochila: anda pela grade de 4 por 3 de cada mochila e passa de uma
## mochila para a do lado.

var _cursor: BackpackCursor


func before_each() -> void:
	_cursor = BackpackCursor.new()
	_cursor.backpacks = 3


func test_moves_inside_the_grid() -> void:
	assert_true(_cursor.move(1, 0), "para a direita")
	assert_eq(_cursor.slot, 1, "vai ao espaço ao lado")
	assert_true(_cursor.move(0, 1), "para baixo")
	assert_eq(_cursor.slot, 5, "desce uma linha de 4")
	assert_true(_cursor.move(0, 1), "mais uma")
	assert_false(_cursor.move(0, 1), "e para na última linha")
	assert_eq(_cursor.slot, 9, "sem dar a volta")
	assert_true(_cursor.move(0, -1), "para cima volta")
	assert_eq(_cursor.slot, 5, "à linha do meio")


func test_crosses_to_the_next_backpack() -> void:
	_cursor.place(0, 7)
	assert_true(_cursor.move(1, 0), "da borda direita")
	assert_eq(_cursor.backpack, 1, "passa para a mochila seguinte")
	assert_eq(_cursor.slot, 4, "na mesma linha, primeira coluna")
	assert_true(_cursor.move(-1, 0), "e a esquerda")
	assert_eq(_cursor.backpack, 0, "volta para a anterior")
	assert_eq(_cursor.slot, 7, "na última coluna")


func test_stops_at_the_ends_of_the_group() -> void:
	assert_false(_cursor.move(-1, 0), "à esquerda da primeira mochila não há nada")
	_cursor.place(2, 3)
	assert_false(_cursor.move(1, 0), "nem à direita da última")
	assert_false(_cursor.place(3, 0), "uma mochila que não existe é recusada")
	assert_false(_cursor.place(0, 12), "e um espaço que não existe também")
	_cursor.backpacks = 1
	assert_eq(_cursor.backpack, 0, "se o grupo diminui, a marca volta para uma mochila que existe")
