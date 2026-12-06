extends TestCase
## UI01 e UI02: o objetivo atual é uma linha de texto e, se houver, um lugar no mundo.


func test_objective_is_one_short_line() -> void:
	var objective := Objective.new(&"teste", "  Ligue o alarme do carro.  ")
	assert_eq(objective.id, &"teste", "guarda o identificador")
	assert_eq(objective.text, "Ligue o alarme do carro.", "e o texto, sem espaços nas pontas")
	assert_false(objective.has_target, "sem lugar, não há seta")
	var long := Objective.new(&"longo", "x".repeat(300))
	assert_eq(long.text.length(), Objective.MAX_TEXT_LENGTH, "um texto longo é cortado")


func test_objective_can_point_at_a_place() -> void:
	var objective := Objective.new(&"carro", "Ligue o alarme do carro.").at(Vector2(20.0, 21.0))
	assert_true(objective.has_target, "com lugar, a seta tem para onde apontar")
	assert_vector_almost(objective.target_m, Vector2(20.0, 21.0), "o lugar é guardado em metros")
