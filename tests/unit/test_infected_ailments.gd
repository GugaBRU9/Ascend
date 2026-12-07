extends TestCase
## CR01: os efeitos dos fragmentos num infectado. A queimadura tira vida em pulsos até
## acabar; lentidão, atordoamento e empurrão duram o tempo dado; iguais não somam.

const STEP: float = 1.0 / 60.0


func test_burn_deals_its_damage_in_pulses() -> void:
	var ailments := InfectedAilments.new()
	ailments.burn(4.0, 3.0)
	var total := 0.0
	var pulses := 0
	for _frame: int in 240:
		var damage := ailments.tick(STEP)
		if damage > 0.0:
			pulses += 1
			total += damage
	assert_almost(total, 12.0, 0.01, "4 por segundo por 3 s")
	assert_eq(pulses, 6, "em pulsos de meio segundo")
	assert_false(ailments.is_burning(), "e acaba")


func test_same_effects_keep_the_strongest() -> void:
	var ailments := InfectedAilments.new()
	ailments.burn(4.0, 1.0)
	ailments.burn(2.0, 3.0)
	assert_almost(ailments.burn_dps, 4.0, 0.0001, "fica a queimadura mais forte")
	assert_almost(ailments.burn_left, 3.0, 0.0001, "com o tempo maior")
	ailments.slow_down(0.3, 1.0)
	ailments.slow_down(0.2, 1.0)
	assert_almost(ailments.speed_scale(), 0.7, 0.0001, "a lentidão mais forte")
	ailments.slow_down(5.0, 1.0)
	assert_almost(ailments.speed_scale(), 0.1, 0.0001, "e nunca para de vez")


func test_stun_and_push_last_their_time() -> void:
	var ailments := InfectedAilments.new()
	ailments.stun(0.5)
	ailments.push(Vector2(1.0, 0.0))
	assert_true(ailments.is_stunned(), "atordoado")
	assert_almost(ailments.push_velocity().x, 1.0 / InfectedAilments.PUSH_TIME, 0.001, "empurrado")
	for _frame: int in 31:
		ailments.tick(STEP)
	assert_false(ailments.is_stunned(), "o atordoamento passa")
	assert_true(ailments.push_velocity().is_zero_approx(), "e o empurrão também")
	ailments.burn(1.0, 1.0)
	ailments.clear()
	assert_false(ailments.is_burning(), "limpar tira tudo")
