class_name NavGrid
extends RefCounted
## Mapa de uma área em células quadradas, cada uma livre ou bloqueada.
##
## É a base dos campos de fluxo das hordas (CD13). Guarda um byte por célula. As posições
## são em metros; uma célula é identificada pelo índice `y * width + x`.

## Canto de menor x e y da área coberta.
var origin: Vector2
var cell_size: float
var width: int
var height: int

var _blocked: PackedByteArray = PackedByteArray()


func _init(grid_origin: Vector2, grid_width: int, grid_height: int, grid_cell_size: float) -> void:
	origin = grid_origin
	width = maxi(grid_width, 1)
	height = maxi(grid_height, 1)
	cell_size = maxf(grid_cell_size, 0.1)
	_blocked.resize(width * height)


func cell_count() -> int:
	return width * height


## Índice da célula que contém `position`, ou -1 se a posição está fora da área. O(1).
func index_at(position: Vector2) -> int:
	var cell_x := floori((position.x - origin.x) / cell_size)
	var cell_y := floori((position.y - origin.y) / cell_size)
	if cell_x < 0 or cell_y < 0 or cell_x >= width or cell_y >= height:
		return -1
	return cell_y * width + cell_x


## Centro de uma célula, em metros. O(1).
func center_of(index: int) -> Vector2:
	var cell_x := index % width
	@warning_ignore("integer_division")
	var cell_y := index / width
	return origin + Vector2(cell_x + 0.5, cell_y + 0.5) * cell_size


func is_blocked(index: int) -> bool:
	return _blocked[index] != 0


## As células, um byte cada: 0 livre, 1 bloqueada. Só para leitura; o mesmo índice de
## `index_at`. Serve para laços longos, como a busca do campo de fluxo, lerem sem chamar
## `is_blocked` a cada célula.
func blocked_cells() -> PackedByteArray:
	return _blocked


func set_blocked(index: int, blocked: bool) -> void:
	_blocked[index] = 1 if blocked else 0


## Bloqueia todas as células cujo centro cai dentro do retângulo. Usado para montar mapas
## à mão; no jogo, o `Navigator` monta o mapa consultando a física.
func block_rect(center: Vector2, size: Vector2) -> void:
	var rect := Rect2(center - size * 0.5, size)
	for index: int in cell_count():
		if rect.has_point(center_of(index)):
			_blocked[index] = 1
