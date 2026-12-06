extends TestCase
## Os valores padrão seguem o documento de requisitos, e valores inválidos são recusados.


func test_defaults_are_valid() -> void:
	var problems := MovementTuning.new().validate()
	assert_true(problems.is_empty(), "os valores padrão não têm problemas: %s" % str(problems))


func test_defaults_match_the_requirements() -> void:
	var tuning := MovementTuning.new()
	assert_almost(tuning.accel_time, 0.1, "MV01: aceleração em 0,1 s")
	assert_true(tuning.stop_time <= 0.07, "MV01: parada em até 0,07 s")
	assert_almost(tuning.reverse_time, 0.05, "MV01: inversão em 0,05 s")
	assert_almost(tuning.dodge_distance, 3.0, "MV03: esquiva de 3 m")
	assert_almost(tuning.dodge_duration, 0.25, "MV03: esquiva de 0,25 s")
	assert_almost(tuning.dodge_invulnerability, 0.15, "MV03: 0,15 s de invulnerabilidade")
	assert_eq(tuning.dodge_charges, 2, "MV03: 2 cargas")
	assert_almost(tuning.dodge_recharge_time, 0.8, "MV03: recarga de 0,8 s")
	assert_almost(tuning.input_buffer_window, 0.15, "MV05: buffer de 0,15 s")


func test_rejects_non_positive_speed() -> void:
	var tuning := MovementTuning.new()
	tuning.run_speed = 0.0
	assert_false(tuning.validate().is_empty(), "velocidade zero é inválida")


func test_rejects_speeds_out_of_order() -> void:
	var tuning := MovementTuning.new()
	tuning.walk_speed = 9.0
	assert_false(tuning.validate().is_empty(), "andar não pode ser mais rápido que correr")


func test_rejects_dodge_without_charges() -> void:
	var tuning := MovementTuning.new()
	tuning.dodge_charges = 0
	assert_false(tuning.validate().is_empty(), "a esquiva precisa de pelo menos 1 carga")


func test_rejects_invulnerability_longer_than_the_dodge() -> void:
	var tuning := MovementTuning.new()
	tuning.dodge_invulnerability = 1.0
	assert_false(tuning.validate().is_empty(), "a invulnerabilidade cabe dentro da esquiva")


func test_traversal_times_by_kind() -> void:
	var tuning := MovementTuning.new()
	assert_almost(
		tuning.traversal_hold_time(MovementTuning.Traversal.CLIMB),
		tuning.climb_hold_time,
		"escalar usa o tempo de escalada"
	)
	assert_almost(
		tuning.traversal_duration(MovementTuning.Traversal.CRAWL),
		tuning.crawl_duration,
		"passar por baixo usa a duração própria"
	)
	assert_almost(
		tuning.traversal_duration(MovementTuning.Traversal.VAULT),
		tuning.vault_duration,
		"pular usa a duração própria"
	)
