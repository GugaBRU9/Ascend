extends TestCase
## RF07.6 e CB02: o infectado vaga, persegue quem vê, ataca e reage aos golpes.

var _data: InfectedData
var _brain: InfectedBrain
var _position: Vector2


func before_each() -> void:
	_data = InfectedData.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_position = Vector2.ZERO
	_brain = InfectedBrain.new(_data, _position, rng)
	_brain.facing = Vector2.DOWN


func test_chases_a_visible_target() -> void:
	var target := Vector2(0.0, 6.0)
	_step(target, true)
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "ao ver o alvo, passa a perseguir")
	_step(target, true)
	assert_vector_almost(_brain.wish_velocity, Vector2(0.0, 5.5), "corre a 5,5 m/s até o alvo")


func test_vision_is_a_cone_while_wandering() -> void:
	assert_true(_brain.notices(_position, Vector2(0.0, 8.0)), "vê o alvo à frente")
	assert_false(_brain.notices(_position, Vector2(0.0, -8.0)), "não vê o alvo às costas")
	assert_false(_brain.notices(_position, Vector2(0.0, 13.0)), "não vê além de 12 m")
	assert_true(_brain.notices(_position, Vector2(0.0, -1.0)), "percebe o alvo encostado nele")


func test_sees_all_around_while_chasing() -> void:
	_step(Vector2(0.0, 6.0), true)
	assert_true(_brain.notices(_position, Vector2(0.0, -8.0)), "perseguindo, vê o alvo às costas")


func test_attack_has_windup_lunge_and_recovery() -> void:
	var target := Vector2(0.0, 1.0)
	_step(target, true)
	var started := _step(target, true)
	assert_eq(started, InfectedBrain.Event.WINDUP_STARTED, "perto do alvo, prepara o ataque")
	_run(26, target, true)
	assert_eq(_brain.state, InfectedBrain.State.WINDUP, "a preparação dura 0,45 s")
	assert_true(_brain.windup_ratio() > 0.9, "o aviso do ataque está quase cheio")
	_step(target, true)
	assert_eq(_brain.state, InfectedBrain.State.LUNGE, "depois da preparação vem o bote")
	var before := _position
	assert_eq(_run(5, target, true), InfectedBrain.Event.NONE, "o golpe bate só no fim do bote")
	assert_eq(_step(target, true), InfectedBrain.Event.STRIKE, "o golpe bate no fim do bote")
	assert_vector_almost(_position - before, Vector2(0.0, 0.6), "o bote avança 0,6 m")
	var hit := _brain.attack_hit(_position)
	assert_almost(hit.damage, 25.0, "o ataque tira 25 de vida")
	assert_vector_almost(hit.direction, Vector2.DOWN, "o ataque sai na direção travada")
	_run(41, target, true)
	assert_eq(_brain.state, InfectedBrain.State.RECOVER, "fica parado 0,7 s depois de atacar")
	_step(target, true)
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "depois volta a perseguir")


func test_gives_up_after_five_seconds_without_seeing() -> void:
	var target := Vector2(0.0, 6.0)
	_step(target, true)
	_run(290, target, false)
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "antes de 5 s ainda procura")
	assert_almost(_position.distance_to(target), 0.0, "vai até onde viu o alvo", 0.3)
	_run(15, target, false)
	assert_eq(_brain.state, InfectedBrain.State.WANDER, "depois de 5 s sem ver, desiste (RF07.6)")


func test_common_hit_does_not_interrupt_the_attack() -> void:
	var target := Vector2(0.0, 1.0)
	_step(target, true)
	_step(target, true)
	var result := _brain.take_hit(_hit(20.0, false))
	assert_eq(result, InfectedBrain.HitResult.HURT, "o golpe comum tira vida")
	assert_eq(_brain.state, InfectedBrain.State.WINDUP, "mas ele não recua nem para (CB02)")
	assert_almost(_brain.health.current, 40.0, "sobram 40 de vida")


func test_charged_hit_knocks_down_and_pushes() -> void:
	var result := _brain.take_hit(_hit(40.0, true))
	assert_eq(result, InfectedBrain.HitResult.KNOCKED_DOWN, "o golpe carregado derruba (CB01)")
	assert_true(_brain.is_downed(), "ele fica no chão")
	_run(12, Vector2.ZERO, false)
	assert_vector_almost(_position, Vector2(2.0, 0.0), "é empurrado 2 m")
	_run(107, Vector2.ZERO, false)
	assert_true(_brain.is_downed(), "antes de 2 s continua no chão")
	assert_eq(_step(Vector2.ZERO, false), InfectedBrain.Event.GOT_UP, "levanta em 2 s (CB02)")
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "e volta a perseguir")


func test_any_hit_finishes_a_downed_infected() -> void:
	_brain.take_hit(_hit(40.0, true))
	var result := _brain.take_hit(_hit(1.0, false))
	assert_eq(result, InfectedBrain.HitResult.KILLED, "qualquer golpe finaliza quem está no chão")
	assert_true(_brain.is_dead(), "ele morre")


func test_full_combo_kills_the_common_infected() -> void:
	assert_eq(_brain.take_hit(_hit(20.0, false)), InfectedBrain.HitResult.HURT, "primeiro golpe")
	assert_eq(_brain.take_hit(_hit(20.0, false)), InfectedBrain.HitResult.HURT, "segundo golpe")
	assert_eq(_brain.take_hit(_hit(30.0, false)), InfectedBrain.HitResult.KILLED, "o terceiro mata")
	assert_eq(_brain.take_hit(_hit(30.0, false)), InfectedBrain.HitResult.IGNORED, "morto, ignora")
	assert_eq(_step(Vector2(0.0, 1.0), true), InfectedBrain.Event.NONE, "morto, não faz nada")
	assert_eq(_brain.state, InfectedBrain.State.DEAD, "continua morto")


func test_a_hit_from_behind_starts_the_chase() -> void:
	var attacker := Vector2(-3.0, 0.0)
	var hit := _hit(20.0, false)
	hit.origin = attacker
	_brain.take_hit(hit)
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "golpeado enquanto vaga, passa a perseguir")
	_step(attacker, false)
	assert_true(_brain.wish_velocity.x < -5.0, "vai para o lado de onde veio o golpe")


func test_some_types_cannot_be_knocked_down() -> void:
	_data.can_be_knocked_down = false
	var result := _brain.take_hit(_hit(40.0, true))
	assert_eq(result, InfectedBrain.HitResult.HURT, "tipo que não pode ser derrubado só perde vida")
	assert_false(_brain.is_downed(), "continua de pé")


func test_wanders_near_home() -> void:
	var farthest := 0.0
	for _frame: int in 3600:
		_step(Vector2.ZERO, false)
		farthest = maxf(farthest, _position.length())
	assert_eq(_brain.state, InfectedBrain.State.WANDER, "sem alvo, continua vagando")
	assert_true(farthest > 0.3, "ele sai do lugar")
	assert_true(farthest <= _data.wander_radius + 0.3, "sem se afastar mais de 3 m do ponto")


func test_goes_to_a_noise_and_searches_there() -> void:
	var noise := Vector2(6.0, 0.0)
	_brain.hear(noise)
	assert_eq(_brain.state, InfectedBrain.State.INVESTIGATE, "ao ouvir um barulho, vai ver (SB01)")
	_step(Vector2.ZERO, false)
	assert_vector_almost(_brain.wish_velocity, Vector2(3.0, 0.0), "anda a 3 m/s até a origem")
	_run(125, Vector2.ZERO, false)
	assert_almost(_position.distance_to(noise), 0.0, "chega ao lugar do barulho", 0.3)
	_run(160, Vector2.ZERO, false)
	assert_eq(_brain.state, InfectedBrain.State.INVESTIGATE, "fica 3 s procurando no lugar")
	_run(25, Vector2.ZERO, false)
	assert_eq(_brain.state, InfectedBrain.State.WANDER, "sem achar nada, volta a vagar")


func test_a_newer_noise_replaces_the_older() -> void:
	_brain.hear(Vector2(6.0, 0.0))
	_run(30, Vector2.ZERO, false)
	_brain.hear(Vector2(0.0, -6.0))
	_step(Vector2.ZERO, false)
	assert_true(_brain.wish_velocity.y < -2.0, "muda de rumo para o barulho mais novo")


func test_seeing_the_target_beats_the_noise() -> void:
	_brain.hear(Vector2(6.0, 0.0))
	_step(Vector2.ZERO, false)
	_step(Vector2(0.0, 4.0), true)
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "ao ver o alvo, larga o barulho e persegue")
	assert_true(_brain.is_hunting(), "e passa a saber do alvo")


func test_noise_keeps_the_chase_alive() -> void:
	var target := Vector2(0.0, 6.0)
	_step(target, true)
	_run(280, target, false)
	_brain.hear(Vector2(4.0, 6.0))
	_run(280, target, false)
	assert_eq(_brain.state, InfectedBrain.State.CHASE, "com barulho, a perseguição continua")
	assert_almost(_position.distance_to(Vector2(4.0, 6.0)), 0.0, "ele vai aonde ouviu", 0.3)
	_run(30, target, false)
	assert_eq(_brain.state, InfectedBrain.State.WANDER, "5 s de silêncio e sem ver: desiste")


func test_noise_does_not_distract_from_a_visible_target() -> void:
	var target := Vector2(0.0, 6.0)
	_step(target, true)
	_brain.hear(Vector2(-6.0, 0.0))
	_step(target, true)
	assert_true(_brain.wish_velocity.y > 5.0, "vendo o alvo, continua indo até ele")


func test_gives_up_a_noise_it_cannot_reach() -> void:
	_brain.hear(Vector2(6.0, 0.0))
	for _frame: int in 1250:
		# Preso atrás de uma parede: ele quer andar, mas não sai do lugar.
		_brain.tick(TICK, _position, Vector2.ZERO, false)
	assert_eq(_brain.state, InfectedBrain.State.WANDER, "depois de 20 s sem chegar, desiste")


func test_dead_infected_does_not_hear() -> void:
	_brain.take_hit(_hit(100.0, false))
	_brain.hear(Vector2(6.0, 0.0))
	assert_eq(_brain.state, InfectedBrain.State.DEAD, "morto, não reage a barulho")


func _hit(damage: float, knocks_down: bool) -> HitInfo:
	var hit := HitInfo.new()
	hit.origin = Vector2(-1.0, 0.0)
	hit.direction = Vector2.RIGHT
	hit.damage = damage
	hit.knocks_down = knocks_down
	hit.knockback = 2.0 if knocks_down else 0.0
	return hit


# Um passo de física como o nó `Infected` faz: move e depois decide.
func _step(target: Vector2, target_visible: bool) -> InfectedBrain.Event:
	_position += _brain.advance_slide(TICK)
	_position += _brain.wish_velocity * TICK
	return _brain.tick(TICK, _position, target, target_visible)


# Avança `frames` passos e devolve o último acontecimento do caminho.
func _run(frames: int, target: Vector2, target_visible: bool) -> InfectedBrain.Event:
	var last := InfectedBrain.Event.NONE
	for _frame: int in frames:
		var event := _step(target, target_visible)
		if event != InfectedBrain.Event.NONE:
			last = event
	return last
