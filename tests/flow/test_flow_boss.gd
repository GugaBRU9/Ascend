extends FlowCase
## Os padrões do chefe (RF07.4), numa área de teste: a investida que bate num obstáculo e o
## deixa tonto, e a fase 2, que começa pelo berro que chama mais infectados.

const BOSS_PATH: String = "res://data/enemies/acougueiro.tres"


func test_a_charge_into_an_obstacle_stuns_him() -> void:
	var player := spawn_player(Vector2(4.0, 5.0))
	var field := spawn_field(player)
	var bus := spawn_bus(player, field)
	# Uma mureta baixa: deixa ver por cima, mas segura quem corre.
	add_obstacle(MovementTuning.Traversal.VAULT, Vector2(10.0, 5.0), Vector2(0.6, 6.0))
	var boss := _boss(field, Vector2(15.0, 5.0))
	var pattern := _pattern(boss, bus)
	var crashed: Array[int] = [0]
	pattern.crashed.connect(func() -> void: crashed[0] += 1)
	assert_eq(pattern.attack(), BossPattern.Attack.SWIPE, "começa pela cutelada")
	var charged := false
	for _step: int in 60 * 8:
		await frames(1)
		charged = charged or pattern.attack() == BossPattern.Attack.CHARGE
		if crashed[0] > 0:
			break
	assert_true(charged, "de longe, com a mureta no meio, ele investe")
	assert_eq(crashed[0], 1, "a investida bate na mureta")
	assert_true(boss.ailments.is_stunned(), "e ele fica tonto")


func test_below_half_he_enrages_and_roars_for_help() -> void:
	var player := spawn_player(Vector2(5.0, 5.0))
	var field := spawn_field(player)
	var bus := spawn_bus(player, field)
	var boss := _boss(field, Vector2(9.0, 5.0))
	var pattern := _pattern(boss, bus)
	var speed := boss.data.chase_speed
	var roars: Array[int] = []
	pattern.roared.connect(func(_at: Vector2, count: int) -> void: roars.append(count))
	var noises: Array[float] = []
	bus.noise_made.connect(func(_at: Vector2, radius: float) -> void: noises.append(radius))
	await frames(10)
	boss.take_damage(boss.brain.health.max_health() * 0.55)
	await frames(2)
	assert_true(pattern.is_enraged(), "abaixo da metade, a fase 2")
	assert_true(boss.data.chase_speed > speed, "mais rápido")
	for _step: int in 240:
		await frames(1)
		if not roars.is_empty():
			break
	assert_eq(roars.size(), 1, "a fase 2 abre com o berro")
	assert_eq(roars[0], BossPattern.ENRAGED_CALLERS, "que chama três")
	assert_true(noises.has(BossPattern.ROAR_NOISE_M), "e faz barulho")


# O chefe, com dados só dele, já sabendo onde o protagonista está (ouviu um barulho ali).
func _boss(field: EnemyField, at_m: Vector2) -> Infected:
	var data := (load(BOSS_PATH) as InfectedData).duplicate() as InfectedData
	var boss := field.spawn(data, at_m)
	boss.brain.hear(field.targets()[0].position_m())
	return boss


func _pattern(boss: Infected, bus: NoiseBus) -> BossPattern:
	var pattern := BossPattern.new()
	world.add_child(pattern)
	pattern.bind(boss, bus)
	return pattern


func test_shared_data_is_refused() -> void:
	var player := spawn_player(Vector2(5.0, 5.0))
	var field := spawn_field(player)
	var shared := load(BOSS_PATH) as InfectedData
	var boss := field.spawn(shared, Vector2(9.0, 5.0))
	var pattern := _pattern(boss, null)
	assert_true(pattern.boss() == null, "os dados do arquivo valem para todos: recusa")
	assert_eq(shared.attack_range, 1.9, "e não muda nada neles")
