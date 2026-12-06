extends FlowCase
## Fluxo da etapa 2: o combate de ponta a ponta, com entrada simulada e física real
## (CB01, CB02, CB06, CB09, MV06, MV07, MV12 e RF07.6).

const START := Vector2(20.0, 20.0)
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"
const DOG_PATH: String = "res://data/enemies/cao_infectado.tres"


func test_light_hit_lunges_and_damages() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var dummy := field.spawn(_dummy(100.0), START + Vector2(1.8, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	assert_eq(player.attack_state(), AttackModel.State.WINDUP, "o golpe começa no quadro do aperto")
	await frames(4)
	assert_almost(dummy.brain.health.current, 80.0, "o primeiro golpe tira 20 de vida")
	assert_almost(position_m(player).x - START.x, 0.75, "a investida avança 0,75 m (MV07)", 0.03)


func test_hit_stop_pauses_the_player() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	field.spawn(_dummy(100.0), START + Vector2(1.8, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(4)
	# O golpe acertou; sem a pausa, a esquiva sairia já no quadro seguinte.
	press(InputScheme.MOVE_LEFT)
	await tap(InputScheme.DODGE)
	await frames(2)
	assert_eq(player.state, Player.State.NORMAL, "3 quadros de pausa no golpe certeiro (CB06)")
	await frames(1)
	assert_eq(player.state, Player.State.DODGING, "depois da pausa, a esquiva guardada sai")


func test_three_hit_combo_kills_a_common_infected() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var dummy := field.spawn(_dummy(60.0), START + Vector2(1.8, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	for _hit: int in 3:
		await tap(InputScheme.ATTACK)
		await frames(17)
	assert_true(dummy.brain.is_dead(), "três golpes em sequência matam o infectado comum")
	assert_eq(field.alive_count(), 0, "não sobra infectado vivo")


func test_attack_misses_an_enemy_behind() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var dummy := field.spawn(_dummy(100.0), START + Vector2(-1.2, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(8)
	assert_almost(dummy.brain.health.current, 100.0, "quem está atrás não é atingido")


func test_charged_hit_knocks_down_pushes_and_any_hit_finishes() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var dummy := field.spawn(_dummy(200.0), START + Vector2(1.8, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	press(InputScheme.ATTACK)
	await frames(46)
	assert_almost(player.charge_ratio(), 1.0, "segurando, a carga fica pronta")
	release(InputScheme.ATTACK)
	await frames(6)
	assert_true(dummy.brain.is_downed(), "o golpe carregado derruba (CB01)")
	assert_almost(dummy.brain.health.current, 140.0, "golpe comum de 20 mais o carregado de 40")
	await frames(20)
	assert_almost(position_m(dummy).x - START.x, 3.8, "o infectado é empurrado 2 m", 0.05)
	press(InputScheme.MOVE_RIGHT)
	await frames(15)
	release(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(6)
	assert_true(dummy.brain.is_dead(), "qualquer golpe finaliza quem está no chão (CB02)")


func test_downed_infected_gets_up_after_two_seconds() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var dummy := field.spawn(_dummy(200.0), START + Vector2(1.8, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	press(InputScheme.ATTACK)
	await frames(46)
	release(InputScheme.ATTACK)
	await frames(6)
	await frames(100)
	assert_true(dummy.brain.is_downed(), "antes de 2 s ele continua no chão")
	await frames(40)
	assert_false(dummy.brain.is_downed(), "depois de 2 s ele levanta (CB02)")
	assert_false(dummy.brain.is_dead(), "e continua vivo")


func test_dodge_waits_the_strike_then_cancels_the_recovery() -> void:
	var player := spawn_player(START)
	aim_with_stick(player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await tap(InputScheme.DODGE)
	assert_eq(player.state, Player.State.NORMAL, "a esquiva não corta o golpe em preparação")
	await frames(3)
	assert_eq(player.attack_state(), AttackModel.State.RECOVERY, "o golpe bateu")
	await frames(1)
	assert_eq(player.state, Player.State.DODGING, "a esquiva guardada cancela o fim do ataque")
	assert_eq(player.attack_state(), AttackModel.State.IDLE, "o ataque foi encerrado (MV06)")


func test_aim_assist_turns_towards_the_nearest_enemy() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	field.spawn(_dummy(100.0), START + Vector2(3.0, 0.5))
	aim_with_stick(player, Vector2.DOWN)
	await tap(InputScheme.MOVE_RIGHT)
	var to_enemy := START + Vector2(3.0, 0.5) - position_m(player)
	assert_true(player.aim_direction.y > 0.05, "a mira sai da linha reta do analógico")
	assert_almost(
		player.aim_direction.angle_to(to_enemy), 0.0, "e aponta para o infectado (MV12)", 0.02
	)


func test_common_infected_chases_and_hits_the_player() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var infected := field.spawn(_still(COMMON_PATH), START + Vector2(0.0, -3.0))
	var hurts := [0]
	player.hurt.connect(func(_damage: float) -> void: hurts[0] += 1)
	await frames(12)
	assert_eq(infected.brain.state, InfectedBrain.State.CHASE, "ao ver o protagonista, persegue")
	await frames(68)
	assert_almost(player.health.current, 75.0, "o ataque do infectado comum tira 25 de vida")
	assert_eq(hurts[0], 1, "o protagonista foi atingido uma vez")


func test_wall_hides_the_player() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	add_wall(START + Vector2(0.0, -1.5), Vector2(6.0, 0.5))
	var infected := field.spawn(_still(COMMON_PATH), START + Vector2(0.0, -3.0))
	await frames(60)
	assert_eq(infected.brain.state, InfectedBrain.State.WANDER, "atrás da parede, não é visto")
	assert_almost(player.health.current, 100.0, "e não leva dano")


func test_infected_gives_up_after_losing_sight() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var infected := field.spawn(_still(COMMON_PATH), START + Vector2(0.0, -6.0))
	await frames(12)
	assert_eq(infected.brain.state, InfectedBrain.State.CHASE, "começa a perseguir")
	player.global_position += Vector2(0.0, 40.0) * GameConfig.PX_PER_M
	player.reset_physics_interpolation()
	await frames(280)
	assert_eq(infected.brain.state, InfectedBrain.State.CHASE, "antes de 5 s ainda procura")
	await frames(40)
	assert_eq(infected.brain.state, InfectedBrain.State.WANDER, "depois de 5 s, desiste (RF07.6)")


func test_dog_pounces_from_a_distance() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var dog := field.spawn(_still(DOG_PATH), START + Vector2(0.0, -2.8))
	await frames(50)
	assert_almost(player.health.current, 85.0, "o bote do cão tira 15 de vida")
	assert_true(position_m(dog).y > START.y - 1.2, "o cão atravessou a distância no bote")


func test_dodge_avoids_damage_and_hits_have_a_grace_time() -> void:
	var player := spawn_player(START)
	var hit := _enemy_hit(25.0)
	press(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.DODGE)
	assert_false(player.take_hit(hit), "no começo da esquiva, o golpe não acerta (MV03)")
	assert_almost(player.health.current, 100.0, "a vida continua cheia")
	release(InputScheme.MOVE_RIGHT)
	await frames(20)
	assert_true(player.take_hit(hit), "fora da esquiva, o golpe acerta")
	assert_false(player.take_hit(hit), "logo depois de um golpe, o seguinte não acerta")
	assert_almost(player.health.current, 75.0, "só um golpe tirou vida")
	await frames(30)
	assert_true(player.take_hit(hit), "passado o intervalo, volta a levar dano")


func test_player_dies_at_zero_health() -> void:
	var player := spawn_player(START)
	var deaths := [0]
	player.died.connect(func() -> void: deaths[0] += 1)
	var hit := _enemy_hit(25.0)
	for _blow: int in 4:
		player.take_hit(hit)
		await frames(30)
	assert_true(player.is_dead(), "com a vida em zero, o protagonista morre (CB09)")
	assert_eq(deaths[0], 1, "a morte é avisada uma vez")
	var before := position_m(player)
	press(InputScheme.MOVE_RIGHT)
	await frames(10)
	assert_vector_almost(position_m(player), before, "morto, não responde aos controles")
	assert_false(player.take_hit(hit), "morto, não leva mais golpes")


func test_dead_infected_goes_back_to_the_pool() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var first := field.spawn(_dummy(20.0), START + Vector2(1.8, 0.0))
	aim_with_stick(player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(6)
	assert_true(first.brain.is_dead(), "um golpe mata o infectado de 20 de vida")
	await frames(60)
	assert_false(first.active, "o corpo some e volta para a reserva")
	var second := field.spawn(_dummy(50.0), START + Vector2(5.0, 0.0))
	assert_true(second == first, "o próximo infectado reaproveita o mesmo nó (CD07)")
	assert_true(second.active, "ele volta a jogo")
	assert_almost(second.brain.health.current, 50.0, "com a vida do novo tipo")
	assert_eq(field.alive_count(), 1, "e conta como vivo")


func test_overlapping_infected_spread_out() -> void:
	var player := spawn_player(START + Vector2(0.0, 30.0))
	var field := spawn_field(player)
	var first := field.spawn(_dummy(100.0), START)
	var second := field.spawn(_dummy(100.0), START)
	await frames(40)
	var gap := position_m(first).distance_to(position_m(second))
	assert_true(gap > 0.5, "infectados no mesmo ponto se afastam um do outro")


func test_camera_shake_fades_out() -> void:
	var player := spawn_player(START)
	var camera := FollowCamera.new()
	camera.target = player
	world.add_child(camera)
	await frames(2)
	camera.shake(0.14)
	await frames(1)
	assert_true(camera.offset.length() > 1.0, "a câmera treme no golpe certeiro (CB06)")
	await frames(40)
	assert_vector_almost(camera.offset, Vector2.ZERO, "o tremor some em poucos quadros")


# Infectado de treino: não enxerga nem anda, só apanha.
func _dummy(health: float) -> InfectedData:
	var data := InfectedData.new()
	data.max_health = health
	data.wander_speed = 0.0
	data.chase_speed = 0.01
	data.vision_range = 0.01
	data.sense_radius = 0.0
	return data


# Um tipo de infectado do jogo que não vaga, para começar o teste virado para baixo.
func _still(path: String) -> InfectedData:
	var data := (load(path) as InfectedData).duplicate() as InfectedData
	data.wander_speed = 0.0
	return data


func _enemy_hit(damage: float) -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = damage
	return hit
