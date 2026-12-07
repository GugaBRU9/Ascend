extends TestCase
## RF05, RF09 e RF12: experiência e níveis, pontos livres, redistribuição com custo,
## habilidades liberadas pelos pontos e equipadas em 2 espaços, e o salvamento conferido.

const FIRE := EvolutionType.Kind.FIRE
const SPEED := EvolutionType.Kind.SPEED

var _state: EvolutionState


func before_each() -> void:
	_state = EvolutionState.new(EvolutionTuning.new())


func test_experience_raises_levels_and_points() -> void:
	var levels: Array[int] = []
	_state.leveled_up.connect(func(level: int) -> void: levels.append(level))
	assert_eq(_state.unspent(), 3, "começa com 3 pontos")
	assert_eq(_state.gain_xp(19), 0, "19 de 20 não sobe")
	assert_eq(_state.gain_xp(1), 1, "20 sobe para o nível 2")
	assert_eq(_state.level, 2, "nível 2")
	assert_eq(_state.xp, 0, "a experiência recomeça")
	assert_eq(_state.unspent(), 5, "e ganha 2 pontos")
	assert_eq(_state.gain_xp(53 + 93 + 5), 2, "experiência de sobra sobe vários níveis")
	assert_eq(_state.xp, 5, "e o que sobra fica")
	assert_eq(levels, [2, 3, 4] as Array[int], "cada nível é avisado")
	assert_eq(_state.gain_xp(-10), 0, "experiência negativa não faz nada")


func test_level_cap_banks_experience() -> void:
	_state.gain_xp(1_000_000)
	assert_eq(_state.level, 10, "para no nível máximo desta versão")
	assert_true(_state.is_max_level(), "e diz que é o máximo")
	assert_eq(_state.unspent(), 21, "com todos os pontos")
	assert_eq(
		_state.xp, _state.xp_to_next() * EvolutionState.MAX_BANKED_LEVELS, "a sobra tem limite"
	)
	assert_eq(_state.stage(), 1, "ainda no estágio 1")


func test_points_go_anywhere() -> void:
	assert_eq(_state.invest(FIRE), "", "um ponto em Fogo")
	assert_eq(_state.invest(SPEED), "", "outro em Velocidade")
	assert_eq(_state.points_in(FIRE), 1, "Fogo tem 1")
	assert_eq(_state.unspent(), 1, "sobra 1")
	_state.invest(FIRE)
	assert_eq(_state.invest(FIRE), EvolutionState.NO_POINTS, "sem pontos, não investe")
	assert_eq(_state.invest(42), EvolutionState.NO_TYPE, "tipo inválido é recusado")
	assert_eq(_state.points_in(42), 0, "e não tem pontos")


func test_refund_costs_experience() -> void:
	_state.invest(FIRE)
	assert_eq(_state.refund_cost(), 3, "tirar custa 15% do nível (20) arredondado para cima")
	assert_eq(
		_state.refund(FIRE), EvolutionState.NOT_ENOUGH_XP % [3, 0], "sem experiência, não tira"
	)
	_state.gain_xp(10)
	assert_eq(_state.refund(FIRE), "", "com experiência, tira")
	assert_eq(_state.xp, 7, "pagando o custo")
	assert_eq(_state.unspent(), 3, "e o ponto volta para distribuir")
	assert_eq(
		_state.refund(FIRE), EvolutionState.NOTHING_TO_REMOVE % "Fogo", "sem pontos, nada a tirar"
	)


func test_abilities_need_points_and_two_slots() -> void:
	var flame := AbilityCatalog.find(&"labareda")
	assert_false(_state.is_unlocked(flame), "a Labareda começa trancada")
	assert_true(_state.equip(0, &"labareda").begins_with("Labareda pede 3"), "e não equipa")
	for _point: int in 3:
		_state.invest(FIRE)
	assert_true(_state.is_unlocked(flame), "3 pontos em Fogo liberam")
	assert_eq(_state.equip(0, &"labareda"), "", "e ela vai para o espaço 1")
	assert_eq(_state.equipped(0), &"labareda", "no espaço 1")
	assert_eq(_state.equip(1, &"labareda"), "", "pôr no espaço 2")
	assert_eq(_state.equipped(0), EvolutionState.NO_ABILITY, "tira do espaço 1")
	assert_eq(_state.slot_of(&"labareda"), 1, "ela fica num só")
	assert_eq(_state.equip(2, &"labareda"), EvolutionState.BAD_SLOT, "espaço inválido")
	assert_eq(_state.equip(0, &"nada"), EvolutionState.UNKNOWN_ABILITY, "habilidade inválida")
	_state.gain_xp(19)
	_state.refund(FIRE)
	assert_eq(_state.equipped(1), EvolutionState.NO_ABILITY, "ao perder os pontos, ela sai")
	_state.invest(FIRE)
	_state.equip(0, &"labareda")
	_state.unequip(0)
	assert_eq(_state.equipped(0), EvolutionState.NO_ABILITY, "e pode sair à mão")


func test_save_round_trip() -> void:
	_state.gain_xp(80)
	for _point: int in 3:
		_state.invest(FIRE)
	_state.invest(SPEED)
	_state.equip(1, &"labareda")
	var text := JSON.stringify(_state.to_dict())
	var problems := PackedStringArray()
	var back := EvolutionState.from_dict(
		JSON.parse_string(text) as Dictionary, problems, EvolutionTuning.new()
	)
	assert_eq(problems.size(), 0, "nada a corrigir")
	assert_eq(back.level, _state.level, "o nível volta")
	assert_eq(back.xp, _state.xp, "a experiência volta")
	assert_eq(back.points_in(FIRE), 3, "os pontos voltam")
	assert_eq(back.unspent(), _state.unspent(), "e os que sobravam")
	assert_eq(back.equipped(1), &"labareda", "a habilidade volta ao espaço")
	assert_eq(JSON.stringify(back.to_dict()), text, "gravar de novo dá o mesmo texto")


func test_bad_save_data_is_fixed() -> void:
	var problems := PackedStringArray()
	var points := [9, 9, 9, 0, 0, 0, 0, 0, 0]
	var data := {"level": 500, "xp": 1.5, "points": points, "unspent": 0, "equipped": ["tremor", 3]}
	var state := EvolutionState.from_dict(data, problems, EvolutionTuning.new())
	assert_eq(state.level, 10, "nível acima do máximo vira o máximo")
	assert_eq(state.xp, 0, "experiência quebrada vira zero")
	assert_eq(state.unspent(), 21, "pontos que não batem voltam todos para distribuir")
	assert_eq(state.points_in(EvolutionType.Kind.SPEED), 0, "e os tipos zeram")
	assert_eq(state.equipped(0), EvolutionState.NO_ABILITY, "habilidade trancada sai")
	assert_eq(problems.size(), 5, "cada correção é apontada")
	var empty := EvolutionState.from_dict({}, PackedStringArray(), EvolutionTuning.new())
	assert_eq(empty.level, 1, "sem dados, nível 1")
	assert_eq(empty.unspent(), 3, "com os pontos do começo")
