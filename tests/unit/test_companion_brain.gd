extends TestCase
## CP01, CP02 e CB08: o companheiro segue o protagonista, copia o modo de movimento dele,
## ataca quem ameaça o grupo e cai em vez de morrer.

const RUN_SPEED: float = 6.0
const WALK_SPEED: float = 3.0
const CROUCH_SPEED: float = 1.5

var _data: CompanionData
var _brain: CompanionBrain
var _senses: CompanionSenses


func before_each() -> void:
	_data = CompanionData.new()
	_brain = CompanionBrain.new(_data)
	_senses = CompanionSenses.new()
	_senses.leader_mode = MovementMode.Mode.RUN
	_senses.leader_mode_speed = RUN_SPEED


func test_stays_put_next_to_the_leader() -> void:
	_leader_at(1.5)
	assert_eq(_brain.tick(TICK, _senses), CompanionBrain.Event.NONE, "nada acontece")
	assert_eq(_brain.state, CompanionBrain.State.FOLLOW, "ele está seguindo")
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "perto do protagonista, fica parado")


func test_follows_with_slack_so_it_does_not_fidget() -> void:
	_leader_at(2.2)
	_brain.tick(TICK, _senses)
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "dentro da folga (2,3 m), não anda")
	_leader_at(2.4)
	_brain.tick(TICK, _senses)
	assert_vector_almost(
		_brain.wish_velocity,
		Vector2(RUN_SPEED * 1.1, 0.0),
		"passou da folga: vai atrás, 10% mais rápido"
	)
	assert_vector_almost(_brain.destination, Vector2(2.4, 0.0), "o destino é o protagonista")
	assert_vector_almost(_brain.facing, Vector2.RIGHT, "e ele vira para lá")
	_leader_at(2.0)
	_brain.tick(TICK, _senses)
	assert_true(_brain.wish_velocity.x > 0.0, "andando, só para ao chegar a 1,6 m")
	_leader_at(1.5)
	_brain.tick(TICK, _senses)
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "chegou: para")
	_leader_at(2.0)
	_brain.tick(TICK, _senses)
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "parado, espera a folga de novo")


func test_copies_the_leader_movement_mode() -> void:
	_leader_at(3.0)
	_senses.leader_mode = MovementMode.Mode.CROUCH
	_senses.leader_mode_speed = CROUCH_SPEED
	_brain.tick(TICK, _senses)
	assert_eq(_brain.mode, MovementMode.Mode.CROUCH, "agacha junto com o protagonista (CP02)")
	assert_almost(_brain.wish_velocity.length(), CROUCH_SPEED * 1.1, "e anda na velocidade dele")
	_senses.leader_mode = MovementMode.Mode.WALK
	_senses.leader_mode_speed = WALK_SPEED
	_brain.tick(TICK, _senses)
	assert_eq(_brain.mode, MovementMode.Mode.WALK, "anda devagar junto")
	assert_almost(_brain.wish_velocity.length(), WALK_SPEED * 1.1, "na velocidade de andar")


func test_sprints_to_catch_up_but_never_while_sneaking() -> void:
	_leader_at(8.0)
	_senses.leader_mode = MovementMode.Mode.WALK
	_senses.leader_mode_speed = WALK_SPEED
	_brain.tick(TICK, _senses)
	assert_almost(_brain.wish_velocity.length(), 7.0, "longe (mais de 6 m), corre para alcançar")
	_senses.leader_mode = MovementMode.Mode.CROUCH
	_senses.leader_mode_speed = CROUCH_SPEED
	_brain.tick(TICK, _senses)
	assert_almost(
		_brain.wish_velocity.length(), CROUCH_SPEED * 1.1, "na furtividade, não corre nem longe"
	)


func test_goes_to_a_threat_and_attacks_in_range() -> void:
	_leader_at(1.0)
	_enemy_at(3.0)
	assert_eq(_brain.tick(TICK, _senses), CompanionBrain.Event.NONE, "ainda longe do infectado")
	assert_eq(_brain.state, CompanionBrain.State.ENGAGE, "ele vai lutar")
	assert_true(_brain.is_fighting(), "está em luta")
	assert_vector_almost(_brain.wish_velocity, Vector2(5.0, 0.0), "vai até o infectado a 5 m/s")
	assert_vector_almost(_brain.destination, Vector2(3.0, 0.0), "o destino é o infectado")
	_enemy_at(1.0)
	assert_eq(
		_brain.tick(TICK, _senses),
		CompanionBrain.Event.WINDUP_STARTED,
		"ao alcance, prepara o golpe"
	)
	assert_eq(_brain.state, CompanionBrain.State.WINDUP, "está preparando")
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "parado durante o golpe")
	assert_eq(_ticks_until(CompanionBrain.Event.STRIKE, 60), 18, "o golpe bate 0,3 s depois")
	assert_eq(_brain.state, CompanionBrain.State.RECOVER, "depois do golpe, se recupera")
	var hit := _brain.attack_hit(Vector2(4.0, 5.0))
	assert_vector_almost(hit.origin, Vector2(4.0, 5.0), "o golpe sai de onde ele está")
	assert_vector_almost(hit.direction, Vector2.RIGHT, "na direção travada no começo")
	assert_almost(hit.reach, 1.5, "com o alcance dos dados")
	assert_almost(hit.arc, deg_to_rad(100.0), "o arco dos dados")
	assert_almost(hit.damage, 12.0, "e o dano dos dados")
	for _tick: int in 35:
		_brain.tick(TICK, _senses)
	assert_eq(_brain.state, CompanionBrain.State.RECOVER, "a recuperação dura 0,6 s")
	_brain.tick(TICK, _senses)
	assert_eq(_brain.state, CompanionBrain.State.ENGAGE, "com o infectado ainda ali, volta à luta")


func test_windup_ratio_grows_during_the_windup() -> void:
	_enemy_at(1.0)
	assert_almost(_brain.windup_ratio(), 0.0, "fora do golpe, zero")
	_brain.tick(TICK, _senses)
	for _tick: int in 9:
		_brain.tick(TICK, _senses)
	assert_almost(_brain.windup_ratio(), 0.5, "na metade da preparação", 0.01)


func test_goes_back_to_following_when_the_threat_is_gone() -> void:
	_leader_at(1.0)
	_enemy_at(3.0)
	_brain.tick(TICK, _senses)
	_senses.has_enemy = false
	_brain.tick(TICK, _senses)
	assert_eq(_brain.state, CompanionBrain.State.FOLLOW, "sem ameaça, volta a seguir")
	assert_false(_brain.is_fighting(), "e não está mais em luta")
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "já perto do protagonista, para")


func test_hits_hurt_with_a_grace_time() -> void:
	assert_eq(
		_brain.take_hit(_hit(0.0)), CompanionBrain.HitResult.IGNORED, "golpe sem dano não conta"
	)
	assert_eq(_brain.take_hit(_hit(10.0)), CompanionBrain.HitResult.HURT, "o golpe tira vida")
	assert_almost(_brain.health.current, 70.0, "80 menos 10")
	assert_eq(
		_brain.take_hit(_hit(10.0)),
		CompanionBrain.HitResult.IGNORED,
		"logo depois, outro golpe não conta"
	)
	for _tick: int in 25:
		_brain.tick(TICK, _senses)
	assert_eq(_brain.take_hit(_hit(10.0)), CompanionBrain.HitResult.HURT, "0,4 s depois, conta")
	assert_almost(_brain.health.current, 60.0, "70 menos 10")


func test_goes_down_instead_of_dying() -> void:
	_leader_at(5.0)
	assert_eq(
		_brain.take_hit(_hit(500.0)), CompanionBrain.HitResult.DOWNED, "sem vida, ele cai (CB08)"
	)
	assert_true(_brain.is_downed(), "está caído")
	assert_false(_brain.is_fighting(), "caído, não luta")
	assert_eq(
		_brain.take_hit(_hit(10.0)), CompanionBrain.HitResult.IGNORED, "no chão, nada o atinge"
	)
	_enemy_at(1.0)
	assert_eq(_brain.tick(TICK, _senses), CompanionBrain.Event.NONE, "caído, não faz nada")
	assert_eq(_brain.state, CompanionBrain.State.DOWNED, "continua caído, mesmo com ameaça ao lado")
	assert_vector_almost(_brain.wish_velocity, Vector2.ZERO, "e não se mexe")


func test_revive_gets_up_with_half_the_health() -> void:
	assert_false(_brain.revive(), "de pé, não há o que levantar")
	_brain.take_hit(_hit(500.0))
	assert_true(_brain.revive(), "caído, é levantado")
	assert_eq(_brain.state, CompanionBrain.State.FOLLOW, "volta a seguir")
	assert_almost(_brain.health.current, 40.0, "com metade da vida (80 * 0,5)")
	for _tick: int in 25:
		_brain.tick(TICK, _senses)
	assert_eq(_brain.take_hit(_hit(10.0)), CompanionBrain.HitResult.HURT, "e volta a levar dano")
	assert_almost(_brain.health.current, 30.0, "40 menos 10")


func _leader_at(distance: float) -> void:
	_senses.position = Vector2.ZERO
	_senses.leader_position = Vector2(distance, 0.0)


func _enemy_at(distance: float) -> void:
	_senses.has_enemy = true
	_senses.enemy_position = Vector2(distance, 0.0)


func _hit(damage: float) -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = damage
	return hit


# Quantos passos até o acontecimento; -1 se ele não vier dentro do limite.
func _ticks_until(event: CompanionBrain.Event, limit: int) -> int:
	for tick: int in limit:
		if _brain.tick(TICK, _senses) == event:
			return tick + 1
	return -1
