extends TestCase
## CD13: o mapa de células e o campo de fluxo que leva um grupo inteiro ao mesmo destino.

const SIZE: int = 20
const CELL: float = 0.5

var _grid: NavGrid


# Uma sala de 10 m por 10 m com uma parede no meio, de x = 0 a x = 8, na altura y = 5.
# A passagem fica à direita, entre x = 8 e x = 10.
func before_each() -> void:
	_grid = NavGrid.new(Vector2.ZERO, SIZE, SIZE, CELL)
	_grid.block_rect(Vector2(4.0, 5.0), Vector2(8.0, 1.0))


func test_grid_maps_positions_to_cells() -> void:
	assert_eq(_grid.cell_count(), 400, "20 por 20 células")
	assert_eq(_grid.index_at(Vector2(0.1, 0.1)), 0, "a primeira célula fica no canto de origem")
	assert_eq(_grid.index_at(Vector2(9.9, 9.9)), 399, "a última fica no canto oposto")
	assert_eq(_grid.index_at(Vector2(-0.1, 3.0)), -1, "fora da área não há célula")
	assert_eq(_grid.index_at(Vector2(3.0, 10.1)), -1, "fora da área não há célula")
	assert_vector_almost(_grid.center_of(21), Vector2(0.75, 0.75), "centro da célula (1, 1)")


func test_wall_cells_are_blocked() -> void:
	assert_true(_grid.is_blocked(_grid.index_at(Vector2(4.0, 5.0))), "a parede bloqueia")
	assert_false(_grid.is_blocked(_grid.index_at(Vector2(9.0, 5.0))), "a passagem está livre")
	assert_false(_grid.is_blocked(_grid.index_at(Vector2(4.0, 2.0))), "o chão está livre")


func test_distance_grows_around_the_wall() -> void:
	var field := _field_to(Vector2(2.0, 8.0))
	var near := field.distance_at(_grid.index_at(Vector2(2.0, 6.0)))
	var behind_wall := field.distance_at(_grid.index_at(Vector2(2.0, 4.0)))
	assert_eq(field.distance_at(_grid.index_at(Vector2(2.0, 8.0))), 0, "no destino faltam 0 passos")
	assert_true(near > 0 and near < 8, "do mesmo lado da parede o caminho é curto")
	assert_true(behind_wall > 25, "do outro lado é preciso dar a volta pela passagem")
	var blocked := field.distance_at(_grid.index_at(Vector2(4.0, 5.0)))
	assert_eq(blocked, FlowField.UNREACHED, "dentro da parede não há caminho")


func test_direction_leads_to_the_gap() -> void:
	var field := _field_to(Vector2(2.0, 8.0))
	var direction := field.direction_at(Vector2(2.0, 4.0))
	assert_true(direction.x > 0.5, "atrás da parede, o caminho começa indo para a passagem")
	assert_almost(direction.length(), 1.0, "a direção é um vetor unitário")
	assert_vector_almost(field.direction_at(Vector2(2.0, 8.0)), Vector2.ZERO, "no destino, zero")
	assert_vector_almost(field.direction_at(Vector2(-3.0, 0.0)), Vector2.ZERO, "fora do mapa, zero")


func test_following_the_field_reaches_the_goal_without_crossing_the_wall() -> void:
	# O centro de uma célula: quem entra nela fica a menos de 0,36 m do destino.
	var goal := Vector2(2.25, 8.25)
	var field := _field_to(goal)
	var position := Vector2(1.0, 1.0)
	var crossed_wall := false
	var steps := 0
	while position.distance_to(goal) > 0.5 and steps < 400:
		var direction := field.direction_at(position)
		if direction.is_zero_approx():
			break
		position += direction * 0.1
		var cell := _grid.index_at(position)
		crossed_wall = crossed_wall or cell < 0 or _grid.is_blocked(cell)
		steps += 1
	assert_true(position.distance_to(goal) <= 0.5, "seguindo o campo, chega ao destino")
	assert_false(crossed_wall, "sem passar por dentro da parede")
	assert_true(steps < 300, "por um caminho curto (menos de 30 m)")


func test_one_field_serves_many_starting_points() -> void:
	var goal := Vector2(8.25, 8.25)
	var field := _field_to(goal)
	var arrived := 0
	for start: Vector2 in [
		Vector2(1.0, 1.0), Vector2(5.0, 2.0), Vector2(9.0, 1.0), Vector2(1.0, 9.0)
	]:
		var position := start
		for _step: int in 400:
			var direction := field.direction_at(position)
			if direction.is_zero_approx():
				break
			position += direction * 0.1
		if position.distance_to(goal) <= 0.5:
			arrived += 1
	assert_eq(arrived, 4, "o mesmo campo leva todos ao destino, de qualquer ponto (CD13)")


func test_closed_room_has_no_path() -> void:
	var closed := NavGrid.new(Vector2.ZERO, SIZE, SIZE, CELL)
	closed.block_rect(Vector2(5.0, 5.0), Vector2(10.0, 1.0))
	var field := FlowField.new(closed, PackedInt32Array([closed.index_at(Vector2(2.0, 8.0))]))
	var cell := closed.index_at(Vector2(2.0, 2.0))
	assert_eq(field.distance_at(cell), FlowField.UNREACHED, "sem passagem, não há caminho")
	assert_vector_almost(field.direction_at(Vector2(2.0, 2.0)), Vector2.ZERO, "e a direção é zero")


func test_goal_inside_a_wall_still_attracts() -> void:
	var field := _field_to(Vector2(4.0, 5.0))
	var direction := field.direction_at(Vector2(4.0, 8.0))
	assert_true(direction.y < -0.5, "um destino encostado na parede ainda puxa para perto")


func test_field_in_slices_matches_the_whole_field() -> void:
	var goals := PackedInt32Array([_grid.index_at(Vector2(2.0, 8.0))])
	var whole := FlowField.new(_grid, goals)
	var sliced := FlowField.new(_grid, goals, 7)
	assert_false(sliced.is_complete(), "com fatias de 7 células, o campo não fica pronto na hora")
	var steps := 1
	while not sliced.advance(7):
		steps += 1
		if steps > _grid.cell_count():
			break
	assert_true(sliced.is_complete(), "as fatias terminam o campo")
	assert_true(steps > 1, "o cálculo foi dividido em vários passos (CD02)")
	var same := 0
	for index: int in _grid.cell_count():
		if sliced.distance_at(index) == whole.distance_at(index):
			same += 1
	assert_eq(same, _grid.cell_count(), "o campo em fatias é igual ao calculado de uma vez")
	assert_true(sliced.advance(7), "avançar um campo pronto não muda nada")


func _field_to(goal: Vector2) -> FlowField:
	return FlowField.new(_grid, PackedInt32Array([_grid.index_at(goal)]))
