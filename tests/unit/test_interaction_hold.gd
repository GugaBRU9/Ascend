extends TestCase
## CB08: levantar um companheiro pede para segurar o botão por um tempo.

var _hold: InteractionHold


func before_each() -> void:
	_hold = InteractionHold.new()


func test_idle_does_nothing() -> void:
	assert_false(_hold.is_active(), "começa sem interação em curso")
	assert_eq(_hold.tick(TICK, true), InteractionHold.Result.NONE, "sem interação, nada acontece")
	assert_almost(_hold.progress(), 0.0, "e o progresso é zero")


func test_completes_after_the_hold_time() -> void:
	_hold.begin(2.0)
	assert_true(_hold.is_active(), "a interação começou")
	for _tick: int in 60:
		assert_eq(_hold.tick(TICK, true), InteractionHold.Result.HOLDING, "segurando")
	assert_almost(_hold.progress(), 0.5, "na metade do tempo, metade do progresso", 0.001)
	for _tick: int in 59:
		_hold.tick(TICK, true)
	assert_true(_hold.is_active(), "um passo antes dos 2 s, ainda não terminou")
	assert_eq(_hold.tick(TICK, true), InteractionHold.Result.DONE, "termina aos 2 s")
	assert_false(_hold.is_active(), "e a interação acaba")
	assert_eq(_hold.tick(TICK, true), InteractionHold.Result.NONE, "não termina duas vezes")


func test_releasing_or_leaving_cancels() -> void:
	_hold.begin(2.0)
	for _tick: int in 90:
		_hold.tick(TICK, true)
	assert_eq(_hold.tick(TICK, false), InteractionHold.Result.CANCELLED, "soltar o botão cancela")
	assert_false(_hold.is_active(), "a interação acaba")
	assert_almost(_hold.progress(), 0.0, "e o progresso volta a zero")
	_hold.begin(2.0)
	assert_eq(_hold.tick(TICK, true), InteractionHold.Result.HOLDING, "recomeça do zero")
	assert_almost(_hold.progress(), TICK / 2.0, "sem aproveitar o tempo de antes", 0.001)


func test_cancel_stops_the_count() -> void:
	_hold.begin(1.0)
	_hold.tick(TICK, true)
	_hold.cancel()
	assert_false(_hold.is_active(), "cancelada, não há interação em curso")
	assert_eq(_hold.tick(TICK, true), InteractionHold.Result.NONE, "e ela não termina depois")


func test_zero_time_completes_at_once() -> void:
	_hold.begin(0.0)
	assert_eq(
		_hold.tick(TICK, true), InteractionHold.Result.DONE, "sem tempo, termina no primeiro passo"
	)
