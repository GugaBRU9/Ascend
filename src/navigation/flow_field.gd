class_name FlowField
extends RefCounted
## Campo de fluxo: para cada célula livre, quantos passos faltam até o destino (CD13).
##
## O campo é calculado uma vez e serve para todos os infectados que vão para o mesmo
## destino: cada um só consulta a célula onde está. Regra pura, sem nó.

const UNREACHED: int = -1

var _grid: NavGrid
var _distance: PackedInt32Array = PackedInt32Array()


## Calcula o campo a partir das células de destino, com uma busca em largura.
## O(n) no número de células do mapa, feito uma vez por destino.
func _init(grid: NavGrid, goals: PackedInt32Array) -> void:
	_grid = grid
	var count := grid.cell_count()
	var width := grid.width
	_distance.resize(count)
	_distance.fill(UNREACHED)
	var queue := PackedInt32Array()
	queue.resize(count)
	var head := 0
	var tail := 0
	for goal: int in goals:
		# O destino vale como ponto de partida mesmo numa célula bloqueada (por exemplo,
		# um barulho encostado na parede).
		if goal < 0 or goal >= count or _distance[goal] != UNREACHED:
			continue
		_distance[goal] = 0
		queue[tail] = goal
		tail += 1
	while head < tail:
		var current := queue[head]
		head += 1
		var next_distance := _distance[current] + 1
		var cell_x := current % width
		if cell_x > 0:
			tail = _visit(current - 1, next_distance, queue, tail)
		if cell_x < width - 1:
			tail = _visit(current + 1, next_distance, queue, tail)
		if current >= width:
			tail = _visit(current - width, next_distance, queue, tail)
		if current < count - width:
			tail = _visit(current + width, next_distance, queue, tail)


## Passos que faltam da célula até o destino, ou UNREACHED se não há caminho.
func distance_at(index: int) -> int:
	if index < 0 or index >= _distance.size():
		return UNREACHED
	return _distance[index]


## Direção a seguir a partir de `position` para chegar ao destino. Devolve zero quando a
## posição já está no destino, fora do mapa ou sem caminho. O(1): olha as 8 células
## vizinhas.
func direction_at(position: Vector2) -> Vector2:
	var index := _grid.index_at(position)
	if index < 0:
		return Vector2.ZERO
	var own := _distance[index]
	if own == 0:
		return Vector2.ZERO
	var width := _grid.width
	var cell_x := index % width
	@warning_ignore("integer_division")
	var cell_y := index / width
	var best := -1
	var best_distance := own if own != UNREACHED else 0x7FFFFFFF
	for step_y: int in range(-1, 2):
		var y := cell_y + step_y
		if y < 0 or y >= _grid.height:
			continue
		for step_x: int in range(-1, 2):
			var x := cell_x + step_x
			if (step_x == 0 and step_y == 0) or x < 0 or x >= width:
				continue
			var neighbor := y * width + x
			var distance := _distance[neighbor]
			if distance == UNREACHED or distance >= best_distance:
				continue
			# Na diagonal, as duas células ao lado precisam estar livres, para não cortar
			# a quina de uma parede.
			if step_x != 0 and step_y != 0:
				if _grid.is_blocked(cell_y * width + x) or _grid.is_blocked(y * width + cell_x):
					continue
			best = neighbor
			best_distance = distance
	if best < 0:
		return Vector2.ZERO
	return (_grid.center_of(best) - position).normalized()


func _visit(index: int, distance: int, queue: PackedInt32Array, tail: int) -> int:
	if _distance[index] != UNREACHED or _grid.is_blocked(index):
		return tail
	_distance[index] = distance
	queue[tail] = index
	return tail + 1
