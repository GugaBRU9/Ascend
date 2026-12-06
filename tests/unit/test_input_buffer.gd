extends TestCase
## MV05: um comando apertado até 0,15 s antes da hora fica guardado.

const DODGE := &"dodge"
const ATTACK := &"attack"

var _buffer: InputBuffer


func before_each() -> void:
	_buffer = InputBuffer.new(0.15)


func test_empty_buffer_has_nothing() -> void:
	assert_false(_buffer.has(DODGE, 0.0), "sem aperto não há comando guardado")


func test_keeps_a_press_inside_the_window() -> void:
	_buffer.press(DODGE, 1.0)
	assert_true(_buffer.has(DODGE, 1.0), "vale no mesmo instante")
	assert_true(_buffer.has(DODGE, 1.1), "vale 0,10 s depois")
	assert_true(_buffer.has(DODGE, 1.15), "vale no limite de 0,15 s")


func test_drops_a_press_after_the_window() -> void:
	_buffer.press(DODGE, 1.0)
	assert_false(_buffer.has(DODGE, 1.2), "não vale 0,20 s depois")


func test_clear_forgets_the_press() -> void:
	_buffer.press(DODGE, 1.0)
	_buffer.clear(DODGE)
	assert_false(_buffer.has(DODGE, 1.0), "depois de executado, o comando some")


func test_actions_are_independent() -> void:
	_buffer.press(DODGE, 1.0)
	assert_false(_buffer.has(ATTACK, 1.0), "uma ação não vale pela outra")


func test_newer_press_replaces_the_older_one() -> void:
	_buffer.press(DODGE, 1.0)
	_buffer.press(DODGE, 1.3)
	assert_true(_buffer.has(DODGE, 1.4), "conta o aperto mais recente")


func test_negative_window_is_treated_as_zero() -> void:
	var strict := InputBuffer.new(-1.0)
	strict.press(DODGE, 1.0)
	assert_true(strict.has(DODGE, 1.0), "sem janela, só vale no mesmo instante")
	assert_false(strict.has(DODGE, 1.05), "sem janela, não guarda nada")
