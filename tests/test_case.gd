class_name TestCase
extends RefCounted
## Base dos testes unitários: guarda as falhas e oferece as comparações usadas nos testes.
##
## Cada arquivo `tests/unit/test_*.gd` estende esta classe. Todo método que começa com
## `test_` é um teste. `before_each`, se existir, roda antes de cada um.

const DEFAULT_TOLERANCE: float = 0.0001
## Um passo de física a 60 Hz, usado para simular o tempo nos testes.
const TICK: float = 1.0 / 60.0

var failures: PackedStringArray = PackedStringArray()
var checks: int = 0

var _current_test: String = ""


func begin_test(test_name: String) -> void:
	_current_test = test_name


func assert_true(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		_fail(message)


func assert_false(condition: bool, message: String) -> void:
	assert_true(not condition, message)


func assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	checks += 1
	if actual != expected:
		_fail("%s (esperado %s, obtido %s)" % [message, str(expected), str(actual)])


func assert_almost(
	actual: float, expected: float, message: String, tolerance: float = DEFAULT_TOLERANCE
) -> void:
	checks += 1
	if absf(actual - expected) > tolerance:
		_fail("%s (esperado %f, obtido %f)" % [message, expected, actual])


func assert_vector_almost(
	actual: Vector2, expected: Vector2, message: String, tolerance: float = DEFAULT_TOLERANCE
) -> void:
	checks += 1
	if actual.distance_to(expected) > tolerance:
		_fail("%s (esperado %s, obtido %s)" % [message, str(expected), str(actual)])


func _fail(message: String) -> void:
	failures.append("%s: %s" % [_current_test, message])
