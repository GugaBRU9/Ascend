extends FlowCase
## Fluxo da etapa 4, companheiros: seguem o protagonista, copiam o modo de movimento, não
## fazem barulho, lutam só contra quem ameaça o grupo, caem em vez de morrer e são
## levantados (CP01, CP02, CB08 e RF14.1), com entrada simulada e física real.

const START := Vector2(10.0, 10.0)
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"


func test_companions_stay_close_and_follow_the_player() -> void:
	var player := spawn_player(START)
	var party := spawn_party(player)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(-1.2, 0.0))
	var lia := party.add_companion(companion_data(LIA_PATH), START + Vector2(0.0, 1.5))
	await frames(30)
	assert_vector_almost(
		position_m(caio),
		START + Vector2(-1.2, 0.0),
		"perto do protagonista parado, não se mexe",
		0.05
	)
	press(InputScheme.MOVE_RIGHT)
	await frames(180)
	release(InputScheme.MOVE_RIGHT)
	await frames(60)
	assert_true(position_m(player).x > START.x + 15.0, "o protagonista correu mais de 15 m")
	var caio_distance := position_m(caio).distance_to(position_m(player))
	var lia_distance := position_m(lia).distance_to(position_m(player))
	assert_true(
		caio_distance > 0.9 and caio_distance < 2.4, "o Caio acompanhou e parou perto (CP01)"
	)
	assert_true(lia_distance > 0.9 and lia_distance < 2.8, "a Lia também, um pouco mais atrás")


func test_companions_sneak_with_the_player_and_never_make_noise() -> void:
	var player := spawn_player(START)
	var heard := _record(spawn_bus(player, null))
	var party := spawn_party(player)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(0.0, 2.2))
	await tap(InputScheme.CROUCH)
	press(InputScheme.MOVE_UP)
	await frames(150)
	assert_true(player.is_crouching(), "o protagonista está agachado")
	assert_eq(caio.brain.mode, MovementMode.Mode.CROUCH, "o companheiro agacha junto (CP02)")
	assert_true(position_m(caio).y < START.y + 1.2, "e acompanha o protagonista")
	assert_true(
		caio.velocity.length() / GameConfig.PX_PER_M <= player.tuning.crouch_speed * 1.1 + 0.01,
		"na velocidade da furtividade"
	)
	assert_eq(heard.size(), 0, "na furtividade, o grupo não faz barulho nenhum")
	release(InputScheme.MOVE_UP)
	await tap(InputScheme.CROUCH)
	await frames(30)
	heard.clear()
	press(InputScheme.MOVE_RIGHT)
	await frames(60)
	assert_eq(caio.brain.mode, MovementMode.Mode.RUN, "de pé, ele corre junto")
	assert_true(position_m(caio).x > START.x + 2.0, "e acompanha a corrida")
	assert_true(
		heard.size() >= 2 and heard.size() <= 3 and _all_equal(heard, 8.0),
		"correndo, só os passos do protagonista fazem barulho (CP02)"
	)


func test_companion_only_fights_infected_that_are_after_the_group() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var party := spawn_party(player, field)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.0, 0.0))
	var infected := field.spawn(_dummy(100.0), START + Vector2(3.0, 0.0))
	var strikes: Array[int] = []
	caio.attack_struck.connect(func(_hit: HitInfo, hits: int) -> void: strikes.append(hits))
	await frames(60)
	assert_eq(caio.brain.state, CompanionBrain.State.FOLLOW, "ele não começa uma luta (CP02)")
	assert_almost(infected.brain.health.current, 100.0, "o infectado distraído fica inteiro")
	assert_vector_almost(
		position_m(caio), START + Vector2(1.0, 0.0), "e o Caio fica onde estava", 0.05
	)
	# Um golpe do protagonista põe o infectado atrás do grupo.
	infected.take_hit(enemy_hit(1.0, position_m(player)))
	await frames(20)
	assert_true(
		caio.brain.is_fighting(), "com o infectado atrás do grupo, o Caio parte para a luta"
	)
	await frames(70)
	assert_true(strikes.size() >= 1 and strikes[0] == 1, "o golpe dele acerta o infectado (CP01)")
	assert_true(infected.brain.health.current <= 86.0, "e tira vida (14 por golpe)")


func test_companion_does_not_stray_far_from_the_player() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var party := spawn_party(player, field)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(2.2, 0.0))
	var infected := field.spawn(_dummy(100.0), START + Vector2(7.2, 0.0))
	infected.take_hit(enemy_hit(1.0, position_m(infected) + Vector2(1.0, 0.0)))
	await frames(60)
	assert_true(infected.brain.is_hunting(), "o infectado está atrás de alguém")
	assert_eq(
		caio.brain.state,
		CompanionBrain.State.FOLLOW,
		"a mais de 7 m do protagonista, o Caio não vai"
	)
	assert_vector_almost(position_m(caio), START + Vector2(2.2, 0.0), "e fica onde estava", 0.05)


func test_infected_attack_companions_and_ignore_the_fallen() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var party := spawn_party(player, field)
	var frail := companion_data(LIA_PATH)
	frail.max_health = 20.0
	var lia := party.add_companion(frail, START + Vector2(0.0, -2.0))
	var fallen: Array[int] = [0]
	lia.went_down.connect(func() -> void: fallen[0] += 1)
	var infected := field.spawn(_still(), START + Vector2(0.0, -6.0))
	await frames(120)
	assert_true(infected.brain.health.current < 60.0, "a Lia revida antes de cair (CP01)")
	assert_true(lia.is_downed(), "sem vida, a companheira cai em vez de morrer (CB08)")
	assert_eq(fallen[0], 1, "e avisa que caiu, uma vez só")
	assert_eq(party.downed_count(), 1, "o grupo conta quem está caído")
	assert_false(lia.can_be_targeted(), "caída, ela deixa de ser alvo")
	assert_eq(lia.collision_layer, 0, "e não bloqueia a passagem")
	var full := player.health.max_health()
	assert_almost(player.health.current, full, "até aqui, o protagonista não foi atacado")
	await frames(150)
	assert_true(
		player.health.current < full, "o infectado larga quem caiu e vai em quem está de pé"
	)
	assert_true(lia.is_downed(), "e a Lia continua caída, esperando ajuda")


func test_holding_interact_gets_a_fallen_companion_up() -> void:
	var player := spawn_player(START)
	var party := spawn_party(player)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.0, 0.0))
	var prompt := _spawn_prompt(player)
	var events: PackedStringArray = PackedStringArray()
	caio.went_down.connect(func() -> void: events.append("caiu"))
	caio.revived.connect(func() -> void: events.append("levantou"))
	assert_true(caio.take_hit(enemy_hit(999.0)), "o golpe derruba o Caio")
	await frames(8)
	assert_true(caio.is_downed(), "ele está caído")
	assert_eq(prompt.text(), "[E] segure: Levantar", "o aviso diz o que fazer (RF14.1 e CB08)")
	press(InputScheme.INTERACT)
	await frames(61)
	assert_almost(player.interact_progress(), 0.5, "em 1 s, metade do tempo de levantar", 0.02)
	assert_true(caio.is_downed(), "ainda não levantou")
	await frames(65)
	assert_false(caio.is_downed(), "segurando Interagir por 2 s, o Caio levanta (CB08)")
	assert_almost(caio.brain.health.current, 45.0, "com metade da vida")
	assert_eq(caio.collision_layer, PhysicsLayers.ALLIES, "e volta a ocupar espaço")
	assert_true(caio.can_be_targeted(), "de pé, volta a ser alvo")
	assert_eq(events, PackedStringArray(["caiu", "levantou"]), "os avisos saem na ordem")
	assert_almost(player.interact_progress(), 0.0, "a barra de segurar zera")
	release(InputScheme.INTERACT)
	await frames(8)
	assert_eq(prompt.text(), "[E] Falar", "de pé, o aviso volta a ser o de falar")


func test_releasing_or_walking_away_cancels_the_revive() -> void:
	var player := spawn_player(START)
	var party := spawn_party(player)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.0, 0.0))
	caio.take_hit(enemy_hit(999.0))
	await frames(8)
	press(InputScheme.INTERACT)
	await frames(40)
	assert_true(player.interact_progress() > 0.2, "segurando, o tempo conta")
	release(InputScheme.INTERACT)
	await frames(2)
	assert_almost(player.interact_progress(), 0.0, "soltar o botão cancela")
	press(InputScheme.INTERACT)
	await frames(20)
	assert_true(player.interact_progress() > 0.0, "apertar de novo recomeça")
	press(InputScheme.MOVE_LEFT)
	await frames(40)
	assert_almost(player.interact_progress(), 0.0, "sair de perto cancela")
	await frames(100)
	assert_true(caio.is_downed(), "e o Caio continua caído")


func test_party_takes_three_companions_at_most() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var party := spawn_party(player, field)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.5, 0.0))
	var lia := party.add_companion(companion_data(LIA_PATH), START + Vector2(-1.5, 0.0))
	assert_true(caio != null and lia != null, "os dois entram no grupo")
	assert_true(
		party.add_companion(companion_data(CAIO_PATH), START) == null, "ninguém entra duas vezes"
	)
	var third := party.add_companion(_extra(&"terceiro"), START + Vector2(0.0, 1.5))
	assert_true(third != null, "o terceiro entra")
	assert_true(party.add_companion(_extra(&"quarto"), START) == null, "o quarto não (CP01)")
	assert_eq(party.members().size(), 3, "o grupo tem três companheiros")
	assert_eq(field.targets().size(), 4, "os infectados conhecem o protagonista e os três")
	assert_true(party.member(&"lia") == lia, "cada um é achado pelo nome")
	assert_true(party.remove_companion(&"lia"), "um companheiro pode sair do grupo")
	assert_false(party.remove_companion(&"lia"), "mas só uma vez")
	assert_eq(party.members().size(), 2, "ficam dois")
	assert_eq(field.targets().size(), 3, "e quem saiu deixa de ser alvo")
	assert_eq(third.index, 1, "quem ficou passa para o lugar vago")
	await frames(2)
	assert_false(is_instance_valid(lia), "quem saiu some do mundo")


func test_bad_companion_data_falls_back_to_defaults() -> void:
	var player := spawn_player(START)
	var party := spawn_party(player)
	var bad := _extra(&"ruim")
	bad.max_health = -5.0
	var added := party.add_companion(bad, START + Vector2(1.5, 0.0))
	assert_true(added != null, "dados impossíveis não derrubam o jogo")
	if added != null:
		assert_almost(added.brain.health.max_health(), 80.0, "valem os valores padrão")
	var lonely := Party.new()
	world.add_child(lonely)
	assert_true(
		lonely.add_companion(companion_data(CAIO_PATH), START) == null,
		"um grupo sem protagonista não aceita ninguém"
	)


func test_companion_left_far_behind_regroups() -> void:
	var player := spawn_player(START)
	var party := spawn_party(player)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(30.0, 0.0))
	await frames(3)
	assert_true(
		position_m(caio).distance_to(position_m(player)) <= 1.2,
		"a mais de 18 m, ele reaparece ao lado do protagonista"
	)


func test_companion_stuck_behind_a_wall_regroups() -> void:
	var player := spawn_player(START)
	add_wall(START + Vector2(0.0, 3.0), Vector2(30.0, 1.0))
	var party := spawn_party(player)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(0.0, 6.0))
	await frames(60)
	assert_true(position_m(caio).y > START.y + 3.5, "sem caminho, ele fica preso atrás da parede")
	await frames(110)
	assert_true(
		position_m(caio).distance_to(position_m(player)) <= 1.2,
		"depois de 2 s preso, reaparece ao lado do protagonista"
	)


func test_companion_walks_around_a_wall_to_follow() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	add_wall(START + Vector2(0.0, 2.0), Vector2(6.0, 1.0))
	var navigator := spawn_navigator(field, Rect2(0.0, 0.0, 20.0, 20.0))
	var party := spawn_party(player, field, navigator)
	var caio := party.add_companion(companion_data(CAIO_PATH), START + Vector2(0.0, 4.5))
	var widest := 0.0
	for _step: int in 240:
		await frames(1)
		widest = maxf(widest, absf(position_m(caio).x - START.x))
		if position_m(caio).y < START.y + 1.0:
			break
	assert_true(widest > 2.5, "ele dá a volta pela ponta da parede (CD13)")
	await frames(30)
	assert_true(
		position_m(caio).distance_to(position_m(player)) < 2.4, "e chega perto do protagonista"
	)


func test_prompt_names_the_button_of_the_device_in_use() -> void:
	var player := spawn_player(START)
	var party := spawn_party(player)
	party.add_companion(companion_data(CAIO_PATH), START + Vector2(1.0, 0.0))
	var prompt := _spawn_prompt(player)
	await frames(8)
	assert_eq(prompt.text(), "[E] Falar", "perto de um companheiro, o aviso aparece (RF14.1)")
	InputDevice.current = InputDevice.Device.GAMEPAD
	await frames(2)
	assert_eq(prompt.text(), "[Y] Falar", "no controle, o botão do aviso muda (UI08)")
	press(InputScheme.MOVE_LEFT)
	await frames(40)
	release(InputScheme.MOVE_LEFT)
	await frames(20)
	assert_eq(prompt.text(), "", "fora do alcance, o aviso some")


func _spawn_prompt(player: Player) -> InteractionPrompt:
	var prompt := InteractionPrompt.new()
	prompt.player = player
	world.add_child(prompt)
	return prompt


# Guarda o raio de cada barulho avisado, na ordem.
func _record(bus: NoiseBus) -> Array[float]:
	var heard: Array[float] = []
	bus.noise_made.connect(func(_origin: Vector2, radius: float) -> void: heard.append(radius))
	return heard


func _all_equal(values: Array[float], expected: float) -> bool:
	for value: float in values:
		if not is_equal_approx(value, expected):
			return false
	return true


func _extra(id: StringName) -> CompanionData:
	var data := CompanionData.new()
	data.id = id
	data.display_name = String(id).capitalize()
	return data


# Um infectado parado, que não vê nem sente ninguém e quase não anda.
func _dummy(health: float) -> InfectedData:
	var data := InfectedData.new()
	data.max_health = health
	data.wander_speed = 0.0
	data.chase_speed = 0.01
	data.vision_range = 0.01
	data.sense_radius = 0.0
	return data


# O infectado comum do jogo, mas parado enquanto não percebe nada.
func _still() -> InfectedData:
	var data := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	data.wander_speed = 0.0
	return data
