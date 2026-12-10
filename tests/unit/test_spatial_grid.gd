extends TestCase
## CD05: a grade espacial acha quem está perto sem olhar o mapa inteiro.

var _grid: SpatialGrid


func before_each() -> void:
	_grid = SpatialGrid.new(100.0)


func test_finds_items_inside_the_radius() -> void:
	_grid.put(1, Vector2(10.0, 10.0))
	_grid.put(2, Vector2(60.0, 10.0))
	_grid.put(3, Vector2(500.0, 500.0))
	var found := _grid.query_circle(Vector2.ZERO, 80.0, PackedInt32Array())
	found.sort()
	assert_eq(found, PackedInt32Array([1, 2]), "só os itens dentro do raio são achados")


func test_finds_items_across_cell_borders() -> void:
	_grid.put(1, Vector2(95.0, 0.0))
	_grid.put(2, Vector2(105.0, 0.0))
	_grid.put(3, Vector2(-5.0, -5.0))
	var found := _grid.query_circle(Vector2(100.0, 0.0), 20.0, PackedInt32Array())
	found.sort()
	assert_eq(found, PackedInt32Array([1, 2]), "o raio cruza a divisa entre células")


func test_radius_is_a_circle_not_a_square() -> void:
	_grid.put(1, Vector2(70.0, 70.0))
	var found := _grid.query_circle(Vector2.ZERO, 80.0, PackedInt32Array())
	assert_true(found.is_empty(), "o canto do quadrado fica fora do círculo")


func test_moving_an_item_updates_its_cell() -> void:
	_grid.put(1, Vector2(10.0, 10.0))
	_grid.put(1, Vector2(900.0, 900.0))
	assert_true(
		_grid.query_circle(Vector2.ZERO, 50.0, PackedInt32Array()).is_empty(),
		"o item saiu da posição antiga"
	)
	assert_eq(
		_grid.query_circle(Vector2(900.0, 900.0), 50.0, PackedInt32Array()),
		PackedInt32Array([1]),
		"o item está na posição nova"
	)
	assert_eq(_grid.size(), 1, "mover não duplica o item")


func test_removing_an_item() -> void:
	_grid.put(1, Vector2(10.0, 10.0))
	_grid.remove(1)
	assert_false(_grid.has(1), "o item foi removido")
	assert_true(
		_grid.query_circle(Vector2.ZERO, 50.0, PackedInt32Array()).is_empty(),
		"o item removido não é achado"
	)
	_grid.remove(1)
	assert_eq(_grid.size(), 0, "remover duas vezes não dá erro")


func test_negative_coordinates() -> void:
	_grid.put(1, Vector2(-150.0, -250.0))
	_grid.put(2, Vector2(150.0, 250.0))
	assert_eq(
		_grid.query_circle(Vector2(-140.0, -240.0), 30.0, PackedInt32Array()),
		PackedInt32Array([1]),
		"coordenadas negativas não se confundem com as positivas"
	)


func test_nearest_item() -> void:
	_grid.put(1, Vector2(50.0, 0.0))
	_grid.put(2, Vector2(20.0, 0.0))
	_grid.put(3, Vector2(300.0, 0.0))
	assert_eq(_grid.nearest(Vector2.ZERO, 100.0), 2, "devolve o mais próximo")
	assert_eq(_grid.nearest(Vector2.ZERO, 100.0, 2), 1, "pula o item ignorado")
	assert_eq(_grid.nearest(Vector2.ZERO, 10.0), -1, "sem ninguém no raio, devolve -1")


func test_result_array_is_reused() -> void:
	_grid.put(1, Vector2(10.0, 0.0))
	var result := PackedInt32Array([99])
	_grid.query_circle(Vector2.ZERO, 50.0, result)
	assert_eq(result, PackedInt32Array([99, 1]), "os achados são acrescentados à lista recebida")
