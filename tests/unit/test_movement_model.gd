extends TestCase
## MV01 e MV02: tempos de resposta e velocidade de cada modo.

var _tuning: MovementTuning
var _model: MovementModel


func before_each() -> void:
	_tuning = MovementTuning.new()
	_model = MovementModel.new(_tuning)


func test_reaches_run_speed_within_a_tenth_of_a_second() -> void:
	var velocity := _run(Vector2.ZERO, Vector2.RIGHT, _tuning.run_speed, 6)
	assert_almost(velocity.x, _tuning.run_speed, "6 quadros devem bastar para a velocidade máxima")


func test_does_not_reach_run_speed_instantly() -> void:
	var velocity := _run(Vector2.ZERO, Vector2.RIGHT, _tuning.run_speed, 1)
	assert_true(velocity.x < _tuning.run_speed, "o primeiro quadro ainda está acelerando")
	assert_true(velocity.x > 0.0, "o personagem se move já no primeiro quadro (MV05)")


func test_stops_within_four_frames() -> void:
	var velocity := _run(Vector2.RIGHT * _tuning.run_speed, Vector2.ZERO, _tuning.run_speed, 4)
	assert_vector_almost(velocity, Vector2.ZERO, "4 quadros devem bastar para parar")


func test_reverses_within_three_frames() -> void:
	var velocity := _run(Vector2.RIGHT * _tuning.run_speed, Vector2.LEFT, _tuning.run_speed, 3)
	assert_almost(velocity.x, -_tuning.run_speed, "3 quadros devem bastar para inverter")


func test_quarter_turn_is_faster_than_accelerating_from_rest() -> void:
	var velocity := _run(Vector2.RIGHT * _tuning.run_speed, Vector2.DOWN, _tuning.run_speed, 3)
	assert_vector_almost(
		velocity, Vector2.DOWN * _tuning.run_speed, "virar 90 graus leva no máximo 3 quadros"
	)


func test_never_exceeds_target_speed() -> void:
	var velocity := _run(Vector2.ZERO, Vector2.RIGHT, _tuning.walk_speed, 30)
	assert_almost(velocity.length(), _tuning.walk_speed, "a velocidade para no alvo do modo")


func test_slows_down_when_mode_gets_slower() -> void:
	var velocity := _run(Vector2.RIGHT * _tuning.run_speed, Vector2.RIGHT, _tuning.crouch_speed, 10)
	assert_almost(velocity.x, _tuning.crouch_speed, "ao agachar, a velocidade cai para a do modo")


func test_sharp_turn_only_at_speed_and_against_movement() -> void:
	var running := Vector2.RIGHT * _tuning.run_speed
	assert_true(_model.is_sharp_turn(running, Vector2.LEFT), "inverter em corrida é virada brusca")
	assert_false(_model.is_sharp_turn(running, Vector2.RIGHT), "seguir em frente não é virada")
	assert_false(_model.is_sharp_turn(running, Vector2.ZERO), "soltar a direção não é virada")
	assert_false(
		_model.is_sharp_turn(Vector2.RIGHT * _tuning.walk_speed, Vector2.LEFT),
		"inverter andando não levanta poeira"
	)


func test_mode_speeds_match_the_requirements() -> void:
	assert_almost(MovementMode.speed(MovementMode.Mode.RUN, _tuning), 6.0, "correr é 6 m/s")
	assert_almost(MovementMode.speed(MovementMode.Mode.WALK, _tuning), 3.0, "andar é 3 m/s")
	assert_almost(MovementMode.speed(MovementMode.Mode.CROUCH, _tuning), 1.5, "agachado é 1,5 m/s")


func test_mode_resolution() -> void:
	assert_eq(
		MovementMode.resolve(false, false, 1.0, _tuning), MovementMode.Mode.RUN, "o padrão é correr"
	)
	assert_eq(
		MovementMode.resolve(false, false, 0.0, _tuning),
		MovementMode.Mode.RUN,
		"parado continua no modo padrão"
	)
	assert_eq(
		MovementMode.resolve(false, true, 1.0, _tuning), MovementMode.Mode.WALK, "segurar Alt anda"
	)
	assert_eq(
		MovementMode.resolve(false, false, 0.4, _tuning),
		MovementMode.Mode.WALK,
		"inclinar pouco o analógico anda"
	)
	assert_eq(
		MovementMode.resolve(true, true, 1.0, _tuning),
		MovementMode.Mode.CROUCH,
		"agachado vence os outros modos"
	)


func _run(velocity: Vector2, wish: Vector2, target_speed: float, frames: int) -> Vector2:
	var current := velocity
	for _frame: int in frames:
		current = _model.step(current, wish, target_speed, TICK)
	return current
