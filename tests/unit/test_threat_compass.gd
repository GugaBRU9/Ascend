extends TestCase
## UI01: o alerta de ameaça aponta, na borda da tela, para os infectados que perseguem o
## jogador de fora da tela.

const VIEW := Rect2(0.0, 0.0, 800.0, 400.0)


func test_hunters_on_screen_have_no_mark() -> void:
	var hunters := PackedVector2Array([Vector2(100.0, 100.0), Vector2(700.0, 390.0)])
	assert_eq(ThreatCompass.directions(VIEW, hunters).size(), 0, "na tela, não há seta")
	assert_eq(ThreatCompass.directions(VIEW, PackedVector2Array()).size(), 0, "nem sem ninguém")


func test_mark_points_at_the_hunter() -> void:
	var hunters := PackedVector2Array([Vector2(1400.0, 200.0)])
	var directions := ThreatCompass.directions(VIEW, hunters)
	assert_eq(directions.size(), 1, "um perseguidor fora da tela, uma seta")
	assert_vector_almost(directions[0], Vector2.RIGHT, "apontando para ele")


func test_a_horde_from_one_side_is_one_mark() -> void:
	var hunters := PackedVector2Array()
	for index: int in 30:
		hunters.append(Vector2(1500.0 + index * 10.0, 220.0 + index))
	hunters.append(Vector2(400.0, -900.0))
	var directions := ThreatCompass.directions(VIEW, hunters)
	assert_eq(directions.size(), 2, "a horda vira uma seta só; o de cima, outra")
	assert_true(directions.size() <= ThreatCompass.SECTORS, "nunca mais setas que setores")


func test_mark_follows_the_nearest_of_the_sector() -> void:
	var near := Vector2(900.0, 210.0)
	var hunters := PackedVector2Array([Vector2(3000.0, 300.0), near])
	var directions := ThreatCompass.directions(VIEW, hunters)
	assert_eq(directions.size(), 1, "os dois estão no mesmo setor")
	assert_vector_almost(
		directions[0], (near - VIEW.get_center()).normalized(), "a seta é a do mais próximo"
	)


func test_edge_point_stays_inside_the_margin() -> void:
	var size := Vector2(800.0, 400.0)
	assert_vector_almost(
		ThreatCompass.edge_point(size, Vector2.RIGHT, 20.0), Vector2(780.0, 200.0), "à direita"
	)
	assert_vector_almost(
		ThreatCompass.edge_point(size, Vector2.UP, 20.0), Vector2(400.0, 20.0), "em cima"
	)
	var corner := ThreatCompass.edge_point(size, Vector2(1.0, 1.0).normalized(), 20.0)
	assert_almost(corner.y, 380.0, "na diagonal, para na borda que chega primeiro", 0.01)
	assert_true(corner.x < 780.0, "sem sair da tela")
	assert_vector_almost(
		ThreatCompass.edge_point(size, Vector2.ZERO, 20.0), size * 0.5, "sem direção, o centro"
	)
