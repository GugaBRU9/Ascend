extends TestCase
## RF09, CD03 e CD04: experiência por nível, estágios, pontos ganhos e o retorno
## decrescente dos bônus.

var _tuning: EvolutionTuning


func before_each() -> void:
	_tuning = EvolutionTuning.new()


func test_the_tuning_file_is_valid() -> void:
	var loaded := load(EvolutionTuning.PATH) as EvolutionTuning
	assert_true(loaded != null, "o arquivo de evolução carrega")
	assert_eq(loaded.validate().size(), 0, "e passa na conferência")
	var bad := EvolutionTuning.new()
	bad.level_cap = 0
	bad.half_points = 0.0
	bad.speed_move = 1.5
	assert_eq(bad.validate().size(), 3, "valores inválidos são apontados")


func test_each_level_needs_more_experience() -> void:
	assert_eq(EvolutionCurve.xp_to_next(1, _tuning), 20, "do 1 ao 2: 20")
	assert_eq(EvolutionCurve.xp_to_next(2, _tuning), 53, "do 2 ao 3: 53")
	var previous := 0
	for level: int in range(1, 101):
		var need := EvolutionCurve.xp_to_next(level, _tuning)
		assert_true(need > previous, "o nível %d pede mais que o anterior" % level)
		previous = need
	assert_true(previous < 20_000, "no nível 100 o número continua pequeno (CD03)")
	assert_eq(EvolutionCurve.xp_to_next(-5, _tuning), 20, "nível inválido vira o 1")


func test_stages_have_ten_levels() -> void:
	assert_eq(EvolutionCurve.stage_of(1, _tuning), 1, "nível 1: estágio 1")
	assert_eq(EvolutionCurve.stage_of(10, _tuning), 1, "nível 10: estágio 1")
	assert_eq(EvolutionCurve.stage_of(11, _tuning), 2, "nível 11: estágio 2")
	assert_eq(EvolutionCurve.stage_of(100, _tuning), 10, "nível 100: estágio 10")


func test_points_per_level() -> void:
	assert_eq(EvolutionCurve.points_at(1, _tuning), 3, "3 pontos no começo")
	assert_eq(EvolutionCurve.points_at(10, _tuning), 21, "21 no nível 10")


func test_diminishing_returns() -> void:
	assert_almost(EvolutionCurve.diminishing(0.5, 0, 5.0), 0.0, "sem pontos, nada")
	assert_almost(EvolutionCurve.diminishing(0.5, 5, 5.0), 0.25, "com 5 pontos, metade")
	var many := EvolutionCurve.diminishing(0.5, 1000, 5.0)
	assert_true(many < 0.5 and many > 0.49, "nunca o teto inteiro (CD04)")
	var first := EvolutionCurve.diminishing(1.0, 1, 5.0)
	var tenth := EvolutionCurve.diminishing(1.0, 10, 5.0) - EvolutionCurve.diminishing(1.0, 9, 5.0)
	assert_true(tenth < first, "cada ponto a mais rende menos")
