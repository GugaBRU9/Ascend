extends TestCase
## UI01: cada elemento do HUD aparece enquanto é útil e some sozinho um tempo depois.


func test_shows_while_the_condition_holds() -> void:
	var rule := LingerVisibility.new(3.0)
	assert_false(rule.is_showing(), "começa escondido")
	assert_true(rule.tick(TICK, true), "aparece quando a condição vale")
	for _tick: int in 600:
		rule.tick(TICK, true)
	assert_true(rule.is_showing(), "e continua enquanto ela valer")


func test_lingers_after_the_condition_ends() -> void:
	var rule := LingerVisibility.new(3.0)
	rule.tick(TICK, true)
	for _tick: int in 170:
		rule.tick(TICK, false)
	assert_true(rule.is_showing(), "2,8 s depois ainda aparece")
	for _tick: int in 15:
		rule.tick(TICK, false)
	assert_false(rule.is_showing(), "some 3 s depois que a condição acaba")


func test_show_for_is_a_timed_pulse() -> void:
	var rule := LingerVisibility.new(0.0)
	rule.tick(TICK, true)
	assert_false(rule.tick(TICK, false), "sem tempo de sobra, some na hora")
	rule.show_for(4.0)
	for _tick: int in 230:
		rule.tick(TICK, false)
	assert_true(rule.is_showing(), "um pulso de 4 s ainda vale aos 3,8 s")
	for _tick: int in 15:
		rule.tick(TICK, false)
	assert_false(rule.is_showing(), "e acaba aos 4 s")
	rule.show_for(4.0)
	rule.show_for(1.0)
	for _tick: int in 120:
		rule.tick(TICK, false)
	assert_true(rule.is_showing(), "um pulso menor não encurta o que já estava valendo")
	rule.hide()
	assert_false(rule.is_showing(), "hide esconde na hora")
