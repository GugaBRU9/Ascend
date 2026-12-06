extends TestCase
## MV03: 3 m em 0,25 s, invulnerável nos primeiros 0,15 s, 2 cargas de 0,8 s.

var _tuning: MovementTuning
var _dodge: DodgeModel


func before_each() -> void:
	_tuning = MovementTuning.new()
	_dodge = DodgeModel.new(_tuning)


func test_covers_three_meters_in_a_quarter_second() -> void:
	assert_true(_dodge.try_start(Vector2.RIGHT), "a esquiva começa com carga disponível")
	var travelled := Vector2.ZERO
	var frames := 0
	while _dodge.is_active() and frames < 100:
		travelled += _dodge.advance(TICK)
		frames += 1
	assert_vector_almost(travelled, Vector2(3.0, 0.0), "a esquiva desloca exatamente 3 m")
	assert_eq(frames, 15, "0,25 s são 15 quadros a 60 FPS")


func test_direction_is_normalized() -> void:
	_dodge.try_start(Vector2(10.0, 0.0))
	var travelled := Vector2.ZERO
	while _dodge.is_active():
		travelled += _dodge.advance(TICK)
	assert_almost(travelled.length(), 3.0, "a distância não depende do tamanho do vetor pedido")


func test_invulnerable_only_at_the_start() -> void:
	_dodge.try_start(Vector2.RIGHT)
	assert_true(_dodge.is_invulnerable(), "invulnerável no quadro em que começa")
	_advance(6)
	assert_true(_dodge.is_invulnerable(), "invulnerável aos 0,10 s")
	_advance(6)
	assert_false(_dodge.is_invulnerable(), "vulnerável aos 0,20 s")
	_advance(10)
	assert_false(_dodge.is_invulnerable(), "vulnerável depois da esquiva")


func test_has_two_charges() -> void:
	assert_eq(_dodge.charges, 2, "começa com 2 cargas")
	assert_true(_dodge.try_start(Vector2.RIGHT), "primeira esquiva")
	assert_false(_dodge.try_start(Vector2.RIGHT), "não começa outra no meio de uma")
	_advance(15)
	assert_true(_dodge.try_start(Vector2.RIGHT), "segunda esquiva")
	_advance(15)
	assert_false(_dodge.try_start(Vector2.RIGHT), "sem carga, não esquiva")
	assert_eq(_dodge.charges, 0, "as duas cargas foram gastas")


func test_rejects_empty_direction() -> void:
	assert_false(_dodge.try_start(Vector2.ZERO), "sem direção, não esquiva")
	assert_eq(_dodge.charges, 2, "nenhuma carga é gasta")


func test_recharges_one_charge_at_a_time() -> void:
	_spend_both_charges()
	_dodge.recharge(0.79)
	assert_eq(_dodge.charges, 0, "antes de 0,8 s nenhuma carga voltou")
	_dodge.recharge(0.02)
	assert_eq(_dodge.charges, 1, "depois de 0,8 s volta uma carga")
	_dodge.recharge(0.8)
	assert_eq(_dodge.charges, 2, "depois de mais 0,8 s volta a outra")
	_dodge.recharge(5.0)
	assert_eq(_dodge.charges, 2, "nunca passa do máximo")


func test_injury_slows_recharge() -> void:
	_spend_both_charges()
	_dodge.recharge_time_scale = 1.5
	_dodge.recharge(1.19)
	assert_eq(_dodge.charges, 0, "com as costas distendidas, 0,8 s vira 1,2 s")
	_dodge.recharge(0.02)
	assert_eq(_dodge.charges, 1, "a carga volta depois de 1,2 s")


func test_idle_advance_returns_zero() -> void:
	assert_vector_almost(_dodge.advance(TICK), Vector2.ZERO, "sem esquiva não há deslocamento")


func _advance(frames: int) -> void:
	for _frame: int in frames:
		_dodge.advance(TICK)


func _spend_both_charges() -> void:
	_dodge.try_start(Vector2.RIGHT)
	_advance(15)
	_dodge.try_start(Vector2.RIGHT)
	_advance(15)
