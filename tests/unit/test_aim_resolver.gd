extends TestCase
## MV12: mira pelo cursor no teclado e mouse; pelo analógico, com correção leve, no controle.

var _assist: AimResolver.Assist


func before_each() -> void:
	_assist = AimResolver.Assist.new(200.0, deg_to_rad(30.0), deg_to_rad(12.0))


func test_cursor_gives_the_direction() -> void:
	var aim := AimResolver.from_cursor(Vector2(100.0, 100.0), Vector2(100.0, 40.0), Vector2.DOWN)
	assert_vector_almost(aim, Vector2.UP, "mira na direção do cursor")


func test_cursor_on_top_of_the_character_keeps_the_last_direction() -> void:
	var aim := AimResolver.from_cursor(Vector2(100.0, 100.0), Vector2(101.0, 100.0), Vector2.DOWN)
	assert_vector_almost(aim, Vector2.DOWN, "cursor em cima do personagem não muda a mira")


func test_released_stick_keeps_the_last_direction() -> void:
	var aim := AimResolver.from_stick(
		Vector2.ZERO, Vector2.LEFT, Vector2.ZERO, PackedVector2Array(), _assist
	)
	assert_vector_almost(aim, Vector2.LEFT, "analógico solto mantém a mira")


func test_stick_without_targets_gives_the_stick_direction() -> void:
	var aim := AimResolver.from_stick(
		Vector2(0.5, 0.0), Vector2.LEFT, Vector2.ZERO, PackedVector2Array(), _assist
	)
	assert_vector_almost(aim, Vector2.RIGHT, "sem alvos, vale a direção do analógico")


func test_assist_turns_towards_a_close_target() -> void:
	var target := Vector2.RIGHT.rotated(deg_to_rad(8.0)) * 100.0
	var aim := AimResolver.from_stick(
		Vector2.RIGHT, Vector2.LEFT, Vector2.ZERO, PackedVector2Array([target]), _assist
	)
	assert_almost(rad_to_deg(aim.angle()), 8.0, "alvo a 8 graus: a mira vai até ele", 0.01)


func test_assist_correction_is_limited() -> void:
	var target := Vector2.RIGHT.rotated(deg_to_rad(25.0)) * 100.0
	var aim := AimResolver.from_stick(
		Vector2.RIGHT, Vector2.LEFT, Vector2.ZERO, PackedVector2Array([target]), _assist
	)
	assert_almost(rad_to_deg(aim.angle()), 12.0, "a correção nunca passa de 12 graus", 0.01)


func test_assist_ignores_targets_outside_the_cone_or_too_far() -> void:
	var behind := Vector2.LEFT * 50.0
	var far := Vector2.RIGHT.rotated(deg_to_rad(5.0)) * 500.0
	var aim := AimResolver.from_stick(
		Vector2.RIGHT, Vector2.LEFT, Vector2.ZERO, PackedVector2Array([behind, far]), _assist
	)
	assert_vector_almost(aim, Vector2.RIGHT, "alvos fora do cone ou do alcance não mudam a mira")


func test_assist_picks_the_nearest_target() -> void:
	var near := Vector2.RIGHT.rotated(deg_to_rad(-6.0)) * 60.0
	var farther := Vector2.RIGHT.rotated(deg_to_rad(6.0)) * 150.0
	var aim := AimResolver.from_stick(
		Vector2.RIGHT, Vector2.LEFT, Vector2.ZERO, PackedVector2Array([farther, near]), _assist
	)
	assert_almost(rad_to_deg(aim.angle()), -6.0, "entre dois alvos, vale o mais próximo", 0.01)
