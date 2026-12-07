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


func test_save_round_trip() -> void:
	var problems := PackedStringArray()
	assert_eq(Objective.to_dict(null), {}, "sem objetivo, dicionário vazio")
	assert_eq(Objective.from_dict({}, problems), null, "e volta como nenhum")
	var saved := Objective.to_dict(Objective.new(&"ir", "Vá até o carro.").at(Vector2(3.0, 4.0)))
	var back := Objective.from_dict(saved, problems)
	assert_eq(back.id, &"ir", "o id volta")
	assert_eq(back.text, "Vá até o carro.", "o texto")
	assert_vector_almost(back.target_m, Vector2(3.0, 4.0), "e o lugar", 0.001)
	assert_eq(Objective.from_dict({"id": 5}, problems), null, "um objetivo ruim é ignorado")
	assert_eq(problems.size(), 1, "com o motivo")
