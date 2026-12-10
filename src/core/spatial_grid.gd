class_name SpatialGrid
extends RefCounted
## Grade espacial para achar rápido quem está perto de um ponto (CD05).
##
## O espaço é dividido em células quadradas. Cada item (um inteiro, por exemplo o índice de
## um inimigo) fica registrado na célula da sua posição. Procurar em volta de um ponto
## olha só as células vizinhas, em vez de todos os itens do mapa.

var cell_size: float

# Célula -> conjunto de itens (Dictionary usado como conjunto).
var _cells: Dictionary = {}
# Item -> chave da célula em que está.
var _cell_of: Dictionary = {}
# Item -> posição exata.
var _position_of: Dictionary = {}


func _init(grid_cell_size: float) -> void:
	cell_size = maxf(grid_cell_size, 1.0)


func size() -> int:
	return _position_of.size()


func has(item: int) -> bool:
	return _position_of.has(item)


func position_of(item: int) -> Vector2:
	return _position_of.get(item, Vector2.ZERO)


## Registra um item novo ou atualiza a posição de um já registrado. O(1) em média.
func put(item: int, position: Vector2) -> void:
	var key := _key(position)
	_position_of[item] = position
	if _cell_of.get(item, null) == key:
		return
	_leave_cell(item)
	if not _cells.has(key):
		_cells[key] = {}
	var cell: Dictionary = _cells[key]
	cell[item] = true
	_cell_of[item] = key


## Tira um item da grade. O(1) em média.
func remove(item: int) -> void:
	_leave_cell(item)
	_cell_of.erase(item)
	_position_of.erase(item)


func clear() -> void:
	_cells.clear()
	_cell_of.clear()
	_position_of.clear()


## Acrescenta a `result` os itens a até `radius` de `center` e devolve `result`.
## Reaproveitar o mesmo `result` entre chamadas evita criar listas a cada quadro.
## O(c + k), com c as células cobertas pelo círculo e k os itens nessas células.
func query_circle(center: Vector2, radius: float, result: PackedInt32Array) -> PackedInt32Array:
	var min_x := floori((center.x - radius) / cell_size)
	var max_x := floori((center.x + radius) / cell_size)
	var min_y := floori((center.y - radius) / cell_size)
	var max_y := floori((center.y + radius) / cell_size)
	var radius_squared := radius * radius
	for cell_x: int in range(min_x, max_x + 1):
		for cell_y: int in range(min_y, max_y + 1):
			var key := _pack(cell_x, cell_y)
			if not _cells.has(key):
				continue
			var cell: Dictionary = _cells[key]
			for item: int in cell:
				var position: Vector2 = _position_of[item]
				if position.distance_squared_to(center) <= radius_squared:
					result.append(item)
	return result


## Devolve o item mais próximo de `center` dentro de `radius`, ou -1 se não há nenhum.
## `ignore` é um item a pular (por exemplo, quem está procurando). Mesmo custo de
## `query_circle`.
func nearest(center: Vector2, radius: float, ignore: int = -1) -> int:
	var best := -1
	var best_distance := radius * radius
	var min_x := floori((center.x - radius) / cell_size)
	var max_x := floori((center.x + radius) / cell_size)
	var min_y := floori((center.y - radius) / cell_size)
	var max_y := floori((center.y + radius) / cell_size)
	for cell_x: int in range(min_x, max_x + 1):
		for cell_y: int in range(min_y, max_y + 1):
			var key := _pack(cell_x, cell_y)
			if not _cells.has(key):
				continue
			var cell: Dictionary = _cells[key]
			for item: int in cell:
				if item == ignore:
					continue
				var position: Vector2 = _position_of[item]
				var distance := position.distance_squared_to(center)
				if distance <= best_distance:
					best_distance = distance
					best = item
	return best


func _leave_cell(item: int) -> void:
	if not _cell_of.has(item):
		return
	var key: int = _cell_of[item]
	var cell: Dictionary = _cells[key]
	cell.erase(item)
	if cell.is_empty():
		_cells.erase(key)


func _key(position: Vector2) -> int:
	return _pack(floori(position.x / cell_size), floori(position.y / cell_size))


# Junta as duas coordenadas da célula em um inteiro de 64 bits (32 bits para cada).
func _pack(cell_x: int, cell_y: int) -> int:
	return ((cell_x & 0xFFFFFFFF) << 32) | (cell_y & 0xFFFFFFFF)
