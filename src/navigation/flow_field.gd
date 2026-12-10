class_name FlowField
extends RefCounted
## Campo de fluxo: para cada célula livre, quantos passos faltam até o destino (CD13).
##
## O campo é calculado uma vez e serve para todos os infectados que vão para o mesmo
## destino: cada um só consulta a célula onde está. Regra pura, sem nó.

const UNREACHED: int = -1

var _grid: NavGrid
var _distance: PackedInt32Array = PackedInt32Array()
var _blocked: PackedByteArray = PackedByteArray()
var _queue: PackedInt32Array = PackedInt32Array()
var _head: int = 0
var _tail: int = 0


## Prepara o campo a partir das células de destino, para uma busca em largura. Com
## `cells_per_step` zero ou negativo, calcula tudo agora; senão, só a primeira parte, e o
## resto vem em `advance`, para dividir o custo entre quadros (CD02).
func _init(grid: NavGrid, goals: PackedInt32Array, cells_per_step: int = 0) -> void:
	_grid = grid
	var count := grid.cell_count()
	_blocked = grid.blocked_cells()
	_distance.resize(count)
	_distance.fill(UNREACHED)
	_queue.resize(count)
	for goal: int in goals:
		# O destino vale como ponto de partida mesmo numa célula bloqueada (por exemplo,
		# um barulho encostado na parede).
		if goal < 0 or goal >= count or _distance[goal] != UNREACHED:
			continue
		_distance[goal] = 0
		_queue[_tail] = goal
		_tail += 1
	advance(cells_per_step)


## Verdadeiro quando a busca terminou e o campo pode ser usado.
func is_complete() -> bool:
	return _head >= _tail


## Continua a busca por até `max_cells` células (todas, se zero ou negativo) e diz se ela
## terminou. O(min(max_cells, n)). O laço usa só variáveis locais e não chama funções por
## vizinho: em GDScript, cada chamada e cada acesso a um membro custam caro, e este laço
## roda milhares de vezes.
func advance(max_cells: int) -> bool:
	if is_complete():
		_queue = PackedInt32Array()
		_blocked = PackedByteArray()
		return true
	# Os membros saem do objeto enquanto o laço roda, para a escrita nas listas locais não
	# copiar a lista inteira (as listas do Godot copiam ao escrever se têm outro dono).
	var distance := _distance
	var queue := _queue
	_distance = PackedInt32Array()
	_queue = PackedInt32Array()
	var blocked := _blocked
	var count := distance.size()
	var width := _grid.width
	var last_row := count - width
	var head := _head
	var tail := _tail
	var stop := head + max_cells
	while head < tail and (max_cells <= 0 or head < stop):
		var current := queue[head]
		head += 1
		var next_distance := distance[current] + 1
		var cell_x := current % width
		var neighbor := current - 1
		if cell_x > 0 and distance[neighbor] == UNREACHED and blocked[neighbor] == 0:
			distance[neighbor] = next_distance
			queue[tail] = neighbor
			tail += 1
		neighbor = current + 1
		if cell_x < width - 1 and distance[neighbor] == UNREACHED and blocked[neighbor] == 0:
			distance[neighbor] = next_distance
			queue[tail] = neighbor
			tail += 1
		neighbor = current - width
		if current >= width and distance[neighbor] == UNREACHED and blocked[neighbor] == 0:
			distance[neighbor] = next_distance
			queue[tail] = neighbor
			tail += 1
		neighbor = current + width
		if current < last_row and distance[neighbor] == UNREACHED and blocked[neighbor] == 0:
			distance[neighbor] = next_distance
			queue[tail] = neighbor
			tail += 1
	_distance = distance
	_head = head
	_tail = tail
	if head >= tail:
		# Pronto: a fila não serve mais e sai da memória.
		_blocked = PackedByteArray()
		return true
	_queue = queue
	return false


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
