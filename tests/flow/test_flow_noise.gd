extends FlowCase
## Fluxo da etapa 3: barulho, reação dos infectados, hordas e caminhos, com entrada
## simulada e física real (SB01, SB02, SB03, RF07.6, RF07.7 e CD13).

const START := Vector2(20.0, 20.0)
const COMMON_PATH: String = "res://data/enemies/infectado_comum.tres"
## Tempo de um quadro a 60 quadros por segundo, em milissegundos (CD01).
const FRAME_BUDGET_MS: float = 1000.0 / 60.0
const ROOM_SIZE := Vector2(40.0, 24.0)
const HORDE_SIZE: int = 50
const LEG_FRAMES: int = 45
const LEGS: int = 8


func test_running_attracts_an_infected_that_cannot_see() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	spawn_bus(player, field)
	var near := field.spawn(_blind(), START + Vector2(6.0, 0.0))
	var far := field.spawn(_blind(), START + Vector2(11.0, 0.0))
	press(InputScheme.MOVE_UP)
	await frames(2)
	release(InputScheme.MOVE_UP)
	assert_eq(near.brain.state, InfectedBrain.State.INVESTIGATE, "a 6 m, ouve a corrida (8 m)")
	assert_eq(far.brain.state, InfectedBrain.State.WANDER, "a 11 m, não ouve")
	await frames(90)
	assert_true(position_m(near).x < START.x + 3.0, "e vai até a origem do barulho (SB01)")
	assert_almost(position_m(far).x, START.x + 11.0, "quem não ouviu fica onde estava", 0.2)


func test_crouching_is_silent() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var heard := _record(spawn_bus(player, field))
	var near := field.spawn(_blind(), START + Vector2(1.5, 0.0))
	await tap(InputScheme.CROUCH)
	press(InputScheme.MOVE_UP)
	await frames(90)
	assert_true(player.is_crouching(), "o personagem está agachado")
	assert_true(position_m(player).y < START.y - 1.5, "e andou mais de 1,5 m")
	assert_eq(heard.size(), 0, "agachado, nenhum barulho é avisado (SB01)")
	assert_eq(near.brain.state, InfectedBrain.State.WANDER, "o infectado ao lado não percebe")


func test_walking_is_heard_only_up_close() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var heard := _record(spawn_bus(player, field))
	var close := field.spawn(_blind(), START + Vector2(1.5, 0.0))
	var away := field.spawn(_blind(), START + Vector2(4.0, 0.0))
	press(InputScheme.WALK)
	press(InputScheme.MOVE_UP)
	await frames(3)
	assert_true(_all_equal(heard, 2.0), "andar faz barulho com raio de 2 m")
	assert_eq(close.brain.state, InfectedBrain.State.INVESTIGATE, "a 1,5 m, ouve os passos")
	assert_eq(away.brain.state, InfectedBrain.State.WANDER, "a 4 m, não ouve")


func test_each_action_has_its_noise_radius() -> void:
	var player := spawn_player(START)
	var heard := _record(spawn_bus(player, null))
	press(InputScheme.MOVE_RIGHT)
	await frames(60)
	release(InputScheme.MOVE_RIGHT)
	assert_eq(heard.size(), 3, "correndo, um barulho de passo a cada 0,4 s")
	assert_true(_all_equal(heard, 8.0), "a corrida tem raio de 8 m")
	await frames(10)
	heard.clear()
	press(InputScheme.MOVE_RIGHT)
	await tap(InputScheme.DODGE)
	release(InputScheme.MOVE_RIGHT)
	assert_true(heard.size() == 1 and is_equal_approx(heard[0], 4.0), "a esquiva tem raio de 4 m")
	await frames(40)
	heard.clear()
	aim_with_stick(player, Vector2.RIGHT)
	await tap(InputScheme.ATTACK)
	await frames(8)
	assert_true(heard.size() == 1 and is_equal_approx(heard[0], 5.0), "o golpe tem raio de 5 m")


func test_every_noise_shows_a_ring() -> void:
	var player := spawn_player(START)
	var bus := spawn_bus(player, null)
	var rings := NoiseRings.new()
	rings.listen_to(bus)
	world.add_child(rings)
	assert_eq(rings.active_count(), 0, "sem barulho, não há anel")
	press(InputScheme.MOVE_RIGHT)
	await frames(30)
	release(InputScheme.MOVE_RIGHT)
	assert_eq(rings.active_count(), 0, "os passos não abrem anel: um a cada 0,4 s pulsava")
	await tap(InputScheme.DODGE)
	assert_eq(rings.active_count(), 1, "a esquiva abre um anel na tela (SB02)")
	await frames(60)
	assert_eq(rings.active_count(), 0, "o anel some em menos de 1 s")
	bus.emit_noise(START, 0.0)
	assert_eq(rings.active_count(), 0, "silêncio não abre anel")
	bus.emit_noise(START, 60.0)
	await frames(60)
	assert_eq(rings.active_count(), 1, "o anel de um barulho grande fica mais tempo na tela")
	await frames(45)
	assert_eq(rings.active_count(), 0, "e some em 1,5 s")
	for _noise: int in NoiseRings.CAPACITY + 6:
		bus.emit_noise(START, 5.0)
	assert_eq(rings.active_count(), NoiseRings.CAPACITY, "os anéis são reaproveitados (CD07)")


func test_steps_show_one_steady_ring_only_with_infected_around() -> void:
	var player := spawn_player(START)
	var visual := player.get_node("Visual") as PlayerVisual
	press(InputScheme.MOVE_RIGHT)
	await frames(30)
	assert_eq(visual.step_ring_alpha(), 0.0, "sem infectados na área, os passos não mostram anel")
	release(InputScheme.MOVE_RIGHT)
	await frames(30)
	var field := spawn_field(player)
	field.spawn(_blind(), START + Vector2(-40.0, 0.0))
	press(InputScheme.MOVE_RIGHT)
	await frames(30)
	assert_eq(visual.step_ring_alpha(), 0.0, "com infectados só longe, também não")
	release(InputScheme.MOVE_RIGHT)
	await frames(30)
	field.spawn(_blind(), position_m(player) + Vector2(10.0, 0.0))
	press(InputScheme.MOVE_RIGHT)
	await frames(40)
	assert_true(visual.step_ring_alpha() > 0.9, "com infectados, correr mostra o anel dos passos")
	assert_almost(visual.step_ring_radius_m(), 8.0, "do tamanho da corrida", 0.1)
	var before := visual.step_ring_alpha()
	await frames(12)
	assert_almost(visual.step_ring_alpha(), before, "fixo: não pulsa a cada passo", 0.02)
	press(InputScheme.WALK)
	await frames(40)
	assert_almost(visual.step_ring_radius_m(), 2.0, "andando, o anel encolhe para 2 m", 0.1)
	release(InputScheme.WALK)
	release(InputScheme.MOVE_RIGHT)
	await frames(60)
	assert_true(visual.step_ring_alpha() < 0.05, "parado, o anel some")


func test_a_horde_goes_together_to_a_noise() -> void:
	var player := spawn_player(START + Vector2(0.0, 40.0))
	var field := spawn_field(player)
	var bus := spawn_bus(player, field)
	var horde := field.spawn_horde(_blind(), START, 8, 2.0)
	var loner := field.spawn(_blind(), START + Vector2(-8.0, 0.0))
	var members := _members(field, horde)
	assert_eq(members.size(), 8, "a horda nasce com o tamanho pedido")
	# Os que nasceram um em cima do outro se afastam antes do barulho.
	await frames(30)
	var rightmost := members[0]
	for member: Infected in members:
		if position_m(member).x > position_m(rightmost).x:
			rightmost = member
	var noise := position_m(rightmost) + Vector2(5.0, 0.0)
	var in_range := 0
	for member: Infected in members:
		if position_m(member).distance_to(noise) <= 5.3:
			in_range += 1
	bus.emit_noise(noise, 5.3)
	assert_true(in_range >= 1 and in_range < 8, "o barulho só alcança parte da horda")
	assert_eq(_count_in(members, InfectedBrain.State.INVESTIGATE), 8, "e a horda inteira vai ver")
	assert_eq(loner.brain.state, InfectedBrain.State.WANDER, "quem é de fora não vai")
	await frames(240)
	var farthest := 0.0
	for member: Infected in members:
		farthest = maxf(farthest, position_m(member).distance_to(noise))
	assert_true(farthest < 2.0, "todos chegam juntos à origem do barulho (RF07.7)")


func test_a_horde_chases_when_one_member_sees_the_target() -> void:
	var player := spawn_player(START + Vector2(0.0, 8.0))
	var field := spawn_field(player)
	var horde := field.spawn_horde(_still(), START, 6, 1.5)
	var loner := field.spawn(_still(), START + Vector2(5.0, 0.0))
	var members := _members(field, horde)
	for member: Infected in members:
		member.brain.facing = Vector2.UP
	loner.brain.facing = Vector2.UP
	await frames(12)
	assert_eq(field.hunting_positions().size(), 0, "de costas para o alvo, ninguém o vê")
	members[0].brain.facing = Vector2.DOWN
	await frames(20)
	assert_eq(field.hunting_positions().size(), 6, "um viu, e a horda inteira persegue (RF07.7)")
	assert_eq(loner.brain.state, InfectedBrain.State.WANDER, "quem é de fora continua sem saber")
	assert_true(is_instance_valid(player) and not player.is_dead(), "o alvo segue vivo")


func test_horde_size_is_capped_and_the_dead_leave_it() -> void:
	var player := spawn_player(START + Vector2(0.0, 40.0))
	var field := spawn_field(player)
	var horde := field.spawn_horde(_blind(), START, 60, 4.0)
	assert_eq(horde.members.size(), Horde.MAX_SIZE, "uma horda tem no máximo 50 (RF07.7)")
	assert_eq(field.alive_count(), Horde.MAX_SIZE, "e só eles entram em jogo")
	var hit := HitInfo.new()
	hit.origin = START
	hit.direction = Vector2.RIGHT
	hit.damage = 1000.0
	var victim := _members(field, horde)[0]
	victim.take_hit(hit)
	assert_eq(horde.members.size(), Horde.MAX_SIZE - 1, "quem morre sai da horda")
	assert_eq(victim.horde_id, -1, "e deixa de receber os alertas dela")


func test_infected_goes_around_a_wall_to_reach_a_noise() -> void:
	var player := spawn_player(START + Vector2(0.0, 40.0))
	var field := spawn_field(player)
	var bus := spawn_bus(player, field)
	add_wall(Vector2(13.0, 10.0), Vector2(1.0, 8.0))
	var navigator := spawn_navigator(field, Rect2(4.0, 2.0, 16.0, 16.0))
	var infected := field.spawn(_blind(), Vector2(10.0, 10.0))
	await frames(4)
	assert_true(navigator.is_ready(), "o mapa de caminhos fica pronto em poucos quadros")
	var grid := navigator.grid
	assert_true(grid.is_blocked(grid.index_at(Vector2(13.0, 10.0))), "a parede entra no mapa")
	assert_false(grid.is_blocked(grid.index_at(Vector2(10.0, 10.0))), "o chão fica livre")
	var noise := Vector2(16.0, 10.0)
	bus.emit_noise(noise, 10.0)
	await frames(120)
	assert_true(absf(position_m(infected).y - 10.0) > 2.0, "ele desvia para a ponta da parede")
	await frames(240)
	assert_true(
		position_m(infected).distance_to(noise) < 0.6, "e chega ao barulho do outro lado (CD13)"
	)


func test_a_wall_hides_the_player() -> void:
	var player := spawn_player(START + Vector2(0.0, 6.0))
	var field := spawn_field(player)
	var infected := field.spawn(_still(), START)
	add_wall(START + Vector2(0.0, 3.0), Vector2(6.0, 1.0))
	await frames(30)
	assert_eq(infected.brain.state, InfectedBrain.State.WANDER, "atrás da parede, não é visto")


func test_a_low_wall_does_not_hide_the_player() -> void:
	var player := spawn_player(START + Vector2(0.0, 6.0))
	var field := spawn_field(player)
	var infected := field.spawn(_still(), START)
	add_obstacle(MovementTuning.Traversal.VAULT, START + Vector2(0.0, 3.0), Vector2(6.0, 0.6))
	await frames(30)
	assert_true(infected.brain.is_hunting(), "por cima da mureta, o infectado vê o jogador")


func test_car_alarm_draws_infected_from_far_away() -> void:
	var player := spawn_player(START)
	var field := spawn_field(player)
	var bus := spawn_bus(player, field)
	var heard := _record(bus)
	var car := _spawn_car(bus, START + Vector2(1.2, 0.0))
	var lights := NoiseSourceVisual.new()
	car.add_child(lights)
	var infected := field.spawn(_blind(), START + Vector2(30.0, 0.0))
	await frames(3)
	assert_false(lights.is_flashing(), "desligado, o carro não pisca")
	await tap(InputScheme.INTERACT)
	await frames(1)
	assert_true(car.is_active(), "Interagir perto do carro liga o alarme (SB03)")
	assert_true(lights.is_flashing(), "o carro pisca a cada pulso do alarme (RNF07)")
	assert_eq(infected.brain.state, InfectedBrain.State.INVESTIGATE, "ouvido a 30 m (raio 60 m)")
	await frames(75)
	assert_false(car.is_active(), "o alarme para sozinho")
	assert_true(heard.size() >= 2 and _all_equal(heard, 60.0), "enquanto toca, o barulho se repete")
	assert_true(position_m(infected).x < START.x + 28.0, "e o infectado vai na direção do carro")
	await frames(30)
	assert_false(lights.is_flashing(), "com o alarme desligado, o carro para de piscar")


func test_interact_does_nothing_far_from_the_car() -> void:
	var player := spawn_player(START)
	var bus := spawn_bus(player, null)
	var heard := _record(bus)
	var car := _spawn_car(bus, START + Vector2(3.0, 0.0))
	await frames(3)
	await tap(InputScheme.INTERACT)
	await frames(2)
	assert_false(car.is_active(), "longe do carro, Interagir não liga o alarme")
	assert_eq(heard.size(), 0, "e nenhum barulho é feito")


# Mede o tempo de cada quadro com 50 infectados atrás do jogador numa sala com paredes
# (CD13). Sem janela, o tempo medido é o da lógica e da física, sem o desenho.
func test_fifty_infected_chasing_fit_in_the_frame_budget() -> void:
	var player := spawn_player(Vector2(20.0, 12.0))
	var field := spawn_field(player)
	var bus := spawn_bus(player, field)
	_build_room()
	spawn_navigator(field, Rect2(Vector2.ZERO, ROOM_SIZE))
	await frames(4)
	var empty := await _measure_run()
	var horde := field.spawn_horde(_harmless(), Vector2(33.0, 5.5), HORDE_SIZE, 4.0)
	bus.emit_noise(position_m(player), 60.0)
	await frames(90)
	var peak := [0]
	var chased := await _measure_run(
		func() -> void: peak[0] = maxi(peak[0], field.hunting_positions().size())
	)
	chased.sort()
	var mean := _mean(chased)
	var most := chased[int(chased.size() * 0.95)]
	print(
		(
			"DESEMPENHO: %d infectados, %d perseguindo no pico; quadro médio %.2f ms, "
			% [horde.members.size(), peak[0], mean]
		),
		(
			"95%% dos quadros até %.2f ms, pior %.2f ms; sala vazia %.2f ms; limite %.1f ms "
			% [most, chased[chased.size() - 1], _mean(empty), FRAME_BUDGET_MS]
		),
		"(lógica e física, sem desenho)."
	)
	assert_eq(horde.members.size(), HORDE_SIZE, "a horda de 50 continua inteira")
	assert_true(peak[0] >= 40, "pelo menos 40 dos 50 perseguem ao mesmo tempo")
	assert_true(mean < FRAME_BUDGET_MS, "o quadro médio cabe em 1/60 s (CD13)")
	assert_true(most < FRAME_BUDGET_MS, "95% dos quadros cabem em 1/60 s (CD01)")
	assert_false(player.is_dead(), "o jogador segue vivo até o fim da medição")


# Faz o jogador correr em quadrado e devolve o tempo de cada quadro, em milissegundos.
# `between_legs` roda a cada troca de direção, fora da medição.
func _measure_run(between_legs: Callable = Callable()) -> Array[float]:
	var route: Array[StringName] = [
		InputScheme.MOVE_LEFT, InputScheme.MOVE_DOWN, InputScheme.MOVE_RIGHT, InputScheme.MOVE_UP
	]
	var samples: Array[float] = []
	for leg: int in LEGS:
		var action := route[leg % route.size()]
		press(action)
		var last := Time.get_ticks_usec()
		for _frame: int in LEG_FRAMES:
			await tree.physics_frame
			var now := Time.get_ticks_usec()
			samples.append(float(now - last) / 1000.0)
			last = now
		await tree.process_frame
		release(action)
		if between_legs.is_valid():
			between_legs.call()
	return samples


func _mean(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for value: float in values:
		total += value
	return total / float(values.size())


# A sala de testes do jogo, com uma parede a mais entre a horda e o jogador.
func _build_room() -> void:
	add_wall(Vector2(ROOM_SIZE.x * 0.5, -0.5), Vector2(ROOM_SIZE.x + 2.0, 1.0))
	add_wall(Vector2(ROOM_SIZE.x * 0.5, ROOM_SIZE.y + 0.5), Vector2(ROOM_SIZE.x + 2.0, 1.0))
	add_wall(Vector2(-0.5, ROOM_SIZE.y * 0.5), Vector2(1.0, ROOM_SIZE.y))
	add_wall(Vector2(ROOM_SIZE.x + 0.5, ROOM_SIZE.y * 0.5), Vector2(1.0, ROOM_SIZE.y))
	add_wall(Vector2(20.0, 18.0), Vector2(6.0, 1.0))
	add_wall(Vector2(8.0, 5.0), Vector2(1.0, 4.0))
	add_wall(Vector2(32.0, 19.0), Vector2(1.0, 4.0))
	add_wall(Vector2(27.0, 7.0), Vector2(1.0, 8.0))


func _spawn_car(bus: NoiseBus, position: Vector2) -> NoiseSource:
	var car := NoiseSource.new()
	car.bus = bus
	car.duration = 1.0
	car.position = position * GameConfig.PX_PER_M
	world.add_child(car)
	return car


# Guarda o raio de cada barulho avisado, na ordem.
func _record(bus: NoiseBus) -> Array[float]:
	var heard: Array[float] = []
	bus.noise_made.connect(func(_origin: Vector2, radius: float) -> void: heard.append(radius))
	return heard


func _all_equal(values: Array[float], expected: float) -> bool:
	if values.is_empty():
		return false
	for value: float in values:
		if not is_equal_approx(value, expected):
			return false
	return true


func _members(field: EnemyField, horde: Horde) -> Array[Infected]:
	var members: Array[Infected] = []
	for child: Node in field.get_children():
		var infected := child as Infected
		if infected != null and infected.active and infected.horde_id == horde.id:
			members.append(infected)
	return members


func _count_in(members: Array[Infected], state: InfectedBrain.State) -> int:
	var count := 0
	for member: Infected in members:
		if member.brain.state == state:
			count += 1
	return count


# Infectado que não enxerga nem vaga: só reage a barulho.
func _blind() -> InfectedData:
	var data := InfectedData.new()
	data.wander_speed = 0.0
	data.vision_range = 0.01
	data.sense_radius = 0.0
	return data


# O infectado comum do jogo, mas parado enquanto não percebe nada.
func _still() -> InfectedData:
	var data := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	data.wander_speed = 0.0
	return data


# O infectado comum do jogo, com um ataque que quase não tira vida, para a medição não
# acabar com a morte do jogador.
func _harmless() -> InfectedData:
	var data := (load(COMMON_PATH) as InfectedData).duplicate() as InfectedData
	data.attack_damage = 0.01
	return data


func test_a_long_noise_is_heard_every_pulse_but_rings_rarely() -> void:
	var player := spawn_player(START)
	var bus := spawn_bus(player, null)
	var heard := _record(bus)
	var shown: Array[float] = []
	bus.noise_shown.connect(func(_origin: Vector2, radius: float) -> void: shown.append(radius))
	var car := _spawn_car(bus, START + Vector2(1.2, 0.0))
	car.duration = 4.0
	car.activate()
	await frames(60 * 4 + 5)
	assert_true(heard.size() >= 8, "os infectados ouvem a cada meio segundo")
	assert_eq(shown.size(), 2, "a tela mostra um anel a cada 2 s, não a cada pulso")


func test_the_guide_waits_longer_after_each_call() -> void:
	var call := GuideCall.new(null, null, "")
	assert_eq(call.next_cooldown(), 8.0, "a primeira espera é a de sempre")
	call.set("_streak", 1)
	assert_eq(call.next_cooldown(), 16.0, "depois dobra")
	call.set("_streak", 5)
	assert_eq(call.next_cooldown(), GuideCall.MAX_COOLDOWN, "até um limite")
	call.free()


func test_the_health_cross_blinks_only_when_critical() -> void:
	var bar := HudHealthBar.new()
	bar.set_ratio(0.4)
	assert_false(bar.is_blinking(), "vida baixa: cruz vermelha, parada")
	bar.set_ratio(0.2)
	assert_true(bar.is_blinking(), "vida crítica: a cruz pisca")
	bar.free()
