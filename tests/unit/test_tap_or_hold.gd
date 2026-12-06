extends TestCase
## UI09: o botão de Personagem abre o menu com um toque e mostra o objetivo ao segurar.

var _button: TapOrHold


func before_each() -> void:
	_button = TapOrHold.new()


func test_quick_press_is_a_tap_on_release() -> void:
	for _tick: int in 5:
		assert_eq(_button.update(true, TICK), TapOrHold.Event.NONE, "apertado, ainda nada")
	assert_eq(_button.update(false, TICK), TapOrHold.Event.TAP, "o toque vale ao soltar")
	assert_eq(_button.update(false, TICK), TapOrHold.Event.NONE, "uma vez só")


func test_long_press_is_a_hold_and_not_a_tap() -> void:
	var events: Array[TapOrHold.Event] = []
	for _tick: int in 40:
		var event := _button.update(true, TICK)
		if event != TapOrHold.Event.NONE:
			events.append(event)
	assert_eq(events.size(), 1, "segurar avisa uma vez só")
	assert_eq(events[0], TapOrHold.Event.HOLD, "e o aviso é de segurar")
	assert_true(_button.is_holding(), "enquanto segura, is_holding vale")
	assert_eq(_button.update(false, TICK), TapOrHold.Event.NONE, "soltar depois não é toque")
	assert_false(_button.is_holding(), "e o segurar acaba")


func test_hold_starts_at_the_hold_time() -> void:
	_button.hold_time = 0.49
	var steps := 0
	while _button.update(true, TICK) != TapOrHold.Event.HOLD and steps < 100:
		steps += 1
	# O primeiro passo só registra o aperto; o tempo conta a partir do seguinte.
	assert_eq(steps, 30, "com 0,49 s, o aviso vem depois de 30 passos apertado")


func test_cancelled_press_does_nothing() -> void:
	_button.update(true, TICK)
	_button.cancel(true)
	for _tick: int in 60:
		assert_eq(_button.update(true, TICK), TapOrHold.Event.NONE, "cancelado, não vira segurar")
	assert_eq(_button.update(false, TICK), TapOrHold.Event.NONE, "nem toque ao soltar")
	_button.update(true, TICK)
	assert_eq(_button.update(false, TICK), TapOrHold.Event.TAP, "o aperto seguinte vale de novo")
	_button.cancel(false)
	assert_eq(_button.update(false, TICK), TapOrHold.Event.NONE, "cancelar solto não inventa toque")
