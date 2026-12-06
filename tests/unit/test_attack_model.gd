extends TestCase
## CB01, MV06 e MV07: combo de 3 golpes, golpe carregado, investida e cancelamento.

var _weapon: WeaponData
var _attack: AttackModel


func before_each() -> void:
	_weapon = WeaponData.new()
	_attack = AttackModel.new(_weapon)


func test_default_weapon_is_valid() -> void:
	assert_true(_weapon.validate().is_empty(), "os valores padrão não têm problemas")
	_weapon.combo_damage = PackedFloat32Array()
	assert_false(_weapon.validate().is_empty(), "uma arma sem golpes é inválida")


func test_tap_strikes_after_the_windup() -> void:
	assert_true(_attack.try_start(Vector2.RIGHT), "o golpe começa no quadro do aperto (MV05)")
	assert_eq(_attack.state, AttackModel.State.WINDUP, "entra na preparação")
	assert_eq(_run(4, false), AttackModel.Strike.NONE, "ainda não bateu aos 4 quadros")
	assert_eq(_tick(false), AttackModel.Strike.LIGHT, "bate no quinto quadro")
	assert_almost(_attack.strike_damage, 20.0, "o primeiro golpe tira 20")
	assert_almost(_attack.strike_knockback, 0.0, "golpe comum não empurra (CB02)")


func test_lunge_covers_the_weapon_distance() -> void:
	_attack.try_start(Vector2.RIGHT)
	var travelled := Vector2.ZERO
	for _frame: int in 10:
		travelled += _attack.advance_lunge(TICK)
		_tick(false)
	assert_vector_almost(travelled, Vector2(0.75, 0.0), "a investida avança 0,75 m (MV07)")


func test_combo_has_three_hits_with_rising_damage() -> void:
	var damages := PackedFloat32Array()
	for _hit: int in 3:
		assert_true(_attack.try_start(Vector2.RIGHT), "o próximo golpe do combo começa")
		_run_until_strike(false)
		damages.append(_attack.strike_damage)
		_run(7, false)
	assert_eq(damages, PackedFloat32Array([20.0, 20.0, 30.0]), "o combo é 20, 20 e 30")
	assert_false(_attack.try_start(Vector2.RIGHT), "depois do terceiro golpe, espera a recuperação")
	_run(30, false)
	assert_true(_attack.try_start(Vector2.RIGHT), "depois da recuperação, o combo recomeça")
	_run_until_strike(false)
	assert_almost(_attack.strike_damage, 20.0, "recomeça do primeiro golpe")


func test_next_hit_waits_for_the_combo_window() -> void:
	_attack.try_start(Vector2.RIGHT)
	_run_until_strike(false)
	assert_false(_attack.try_start(Vector2.RIGHT), "logo depois de bater ainda não pode")
	_run(6, false)
	assert_true(_attack.try_start(Vector2.RIGHT), "depois de 0,1 s o próximo golpe sai")
	assert_eq(_attack.hit_index, 1, "é o segundo golpe do combo")


func test_combo_resets_after_a_pause() -> void:
	_attack.try_start(Vector2.RIGHT)
	_run(60, false)
	assert_eq(_attack.state, AttackModel.State.IDLE, "o ataque terminou")
	_attack.try_start(Vector2.RIGHT)
	assert_eq(_attack.hit_index, 0, "depois de uma pausa, volta ao primeiro golpe")


func test_holding_charges_and_release_strikes() -> void:
	_attack.try_start(Vector2.RIGHT)
	assert_eq(_run_until_strike(true), AttackModel.Strike.LIGHT, "segurar ainda dá o golpe comum")
	_run(20, true)
	assert_true(_attack.is_charging(), "segurando depois do golpe, começa a carregar")
	_run(20, true)
	assert_almost(_attack.charge_ratio(), 1.0, "a carga fica pronta aos 0,6 s")
	_tick(false)
	assert_eq(_attack.state, AttackModel.State.WINDUP, "soltar dispara o golpe carregado")
	assert_eq(_run_until_strike(false), AttackModel.Strike.CHARGED, "o golpe carregado bate")
	assert_almost(_attack.strike_damage, 40.0, "o golpe carregado tira 40")
	assert_almost(_attack.strike_knockback, 2.0, "e empurra 2 m (CB01)")


func test_releasing_early_cancels_the_charge() -> void:
	_attack.try_start(Vector2.RIGHT)
	_run_until_strike(true)
	_run(16, true)
	assert_true(_attack.is_charging(), "começou a carregar")
	_tick(false)
	assert_eq(_attack.state, AttackModel.State.IDLE, "soltar antes da hora não dá golpe")


func test_charged_strike_uses_the_aim_at_release() -> void:
	_attack.try_start(Vector2.RIGHT)
	_run_until_strike(true)
	_run(40, true)
	_attack.tick(TICK, false, Vector2.UP)
	_run_until_strike(false)
	assert_vector_almost(
		_attack.strike_direction, Vector2.UP, "o golpe sai para onde a mira aponta"
	)


func test_dodge_cancels_recovery_but_not_the_strike() -> void:
	_attack.try_start(Vector2.RIGHT)
	assert_false(_attack.can_cancel(), "a preparação do golpe não é cancelada")
	assert_false(_attack.cancel(), "cancelar na preparação não faz nada")
	_run_until_strike(false)
	assert_true(_attack.can_cancel(), "a recuperação pode ser cancelada (MV06)")
	assert_true(_attack.cancel(), "a esquiva cancela o fim do ataque")
	assert_eq(_attack.state, AttackModel.State.IDLE, "o personagem fica livre")


func test_injuries_change_damage_and_charge_time() -> void:
	_attack.damage_scale = 0.8
	_attack.try_start(Vector2.RIGHT)
	_run_until_strike(false)
	assert_almost(_attack.strike_damage, 16.0, "com corte, o golpe tira 20% a menos (SB05)")
	_run(60, false)
	_attack.charge_time_scale = 1.5
	_attack.try_start(Vector2.RIGHT)
	_run_until_strike(true)
	_run(36, true)
	assert_true(_attack.charge_ratio() < 1.0, "com queimadura, 0,7 s ainda não carrega")
	_run(14, true)
	assert_almost(_attack.charge_ratio(), 1.0, "a carga fica pronta aos 0,9 s")


func test_rejects_empty_direction() -> void:
	assert_false(_attack.try_start(Vector2.ZERO), "sem direção, não ataca")
	assert_eq(_attack.state, AttackModel.State.IDLE, "continua parado")


func _tick(held: bool) -> AttackModel.Strike:
	return _attack.tick(TICK, held, Vector2.RIGHT)


# Avança `frames` passos e devolve o último golpe que bateu no caminho.
func _run(frames: int, held: bool) -> AttackModel.Strike:
	var last := AttackModel.Strike.NONE
	for _frame: int in frames:
		var strike := _tick(held)
		if strike != AttackModel.Strike.NONE:
			last = strike
	return last


func _run_until_strike(held: bool) -> AttackModel.Strike:
	for _frame: int in 120:
		var strike := _tick(held)
		if strike != AttackModel.Strike.NONE:
			return strike
	return AttackModel.Strike.NONE
